#!/usr/bin/env python3
"""Validate the v1.12.0 swap placements against the real La Jara map and
emit town_swap.gd (data-only consts, like TownReal).

Reads town_real.gd (BUILDINGS / STREETS / NPC_ROUTES / LAMP_POSITIONS) and
models/swap/_report.json (normalized model sizes), checks every placement
(footprint vs lot, street clearance, arena bounds, building clearance),
assigns the 8-pack houses greedily to free lots, lays railway pieces along
the real SLRG polylines, and writes town_swap.gd.

Usage: python3 tools/plan_swap.py [--emit]   (default: validate + print;
--emit also writes town_swap.gd)
"""
import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPORT = json.load(open(ROOT / "models" / "swap" / "_report.json"))

# ---------------------------------------------------------------- map parse
SRC = (ROOT / "town_real.gd").read_text()


def _parse_vecs(text):
    return [tuple(map(float, m)) for m in
            re.findall(r"Vector3\(\s*(-?[\d.]+),\s*0,\s*(-?[\d.]+)\)", text)]


def _parse_buildings():
    out = []
    for m in re.finditer(
            r'\{"x":\s*(-?[\d.]+),\s*"z":\s*(-?[\d.]+),\s*"w":\s*([\d.]+),'
            r'\s*"d":\s*([\d.]+),\s*"h":\s*([\d.]+),\s*"name":\s*"([^"]*)"\}',
            SRC):
        x, z, w, d, h, name = m.groups()
        out.append({"x": float(x), "z": float(z), "w": float(w), "d": float(d),
                    "h": float(h), "name": name})
    return out


def _parse_streets():
    out = []
    for m in re.finditer(
            r'\{"name":\s*"([^"]+)",\s*"width":\s*([\d.]+),\s*"points":\s*\[(.*?)\]\}',
            SRC, re.S):
        name, width, pts = m.groups()
        out.append({"name": name, "width": float(width),
                    "points": _parse_vecs(pts)})
    return out


BUILDINGS = _parse_buildings()
STREETS = _parse_streets()
NPC_ROUTES = [tuple(_parse_vecs(m)) for m in
              re.findall(r"\[Vector3\([^]]+?\), Vector3\([^]]+?\)\]",
                         SRC.split("NPC_ROUTES")[1].split("TRAFFIC_LOOPS")[0])]
LAMP_POSITIONS = _parse_vecs(
    SRC.split("LAMP_POSITIONS")[1].split("]")[0])
HALF = 150.0

# Railway polylines (game coords), verified from town-map/lajara-osm.xml:
# main SLRG branch (way 309336160) and spur (way 99190963).
RAIL_MAIN = [(-51.8, 101.7), (-39.9, 46.3), (-28.0, -11.8),
             (-15.7, -70.6), (-7.8, -107.2), (-3.9, -125.7)]
RAIL_SPUR = [(-7.8, -107.2), (-12.2, -97.4), (-17.9, -71.1), (-20.6, -58.4),
             (-26.4, -40.7), (-31.0, -28.6), (-35.3, -13.3), (-40.9, 16.1),
             (-46.5, 44.9), (-57.5, 100.4), (-66.9, 144.9)]

# ---------------------------------------------------------------- geometry
def rect(x, z, w, d):
    return (x - w / 2, z - d / 2, x + w / 2, z + d / 2)


def rect_overlap(a, b):
    return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]


def point_seg_dist(px, pz, ax, az, bx, bz):
    dx, dz = bx - ax, bz - az
    L2 = dx * dx + dz * dz
    if L2 == 0:
        return math.hypot(px - ax, pz - az)
    t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / L2))
    return math.hypot(px - (ax + t * dx), pz - (az + t * dz))


def rect_seg_dist(r, ax, az, bx, bz):
    """Min distance from an axis-aligned rect to a segment."""
    # If the segment intersects the rect, distance is 0.
    if (min(ax, bx) <= r[2] and max(ax, bx) >= r[0]
            and min(az, bz) <= r[3] and max(az, bz) >= r[1]):
        # segment bbox overlaps rect bbox: check properly via corners/edges
        for (cx, cz) in [(r[0], r[1]), (r[2], r[1]), (r[0], r[3]), (r[2], r[3])]:
            if point_seg_dist(cx, cz, ax, az, bx, bz) < 1e-9:
                return 0.0
        # segment passes through the rect interior?
        # sample the segment midpoint
        mx, mz = (ax + bx) / 2, (az + bz) / 2
        if r[0] <= mx <= r[2] and r[1] <= mz <= r[3]:
            return 0.0
    # distance from each rect corner to the segment, and each segment end
    # to the rect (approx via corners) — conservative: min corner distance.
    d = min(point_seg_dist(cx, cz, ax, az, bx, bz)
            for (cx, cz) in [(r[0], r[1]), (r[2], r[1]), (r[0], r[3]), (r[2], r[3])])
    # also segment endpoints to rect
    for (px, pz) in [(ax, az), (bx, bz)]:
        dx = max(r[0] - px, 0.0, px - r[2])
        dz = max(r[1] - pz, 0.0, pz - r[3])
        d = min(d, math.hypot(dx, dz))
    return d


def footprint(model, rot_deg):
    """(w, d) axis-aligned footprint of a normalized model after a
    placement rot_y (true AABB of the rotated rect)."""
    s = REPORT[model]["size"]
    th = math.radians(rot_deg % 180)
    c, sn = abs(math.cos(th)), abs(math.sin(th))
    return (s[0] * c + s[2] * sn, s[0] * sn + s[2] * c)


def in_arena(x, z, w, d):
    return abs(x) + w / 2 <= HALF and abs(z) + d / 2 <= HALF


def clear_of_buildings(x, z, w, d, skip_idx=None, inset=1.5):
    """True when the rect clears every building except skip_idx."""
    r = rect(x, z, w, d)
    for i, b in enumerate(BUILDINGS):
        if i == skip_idx:
            continue
        br = rect(b["x"], b["z"], b["w"] + 2 * inset, b["d"] + 2 * inset)
        if rect_overlap(r, br):
            return False, i
    return True, -1


def clear_of_streets(x, z, w, d, margin=1.0):
    """True when the rect clears every street centreline by width/2+margin."""
    r = rect(x, z, w, d)
    for s in STREETS:
        pts = s["points"]
        for a, b in zip(pts, pts[1:]):
            if rect_seg_dist(r, a[0], a[1], b[0], b[1]) < s["width"] / 2 + margin:
                return False, s["name"]
    return True, ""


# ---------------------------------------------------------------- the plan
# Building swaps: (building index, model, rot_y_deg). The model is centred
# on the lot; its footprint must fit inside the lot rect.
BUILDING_SWAPS = [
    (0, "school_abandoned", 0),
    (2, "church_gothic", 0),
    (3, "church_modular", 0),
    (6, "church_handpainted", 0),
    (8, "general_store", 0),
    (10, "hospital_vigneshwar", 0),
    (11, "house_log_cabin", 90),
    (13, "house_stone_cottage", 0),
    (15, "schoolhouse_knjaq", 90),
    (16, "school_myrne", 0),
    (17, "police_station_mrone", 0),
    (18, "police_station_vinish", 0),
    (19, "church_portuguese", 0),
    (20, "town_hall", 0),
    (21, "house_family", 90),
    (22, "hospital_linus", 0),
    (23, "house_victorian", 0),
    (24, "hospital_voxel", 0),
    (25, "post_office_raja", 0),
    (26, "house_villa", 0),
    (27, "house_townhouses", 90),
    (29, "liquor_store", 0),
    (34, "house_tiny", 0),
    (37, "police_station_sba", 0),
    (38, "garage_townnet", 90),
    (39, "house_bungalow", 90),
    (40, "library", 0),
    (42, "house_container", 0),
    (43, "house_beach", 90),
    (45, "house_aframe", 0),
    (46, "house_modern", 90),
]
# Free lots for the 8-pack houses (largest house -> largest free lot).
PACK_LOTS = [28, 30, 31, 41, 44, 47, 48]
PACK_HOUSES = ["house_pack_%d" % i for i in range(1, 9)]

# Standalone placements: (model, x, z, rot_y_deg, kind, skip_idx, note).
# Kinds: ground = on open ground (no building overlap, clear of streets);
# parked = parked vehicle on/near a street (no building overlap);
# foot = person/dog on foot (no building overlap, off the road surface);
# face = attached to a building face (no checks); road = on the road.
# skip_idx = a building index to ignore (the placement's own lot).
STANDALONE = [
    ("gas_station_monks", -75.0, 12.0, 0, "ground", -1, "Monk's gas station, open ground N of Conoco"),
    ("gas_station_vidonis", -61.6, 28.9, 0, "ground", 14, "Vidonis gas station on Alta lot 14 (may nudge N)"),
    ("gas_station_small", 110.0, 60.0, 0, "ground", -1, "knjaq small gas station, track-lot fuel stop"),
    ("post_office_gary", 65.0, 35.0, 0, "ground", -1, "Gary post office, open ground E of Main"),
    ("train_diesel", -19.0, -55.0, 168, "ground", -1, "parked loco on main line"),
    ("train_freight", -21.0, -45.0, 168, "ground", -1, "parked boxcar coupled behind loco"),
    ("cop_cruiser_murphy", -20.0, 53.0, 78, "parked", -1, "parked cruiser on 3rd St at PD"),
    ("cop_cruiser_andrew_a", -120.6, 88.3, 78, "parked", -1, "parked cruiser on 4th St at vinish station"),
    ("cop_cruiser_andrew_b", 36.4, 1.7, 78, "parked", -1, "parked cruiser on Main St at MrOne station"),
    ("dog_playto", 19.5, 70.5, 180, "foot", -1, "Playto memorial by the shack door"),
    ("dog_tente007", 34.0, 30.0, 0, "foot", -1, "dachshund by the Tiny House (lot 34)"),
    ("dog_rajasree", -2.0, 45.0, 0, "foot", -1, "dachshund by the Villa (lot 26)"),
    ("subway_logo", -84.0, 117.9, 180, "face", -1, "Subway logo on lot 1 north face (y set in code)"),
    ("lamp_double", -20.0, -12.0, 0, "road", -1, "double street light, Main St W"),
    ("lamp_double", 30.0, -3.0, 0, "road", -1, "double street light, Main St E"),
    ("traffic_light", 44.7, 3.4, 0, "road", -1, "traffic light, Main & Walnut"),
    ("traffic_light", -11.1, -8.5, 0, "road", -1, "traffic light, Main & Broadway"),
]
# School basketball court (same lot as the school, south end).
COURT = ("school_court", 135.4, 7.5, 0, "basketball court, school lot 0 south end")
# Cop patrol routes (ping-pong, on sidewalks near their stations).
# Cops spawn at the route start; model = which cop GLB patrols it.
COP_ROUTES = [
    ("cop_mixamo", (-30.0, 57.0), (-17.5, 57.0)),   # PD cop
    ("cop_psx_1", (30.0, 8.0), (38.0, 8.0)),        # MrOne cop
    ("cop_psx_2", (-126.0, 81.0), (-114.0, 81.0)),  # vinish cop
]
# Trailer park row (x, z, rot): long axis along X; motorhome/camper rotated.
TRAILER_PARK = [
    ("mobile_single_wide", 98.0, 110.0, 0),
    ("mobile_mint", 115.0, 110.0, 0),
    ("rv_motorhome", 125.0, 110.0, 90),
    ("rv_camper", 133.0, 110.0, 90),
]

# ---------------------------------------------------------------- validation
problems = []
notes = []


def check_building_swaps():
    out = []
    for idx, model, rot in BUILDING_SWAPS:
        b = BUILDINGS[idx]
        w, d = footprint(model, rot)
        ok = w <= b["w"] + 1e-6 and d <= b["d"] + 1e-6
        margin = (round(b["w"] - w, 2), round(b["d"] - d, 2))
        if not ok:
            problems.append(f"lot {idx} {model}: footprint {w:.2f}x{d:.2f} "
                            f"exceeds lot {b['w']}x{b['d']}")
        out.append((idx, model, rot))
        notes.append(f"lot {idx:2d} {model:24s} rot={rot:3d} "
                     f"foot {w:5.2f}x{d:<5.2f} lot {b['w']}x{b['d']} "
                     f"margin {margin}")
    return out


def assign_pack_houses():
    """Most-constrained-first: houses that fit the fewest lots go first,
    so the maximum number of houses lands on the 7 free lots."""
    lots = {i: BUILDINGS[i] for i in PACK_LOTS}

    def fits(h):
        fw, fd = REPORT[h]["size"][0], REPORT[h]["size"][2]
        out = []
        for li, b in lots.items():
            for rot, (w, d) in ((0, (fw, fd)), (90, (fd, fw))):
                if w <= b["w"] and d <= b["d"]:
                    out.append((li, rot, w, d))
        return out

    houses = sorted(PACK_HOUSES, key=lambda h: (len(fits(h)),
                    -(REPORT[h]["size"][0] * REPORT[h]["size"][2])))
    assigned = []
    for h in houses:
        options = fits(h)
        if not options:
            fw, fd = REPORT[h]["size"][0], REPORT[h]["size"][2]
            notes.append(f"pack {h}: NO lot fits "
                         f"({fw:.2f}x{fd:.2f}); stays out (staged only)")
            continue
        # best fit = least wasted lot area
        li, rot, w, d = min(options,
                            key=lambda o: lots[o[0]]["w"] * lots[o[0]]["d"] - o[2] * o[3])
        del lots[li]
        assigned.append((li, h, rot))
        notes.append(f"lot {li:2d} {h:24s} rot={rot:3d} "
                     f"foot {w:5.2f}x{d:<5.2f} lot {BUILDINGS[li]['w']}x{BUILDINGS[li]['d']}")
    for li in sorted(lots):
        notes.append(f"lot {li}: left empty (no pack house fits)")
    return assigned


def check_standalone():
    out = []
    for model, x, z, rot, kind, skip_idx, note in STANDALONE:
        w, d = footprint(model, rot)
        # Vidonis: nudge north (lower z) until it clears 3rd Street.
        tries = [(x, z)]
        if model == "gas_station_vidonis":
            tries = [(x, z - k * 0.5) for k in range(7)]
        placed = None
        for (px, pz) in tries:
            ok_b, bad_i = clear_of_buildings(px, pz, w, d, skip_idx=skip_idx,
                                             inset=0.0)
            ok_s, bad_s = clear_of_streets(px, pz, w, d, margin=1.0)
            ok_a = in_arena(px, pz, w, d)
            if kind == "face":
                ok_b, ok_s, ok_a = True, True, True
            elif kind == "road":
                ok_b, ok_s = True, True  # hand-placed on the road
            elif kind == "parked":
                # must sit on/near a street (within road half-width + 2.5 m)
                ok_s = on_or_near_street(px, pz, w, d, extra=2.5)
            elif kind == "foot":
                # off the road surface (may stand on the sidewalk)
                ok_s, bad_s = clear_of_streets(px, pz, w, d, margin=0.0)
            if ok_b and ok_s and ok_a:
                placed = (px, pz)
                break
            last = (ok_b, bad_i, ok_s, bad_s, ok_a)
        if placed is None:
            ok_b, bad_i, ok_s, bad_s, ok_a = last
            problems.append(f"{model} at ({x},{z}) [{kind}]: no clear spot "
                            f"(building={ok_b} #{bad_i}, street={ok_s} {bad_s}, arena={ok_a})")
            continue
        px, pz = placed
        if (px, pz) != (x, z):
            notes.append(f"{model}: nudged to ({px}, {pz}) for street clearance")
        out.append((model, px, pz, rot, kind, skip_idx, note))
    return out


def on_or_near_street(x, z, w, d, extra=2.5):
    """True when the rect is within road half-width + extra of some street
    centreline (i.e. parked on the road/shoulder, not in a yard)."""
    r = rect(x, z, w, d)
    for s in STREETS:
        pts = s["points"]
        for a, b in zip(pts, pts[1:]):
            if rect_seg_dist(r, a[0], a[1], b[0], b[1]) < s["width"] / 2 + extra:
                return True
    return False


def check_court():
    model, x, z, rot, note = COURT
    w, d = footprint(model, rot)
    b = BUILDINGS[0]
    r = rect(x, z, w, d)
    lot = rect(b["x"], b["z"], b["w"], b["d"])
    inside = (r[0] >= lot[0] and r[2] <= lot[2] and r[1] >= lot[1] and r[3] <= lot[3])
    school = rect(b["x"], b["z"], *footprint("school_abandoned", 0))
    overlap = rect_overlap(r, school)
    if not inside:
        problems.append(f"court outside school lot: {r} vs {lot}")
    if overlap:
        problems.append("court overlaps the school model")
    ok_s, bad_s = clear_of_streets(x, z, w, d, margin=1.0)
    if not ok_s:
        problems.append(f"court too close to street {bad_s}")
    notes.append(f"court {model} at ({x},{z}) foot {w:.2f}x{d:.2f} "
                 f"inside_lot={inside} overlap_school={overlap}")
    return (model, x, z, rot)


def check_trailer_park():
    out = []
    for model, x, z, rot in TRAILER_PARK:
        w, d = footprint(model, rot)
        ok_b, bad_i = clear_of_buildings(x, z, w, d, inset=0.0)
        ok_s, bad_s = clear_of_streets(x, z, w, d, margin=1.0)
        ok_a = in_arena(x, z, w, d)
        if not (ok_b and ok_s and ok_a):
            problems.append(f"trailer {model} at ({x},{z}): "
                            f"building={ok_b} #{bad_i} street={ok_s} {bad_s} arena={ok_a}")
            continue
        out.append((model, x, z, rot))
    return out


def place_trees():
    """Deterministic trees: along Main St sidewalks (NPC routes 0/1),
    around the school lot, and scattered in open ground."""
    out = []
    models = ["tree_pine", "tree_pine2", "tree_oak", "tree_oak2",
              "tree_simple_1", "tree_simple_2", "tree_simple_3",
              "tree_simple_4", "tree_simple_5"]
    bushes = ["bush_simple_1", "bush_simple_2", "rock_small", "rock_big"]
    mi = 0

    def try_place(model, x, z, rot=0):
        nonlocal mi
        w, d = footprint(model, rot)
        ok_b, _ = clear_of_buildings(x, z, w, d, inset=0.5)
        ok_s, _ = clear_of_streets(x, z, w, d, margin=0.0)
        if not (ok_b and ok_s and in_arena(x, z, w, d)):
            return False
        # keep trees from stacking on each other
        for (m2, x2, z2, r2) in out:
            if math.hypot(x - x2, z - z2) < 4.0:
                return False
        out.append((model, round(x, 1), round(z, 1), rot))
        mi += 1
        return True

    # Main St sidewalks: walk NPC routes 0/1, offset 2 m to the north side.
    for ri in (0, 1):
        (ax, az), (bx, bz) = NPC_ROUTES[ri]
        length = math.hypot(bx - ax, bz - az)
        steps = int(length // 16)
        for i in range(1, steps):
            t = i / steps
            x = ax + (bx - ax) * t
            z = az + (bz - az) * t
            # offset perpendicular (north side, -z)
            nx, nz = -(bz - az) / length, (bx - ax) / length
            side = -1 if ri == 0 else 1
            try_place(models[mi % len(models)], x + nx * 2 * side, z + nz * 2 * side)
    # School lot corners (inside the lot, clear of the school + court).
    for (x, z) in [(124.0, -24.0), (148.0, -24.0), (124.0, 8.0), (148.0, 8.0),
                   (135.0, -24.0), (122.0, 0.0)]:
        try_place(models[mi % len(models)], x, z)
    # Open ground east of Main, between 3rd/4th and around the track lot.
    for (x, z) in [(70.0, 90.0), (90.0, 95.0), (110.0, 85.0), (130.0, 90.0),
                   (60.0, -50.0), (80.0, -60.0), (100.0, -40.0), (120.0, -70.0),
                   (-60.0, -100.0), (-90.0, -110.0), (-40.0, -120.0),
                   (-100.0, 60.0), (-130.0, 40.0), (-60.0, 80.0)]:
        try_place(models[mi % len(models)], x, z)
    # Bushes/rocks near the shack + along Walnut.
    for k, (x, z) in enumerate([(14.0, 72.0), (21.0, 66.0), (40.0, 20.0),
                                (36.0, 50.0), (45.0, -10.0)]):
        try_place(bushes[k % len(bushes)], x, z)
    # Vinish lamp GLBs at the 8 given lamp positions (keep the lights).
    for (x, z) in LAMP_POSITIONS:
        out.append(("lamp_vinish", round(x, 1), round(z, 1), 0))
    return out


def lay_rails():
    """PBR 8 m straights along both SLRG polylines; 4 m romullus pieces
    for remainders >= 3 m. Returns (model, x, z, rot_deg)."""
    out = []
    for line in (RAIL_MAIN, RAIL_SPUR):
        # walk the polyline, placing pieces end to end
        pos = line[0]
        for a, b in zip(line, line[1:]):
            seg_len = math.hypot(b[0] - a[0], b[1] - a[1])
            dx, dz = (b[0] - a[0]) / seg_len, (b[1] - a[1]) / seg_len
            rot = math.degrees(math.atan2(dx, dz))
            # start where the previous segment left off (pos is on segment)
            # distance from pos to b along the segment
            remaining = math.hypot(b[0] - pos[0], b[1] - pos[1])
            while remaining >= 8.0:
                cx, cz = pos[0] + dx * 4.0, pos[1] + dz * 4.0
                out.append(("rail_pbr_straight", round(cx, 1), round(cz, 1),
                            round(rot, 1)))
                pos = (pos[0] + dx * 8.0, pos[1] + dz * 8.0)
                remaining -= 8.0
            if remaining >= 3.0:
                cx, cz = pos[0] + dx * (remaining / 2), pos[1] + dz * (remaining / 2)
                out.append(("rail_straight_b", round(cx, 1), round(cz, 1),
                            round(rot, 1)))
            pos = b
    return out


def check_cop_routes():
    for ri, (model, (ax, az), (bx, bz)) in enumerate(COP_ROUTES):
        for (x, z) in [(ax, az), (bx, bz)]:
            ok_b, bad_i = clear_of_buildings(x, z, 1.0, 1.0, inset=0.0)
            ok_s, bad_s = clear_of_streets(x, z, 1.0, 1.0, margin=0.0)
            if not (ok_b and ok_s):
                problems.append(f"cop route {ri} {model} point ({x},{z}): "
                                f"building={ok_b} #{bad_i} street={ok_s} {bad_s}")


# ---------------------------------------------------------------- emit
def emit(swaps, pack, standalone, court, trailers, trees, rails):
    lines = []
    lines.append("class_name TownSwap")
    lines.append("extends RefCounted")
    lines.append("## v1.12.0 swap placements, generated by tools/plan_swap.py")
    lines.append("## from the real La Jara map (TownReal) + normalized models.")
    lines.append("## Do not hand-edit: re-run tools/plan_swap.py --emit.")
    lines.append("")
    lines.append("## Building swaps: {idx, model, rot} — model centred on the")
    lines.append("## lot, rot is placement rot_y in radians. The prim box stays")
    lines.append("## as collision + name sign; only its mesh is hidden.")
    lines.append("const BUILDING_SWAPS := [")
    for (idx, model, rot) in swaps + pack:
        lines.append('\t{"idx": %d, "model": "%s", "rot": %.4f},'
                     % (idx, model, math.radians(rot)))
    lines.append("]")
    lines.append("")
    lines.append("## Standalone placements: {model, kind, pos, rot, w, d} — gas")
    lines.append("## stations, trailer park, parked train/cars, dogs, lamps,")
    lines.append("## trees, rails, subway logo. rot is rot_y in radians; w/d is")
    lines.append("## the footprint after rotation (game adds invisible collision")
    lines.append("## for ground/parked/rail kinds). Lamp GLBs at LAMP_POSITIONS")
    lines.append("## are NOT listed here — _build_streetlamp owns them (lights).")
    lines.append("const STANDALONE := [")
    # (model, x, z, rot, kind); lamp_vinish entries are owned by
    # _build_streetlamp, so they are validated but not emitted.
    all_standalone = ([(m, x, z, r, k, sk) for (m, x, z, r, k, sk, _n) in standalone]
                      + [(court[0], court[1], court[2], court[3], "ground", None)]
                      + [(m, x, z, r, "ground", None) for (m, x, z, r) in trailers]
                      + [(m, x, z, r, "ground", None) for (m, x, z, r) in trees
                         if m != "lamp_vinish"]
                      + [(m, x, z, r, "rail", None) for (m, x, z, r) in rails])
    for (model, x, z, rot, kind, *rest) in all_standalone:
        w, d = footprint(model, rot)
        h = REPORT[model]["size"][1]
        hide = ""
        if rest and rest[0] is not None and rest[0] >= 0:
            # This GLB owns that lot: the game hides the lot's prim box
            # (collision stays) so it doesn't poke through the model.
            hide = ', "hide": %d' % rest[0]
        lines.append('\t{"model": "%s", "kind": "%s", "pos": Vector3(%.1f, 0, %.1f), '
                     '"rot": %.4f, "w": %.2f, "d": %.2f, "h": %.2f%s},'
                     % (model, kind, x, z, math.radians(rot), w, d, h, hide))
    lines.append("]")
    lines.append("")
    lines.append("## Cop patrol routes: {model, a, b} (ping-pong, near their")
    lines.append("## stations). Cops spawn at a and patrol to b and back.")
    lines.append("const COP_ROUTES := [")
    for (model, (ax, az), (bx, bz)) in COP_ROUTES:
        lines.append('\t{"model": "%s", "a": Vector3(%.1f, 0, %.1f), '
                     '"b": Vector3(%.1f, 0, %.1f)},'
                     % (model, ax, az, bx, bz))
    lines.append("]")
    lines.append("")
    (ROOT / "town_swap.gd").write_text("\n".join(lines) + "\n")
    return len(all_standalone)


def main():
    emit_flag = "--emit" in sys.argv
    swaps = check_building_swaps()
    pack = assign_pack_houses()
    standalone = check_standalone()
    court = check_court()
    trailers = check_trailer_park()
    trees = place_trees()
    rails = lay_rails()
    check_cop_routes()
    print(f"buildings: {len(BUILDINGS)}, streets: {len(STREETS)}")
    print(f"swaps: {len(swaps)} + pack {len(pack)} = {len(swaps) + len(pack)}")
    print(f"standalone: {len(standalone)}, court: 1, trailers: {len(trailers)}, "
          f"trees/lamps: {len(trees)}, rails: {len(rails)}")
    print(f"cop routes: {len(COP_ROUTES)}")
    print("\n-- notes --")
    for n in notes:
        print(" ", n)
    print("\n-- problems --")
    if problems:
        for p in problems:
            print(" !!", p)
    else:
        print("  none")
    if emit_flag:
        n = emit(swaps, pack, standalone, court, trailers, trees, rails)
        print(f"\nwrote town_swap.gd ({n} standalone placements)")
    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())
