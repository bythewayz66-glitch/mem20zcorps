#!/usr/bin/env python3
"""Generate the real-La-Jara town data for ZCorpse from OpenStreetMap.

Reads town-map/lajara-osm.xml (fetched Dec 8, 2026), projects the
downtown core around 410 Main Street into game coords (0.5 scale, so
the 600 m real core becomes the ~300 m / 10x-area town Jesse asked
for), and writes town_real.gd next to game.gd.

Re-run after any OSM refresh:  python3 town-map/gen_town.py
Do NOT hand-edit town_real.gd — it is generated.

Decisions baked in here (all Jesse's, Dec 8, 2026):
- 410 Main St is the free-roam spawn (game origin).
- 407 Walnut St is the shack's address.
- The tower (Opencode Inc) stands just past the west end of Main St.
- The track lot is a clear 24x18 m dirt lot in the southeast, found by
  scanning for open ground (clear of buildings and streets).
- NPC sidewalks and traffic loops come from the real street lines.
"""
import math
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
OSM = HERE / "lajara-osm.xml"
OUT = HERE.parent / "town_real.gd"

LAT0, LON0 = 37.2748508, -105.9601882  # 410 Main St (spawn = origin)
LAT1, LON1 = 37.2735666, -105.9595740  # 407 Walnut St (shack)
SCALE = 0.5            # real metres -> game metres (600 m core -> 300 m town)
HALF = 150.0           # game half-extent (10x the v1.7.0 town's area)
WIN = HALF / SCALE     # real-metre window half-extent (300 m)


def to_game(lat, lon):
    x = (lon - LON0) * 111320.0 * math.cos(math.radians(LAT0))
    z = -(lat - LAT0) * 110540.0
    return (x * SCALE, z * SCALE)


def to_m(lat, lon):
    x = (lon - LON0) * 111320.0 * math.cos(math.radians(LAT0))
    z = -(lat - LAT0) * 110540.0
    return (x, z)


def fit_line(pts):
    """Total-least-squares line through 2D points -> (center, dir, half_len)."""
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    sxx = sum((p[0] - cx) ** 2 for p in pts)
    syy = sum((p[1] - cy) ** 2 for p in pts)
    sxy = sum((p[0] - cx) * (p[1] - cy) for p in pts)
    theta = 0.5 * math.atan2(2 * sxy, sxx - syy)
    d = (math.cos(theta), math.sin(theta))
    ts = [(p[0] - cx) * d[0] + (p[1] - cy) * d[1] for p in pts]
    half_len = max(abs(t) for t in ts)
    return (cx, cy), d, half_len


def line_intersect(c1, d1, c2, d2):
    """Intersection of two 2D lines (center, dir) -> (x, y) or None."""
    den = d1[0] * d2[1] - d1[1] * d2[0]
    if abs(den) < 1e-6:
        return None
    dx, dy = c2[0] - c1[0], c2[1] - c1[1]
    t = (dx * d2[1] - dy * d2[0]) / den
    return (c1[0] + t * d1[0], c1[1] + t * d1[1])


def seg_dist(px, pz, ax, az, bx, bz):
    """Distance from point to segment."""
    vx, vz = bx - ax, bz - az
    l2 = vx * vx + vz * vz
    if l2 == 0:
        return math.hypot(px - ax, pz - az)
    t = max(0.0, min(1.0, ((px - ax) * vx + (pz - az) * vz) / l2))
    return math.hypot(px - (ax + t * vx), pz - (az + t * vz))


def main():
    tree = ET.parse(OSM)
    root = tree.getroot()
    nodes = {}
    for n in root.iter("node"):
        nodes[n.get("id")] = (float(n.get("lat")), float(n.get("lon")))

    def way_pts(w):
        out = []
        for nd in w.findall("nd"):
            p = nodes.get(nd.get("ref"))
            if p:
                out.append(p)
        return out

    def tags(w):
        return {t.get("k"): t.get("v") for t in w.findall("tag")}

    # --- buildings: AABB rects in game coords ---------------------------
    buildings = []
    for w in root.iter("way"):
        tg = tags(w)
        if "building" not in tg:
            continue
        pts = way_pts(w)
        if len(pts) < 3:
            continue
        g = [to_game(la, lo) for la, lo in pts]
        xs = [p[0] for p in g]
        zs = [p[1] for p in g]
        cx, cz = (min(xs) + max(xs)) / 2, (min(zs) + max(zs)) / 2
        if abs(cx) > HALF or abs(cz) > HALF:
            continue
        bw, bd = max(xs) - min(xs), max(zs) - min(zs)
        if bw < 2.0 or bd < 2.0:
            continue
        lv = tg.get("building:levels")
        try:
            h = 3.5 * float(lv) if lv else None
        except ValueError:
            h = None
        if h is None:
            h = 7.0 if tg.get("building") in ("commercial", "retail", "office") else 5.0
        h = max(3.5, min(16.0, h))
        buildings.append({
            "x": round(cx, 1), "z": round(cz, 1),
            "w": round(min(bw, 40.0), 1), "d": round(min(bd, 40.0), 1),
            "h": round(h, 1), "name": tg.get("name", ""),
        })
    print(f"buildings in window: {len(buildings)}")

    # --- streets: named highway polylines in game coords ----------------
    streets = []
    by_name = {}
    for w in root.iter("way"):
        tg = tags(w)
        if "highway" not in tg or "name" not in tg:
            continue
        pts = way_pts(w)
        if len(pts) < 2:
            continue
        g = [to_game(la, lo) for la, lo in pts]
        # Drop duplicate points, then clip the polyline to the arena:
        # a way that only crosses the window keeps its in-window stretch,
        # so no road strip floats past the edge of the ground.
        clean = []
        for p in g:
            if not clean or math.hypot(p[0] - clean[-1][0], p[1] - clean[-1][1]) > 0.5:
                if abs(p[0]) <= HALF and abs(p[1]) <= HALF:
                    clean.append(p)
        if len(clean) < 2:
            continue
        if not any(abs(p[0]) <= HALF + 5 and abs(p[1]) <= HALF + 5 for p in clean):
            continue
        hw = tg["highway"]
        width = 7.0 if hw in ("primary", "secondary", "tertiary") else 6.0
        if hw == "service":
            width = 4.0
        by_name.setdefault(tg["name"], []).extend(clean)
        streets.append({"name": tg["name"], "width": width, "points": clean})
    print(f"street ways in window: {len(streets)}")

    # --- railways: San Luis & Rio Grande line, real OSM polylines -------
    # v1.12.0: the swap lays track pieces along these lines (TownSwap
    # STANDALONE), so the generator owns the ground truth. Same clipping
    # as streets: in-window points only, duplicates dropped.
    railways = []
    for w in root.iter("way"):
        tg = tags(w)
        if tg.get("railway") != "rail":
            continue
        pts = way_pts(w)
        if len(pts) < 2:
            continue
        g = [to_game(la, lo) for la, lo in pts]
        clean = []
        for p in g:
            if not clean or math.hypot(p[0] - clean[-1][0], p[1] - clean[-1][1]) > 0.5:
                if abs(p[0]) <= HALF and abs(p[1]) <= HALF:
                    clean.append(p)
        if len(clean) < 2:
            continue
        railways.append({"id": w.get("id"), "name": tg.get("name", ""),
                         "points": clean})
    print(f"railway ways in window: {len(railways)}")

    def street_line(*names):
        pts = []
        for n in names:
            # Fit on the in-window points only: the OSM ways run far
            # beyond the arena, and an unclipped fit would send the
            # NPC/traffic routes off the map.
            pts.extend([p for p in by_name.get(n, [])
                        if abs(p[0]) <= HALF and abs(p[1]) <= HALF])
        if len(pts) < 2:
            raise SystemExit(f"street line missing points: {names}")
        c, d, hl = fit_line(pts)
        # Clamp the ends so the line stays inside the arena.
        hl = min(hl, HALF - 8.0)
        return c, d, hl

    main_c, main_d, main_hl = street_line("East Main Street", "West Main Street")
    walnut_c, walnut_d, walnut_hl = street_line("Walnut Street")
    third_c, third_d, third_hl = street_line("3rd Street")
    bway_c, bway_d, bway_hl = street_line("Broadway Avenue")
    print(f"Main line: center {main_c} dir {main_d} half_len {main_hl:.1f}")
    print(f"Walnut line: center {walnut_c} dir {walnut_d} half_len {walnut_hl:.1f}")
    print(f"3rd line: center {third_c} dir {third_d} half_len {third_hl:.1f}")
    print(f"Broadway line: center {bway_c} dir {bway_d} half_len {bway_hl:.1f}")

    def line_ends(c, d, hl):
        return ((c[0] - d[0] * hl, c[1] - d[1] * hl),
                (c[0] + d[0] * hl, c[1] + d[1] * hl))

    def offset_line(c, d, hl, off):
        # perpendicular (-dz, dx); off>0 is one side, off<0 the other
        p = (-d[1], d[0])
        a = (c[0] - d[0] * hl + p[0] * off, c[1] - d[1] * hl + p[1] * off)
        b = (c[0] + d[0] * hl + p[0] * off, c[1] + d[1] * hl + p[1] * off)
        return [a, b]

    # --- fixed landmarks -------------------------------------------------
    # The shack: 407 Walnut as geocoded sits ON Walnut Street's
    # centerline (Nominatim interpolates addresses onto the street), so
    # set it back 10 m to the west side of the road, onto its lot like a
    # real house — otherwise the road itself would run through the shack.
    w_perp = (-walnut_d[1], walnut_d[0])
    if w_perp[0] > 0:
        w_perp = (-w_perp[0], -w_perp[1])
    shack_geo = to_game(LAT1, LON1)
    shack = (shack_geo[0] + w_perp[0] * 10.0, shack_geo[1] + w_perp[1] * 10.0)
    shack_pos = (round(shack[0], 1), round(shack[1], 1))
    print(f"shack (407 Walnut, set back from the road): {shack_pos}")

    # Tower: just past the west end of Main Street (the end with the
    # smaller x, since Main runs east-west).
    m_ends = line_ends(main_c, main_d, main_hl)
    west = min(m_ends, key=lambda p: p[0])
    tower = (west[0] + main_d[0] * -14.0, west[1] + main_d[1] * -14.0)
    # main_d points east (from west end to east end); step further west.
    if main_d[0] < 0:
        tower = (west[0] - main_d[0] * -14.0, west[1] - main_d[1] * -14.0)
    tower_pos = (round(tower[0], 1), round(tower[1], 1))
    print(f"tower (west end of Main): {tower_pos}")

    # Track lot: scan the southeast quadrant for a clear 24x18 m rect.
    def rect_clear(cx, cz, w, d, margin=3.0):
        for b in buildings:
            if (abs(cx - b["x"]) < (w + b["w"]) / 2 + margin
                    and abs(cz - b["z"]) < (d + b["d"]) / 2 + margin):
                return False
        for s in streets:
            pts = s["points"]
            for i in range(len(pts) - 1):
                if seg_dist(cx, cz, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1]) < 16.0:
                    return False
        return True

    track_pos = None
    for gz in range(60, 131, 5):
        for gx in range(60, 131, 5):
            if rect_clear(gx, gz, 24, 18):
                track_pos = (float(gx), float(gz))
                break
        if track_pos:
            break
    if track_pos is None:
        raise SystemExit("no clear track lot found in the southeast quadrant")
    print(f"track lot: {track_pos}")

    # Drop buildings under the shack / tower / track lot.
    def overlaps(b, cx, cz, w, d, margin=1.0):
        return (abs(b["x"] - cx) < (w + b["w"]) / 2 + margin
                and abs(b["z"] - cz) < (d + b["d"]) / 2 + margin)

    kept = []
    for b in buildings:
        if overlaps(b, shack_pos[0], shack_pos[1], 8, 6):
            print(f"  dropping building under shack: {b}")
            continue
        if overlaps(b, tower_pos[0], tower_pos[1], 8, 9.5):
            print(f"  dropping building under tower: {b}")
            continue
        if overlaps(b, track_pos[0], track_pos[1], 24, 18):
            print(f"  dropping building under track lot: {b}")
            continue
        kept.append(b)
    buildings = kept
    print(f"buildings kept: {len(buildings)}")

    # --- NPC sidewalk routes --------------------------------------------
    # Collision model (mirrored in game.gd roam_blocked): real footprints
    # are tilted ~12 deg, so their AABBs overstate them by ~1-2 m. The
    # game insets building rects by 1.5 m when testing; the same inset
    # applies here when picking which side of each street the sidewalk
    # runs on — take the clearer side.
    def point_blocked(x, z):
        for b in buildings:
            if (abs(x - b["x"]) <= b["w"] / 2 - 1.5
                    and abs(z - b["z"]) <= b["d"] / 2 - 1.5):
                return ("building", b["x"], b["z"], b["name"])
        for cx, cz, w, d in ((tower_pos[0], tower_pos[1], 8, 9.5),
                             (shack_pos[0], shack_pos[1], 8, 6)):
            if abs(x - cx) <= w / 2 + 0.5 and abs(z - cz) <= d / 2 + 0.5:
                return ("landmark", cx, cz, "")
        return None

    def route_blocked(a, b):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 2))
        hits = []
        for j in range(n + 1):
            x = a[0] + (b[0] - a[0]) * j / n
            z = a[1] + (b[1] - a[1]) * j / n
            hit = point_blocked(x, z)
            if hit:
                hits.append((round(x, 1), round(z, 1), hit))
        return hits

    def pick_side(c, d, hl, off):
        a = offset_line(c, d, hl, off)
        b = offset_line(c, d, hl, -off)
        ha, hb = route_blocked(*a), route_blocked(*b)
        return a if len(ha) <= len(hb) else b

    npc_routes = [
        # Main Street gets both sidewalks (checked below, not picked).
        offset_line(main_c, main_d, main_hl - 4, 6.5),
        offset_line(main_c, main_d, main_hl - 4, -6.5),
        pick_side(walnut_c, walnut_d, walnut_hl - 4, 6.5),
        pick_side(third_c, third_d, third_hl - 4, 6.5),
    ]

    # Clip each sidewalk to its longest clear stretch: real buildings
    # front these streets, so a straight offset line can clip a corner
    # (the police station on 3rd, a storefront on Walnut). The NPCs
    # ping-pong the clear stretch instead of walking through a wall.
    def clip_route(a, b):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 2))
        pts = [(a[0] + (b[0] - a[0]) * j / n, a[1] + (b[1] - a[1]) * j / n)
               for j in range(n + 1)]
        clear = [point_blocked(x, z) is None for x, z in pts]
        best = (0, 0)
        start = None
        for j, ok in enumerate(clear + [False]):
            if ok and start is None:
                start = j
            elif not ok and start is not None:
                if j - start > best[1] - best[0]:
                    best = (start, j)
                start = None
        s, e = best
        if e - s < 20:
            return [a, b]
        return [pts[s], pts[e - 1]]

    npc_routes = [clip_route(r[0], r[1]) for r in npc_routes]
    for i, r in enumerate(npc_routes):
        print(f"NPC route {i}: ({r[0][0]:.1f},{r[0][1]:.1f}) -> ({r[1][0]:.1f},{r[1][1]:.1f})")

    # --- traffic loops ----------------------------------------------------
    # Rectangle: Main St + 3rd St crossed by Walnut + Broadway.
    c_mw = line_intersect(main_c, main_d, walnut_c, walnut_d)
    c_mb = line_intersect(main_c, main_d, bway_c, bway_d)
    c_tw = line_intersect(third_c, third_d, walnut_c, walnut_d)
    c_tb = line_intersect(third_c, third_d, bway_c, bway_d)
    if None in (c_mw, c_mb, c_tw, c_tb):
        raise SystemExit("traffic rectangle lines do not intersect")
    rect_loop = [c_mb, c_mw, c_tw, c_tb]
    print(f"traffic rect corners: {rect_loop}")
    main_ends = line_ends(main_c, main_d, main_hl - 16)
    walnut_ends = line_ends(walnut_c, walnut_d, walnut_hl - 4)
    third_ends = line_ends(third_c, third_d, third_hl - 4)
    traffic_loops = [
        {"points": rect_loop, "loop": True},
        {"points": [main_ends[0], main_ends[1]], "loop": False},
        {"points": [walnut_ends[0], walnut_ends[1]], "loop": False},
        {"points": [third_ends[0], third_ends[1]], "loop": False},
    ]
    traffic_spawns = [
        {"kind": "car", "variant": "red", "loop": 0, "at": 0},
        {"kind": "car", "variant": "blue", "loop": 0, "at": 1},
        {"kind": "car", "variant": "purple", "loop": 0, "at": 2},
        {"kind": "truck", "variant": "", "loop": 1, "at": 0},
        {"kind": "car", "variant": "red", "loop": 1, "at": 1},
        {"kind": "motorcycle", "variant": "", "loop": 2, "at": 0},
        {"kind": "bike", "variant": "", "loop": 3, "at": 0},
    ]

    # --- self-check: every route/loop must be clear ----------------------
    # (same collision model as the game: buildings inset 1.5 m, tower and
    # shack exact + 0.5 m). Fail loudly instead of shipping a route
    # through a wall.
    problems = []
    for i, r in enumerate(npc_routes):
        h = route_blocked(r[0], r[1])
        if h:
            problems.append(f"NPC route {i}: {h}")
    for i, lp in enumerate(traffic_loops):
        pts = lp["points"]
        segs = ([(pts[k], pts[(k + 1) % len(pts)]) for k in range(len(pts))] if lp["loop"]
                else [(pts[k], pts[k + 1]) for k in range(len(pts) - 1)])
        h = [s for a, b in segs for s in route_blocked(a, b)]
        if h:
            problems.append(f"traffic loop {i}: {h}")
    if problems:
        for p in problems:
            print("CLEARANCE FAIL:", p)
        raise SystemExit("routes run through buildings — fix the generator")
    print("clearance: all NPC routes + traffic loops clear")

    # --- streetlamps along Main + parked cars -----------------------------
    lamps = []
    n_lamps = int((main_hl * 2) / 25)
    for i in range(n_lamps + 1):
        t = -main_hl + 4 + i * 25.0
        if t > main_hl - 4:
            break
        bx = main_c[0] + main_d[0] * t
        bz = main_c[1] + main_d[1] * t
        p = (-main_d[1], main_d[0])
        side = 5.0 if i % 2 == 0 else -5.0
        lamps.append((round(bx + p[0] * side, 1), round(bz + p[1] * side, 1)))
    parked = []
    for frac, variant, rot_extra in ((0.30, "purple", 0.1), (0.62, "blue", 3.2)):
        t = -main_hl + frac * (main_hl * 2)
        bx = main_c[0] + main_d[0] * t
        bz = main_c[1] + main_d[1] * t
        p = (-main_d[1], main_d[0])
        parked.append({
            "pos": (round(bx + p[0] * 3.2, 1), round(bz + p[1] * 3.2, 1)),
            "rot": round(math.atan2(main_d[0], main_d[1]) + rot_extra, 2),
            "variant": variant,
        })

    # --- visual sidewalk segments (v1.26.0 A1) ----------------------------
    # The original 4 NPC_ROUTES were long straight strips fit to a whole
    # street; that left sidewalks visually scattered/misaligned where the
    # real OSM road polyline bends. Generate sidewalk strips per road
    # segment, offset to both sides of each named street, so every sidewalk
    # lines up with the road it belongs to. NPC_ROUTES remain the walking
    # routes (clipped to clear stretches) and are not hand-edited.
    sidewalk_segs = []
    for st in streets:
        pts = st["points"]
        half_w = float(st["width"]) / 2.0 + 1.1
        for i in range(len(pts) - 1):
            a = pts[i]
            b = pts[i + 1]
            dx = b[0] - a[0]
            dz = b[1] - a[1]
            seg_len = math.hypot(dx, dz)
            if seg_len < 2.0:
                continue
            nx = -dz / seg_len
            nz = dx / seg_len
            # shorten slightly to reduce corner overlap clutter
            trim = min(0.8, seg_len * 0.1)
            ax = a[0] + dx / seg_len * trim
            az = a[1] + dz / seg_len * trim
            bx = b[0] - dx / seg_len * trim
            bz = b[1] - dz / seg_len * trim
            for side in (-1.0, 1.0):
                sa = (ax + nx * half_w * side, az + nz * half_w * side)
                sb = (bx + nx * half_w * side, bz + nz * half_w * side)
                # keep inside arena
                if max(abs(sa[0]), abs(sa[1]), abs(sb[0]), abs(sb[1])) > HALF - 1.0:
                    continue
                sidewalk_segs.append([sa, sb])
    print(f"sidewalk segs: {len(sidewalk_segs)}")

    # --- emit town_real.gd ------------------------------------------------
    def v3(p):
        return "Vector3(%.1f, 0, %.1f)" % (p[0], p[1])

    def v3y(p, y):
        return "Vector3(%.1f, %.1f, %.1f)" % (p[0], y, p[1])

    lines = []
    lines.append("class_name TownReal")
    lines.append("extends RefCounted")
    lines.append("## Real La Jara, generated from OpenStreetMap by")
    lines.append("## town-map/gen_town.py — do not hand-edit, re-run the generator.")
    lines.append("## Centre is 410 Main St (the free-roam spawn); 0.5 scale, so the")
    lines.append("## 600 m real downtown core is the ~300 m / 10x-area town.")
    lines.append("")
    lines.append("const HALF := %.1f" % HALF)
    lines.append("const PLAYER_START := Vector3(0, 0, 0)")
    lines.append("const SHACK_POS := %s" % v3(shack_pos))
    lines.append("const TOWER_POS := %s" % v3(tower_pos))
    lines.append("const TRACK_POS := %s" % v3(track_pos))
    lines.append("")
    lines.append("## Buildings: {x, z, w, d, h, name} — axis-aligned footprint")
    lines.append("## rects (the real footprints are tilted ~12 deg; the AABB is the")
    lines.append("## primitive approximation) + height. Named ones keep their name")
    lines.append("## for the pause-map labels.")
    lines.append("const BUILDINGS := [")
    for b in buildings:
        nm = b["name"].replace('"', "")
        lines.append('\t{"x": %.1f, "z": %.1f, "w": %.1f, "d": %.1f, "h": %.1f, "name": "%s"},'
                     % (b["x"], b["z"], b["w"], b["d"], b["h"], nm))
    lines.append("]")
    lines.append("")
    lines.append("## Streets: {name, width, points} — real OSM polylines, drawn as")
    lines.append("## road strips and used for the current-street minimap label.")
    lines.append("const STREETS := [")
    for s in streets:
        pts = ", ".join(v3(p) for p in s["points"])
        lines.append('\t{"name": "%s", "width": %.1f, "points": [%s]},' % (s["name"], s["width"], pts))
    lines.append("]")
    lines.append("")
    lines.append("## Railways: San Luis & Rio Grande line — real OSM polylines")
    lines.append("## (way id in a comment). The v1.12.0 swap lays track pieces")
    lines.append("## along these lines; see TownSwap STANDALONE kind \"rail\".")
    lines.append("const RAILWAYS := [")
    for r in railways:
        pts = ", ".join(v3(p) for p in r["points"])
        nm = r["name"].replace('"', "")
        lines.append('\t{"id": %s, "name": "%s", "points": [%s]},  # way %s'
                     % (r["id"], nm, pts, r["id"]))
    lines.append("]")
    lines.append("")
    lines.append("## NPC sidewalk routes: [from, to] ping-pong segments.")
    lines.append("const NPC_ROUTES := [")
    for r in npc_routes:
        lines.append("\t[%s, %s]," % (v3(r[0]), v3(r[1])))
    lines.append("]")
    lines.append("")
    lines.append("## Visual sidewalk strips aligned to road segments (v1.26.0 A1).")
    lines.append("const SIDEWALK_SEGS := [")
    for r in sidewalk_segs:
        lines.append("\t[%s, %s]," % (v3(r[0]), v3(r[1])))
    lines.append("]")
    lines.append("")
    lines.append("## Traffic loops: {points, loop} — closed rectangle or ping-pong.")
    lines.append("const TRAFFIC_LOOPS := [")
    for lp in traffic_loops:
        pts = ", ".join(v3(p) for p in lp["points"])
        lines.append('\t{"points": [%s], "loop": %s},' % (pts, "true" if lp["loop"] else "false"))
    lines.append("]")
    lines.append("")
    lines.append("## Traffic spawns: {kind, variant, loop, at}.")
    lines.append("const TRAFFIC_SPAWNS := [")
    for sp in traffic_spawns:
        lines.append('\t{"kind": "%s", "variant": "%s", "loop": %d, "at": %d},'
                     % (sp["kind"], sp["variant"], sp["loop"], sp["at"]))
    lines.append("]")
    lines.append("")
    lines.append("## Streetlamps along Main Street + parked cars on Main.")
    lines.append("const LAMP_POSITIONS := [%s]" % ", ".join(v3(p) for p in lamps))
    lines.append("const PARKED_CARS := [")
    for pk in parked:
        lines.append('\t{"pos": %s, "rot": %.2f, "variant": "%s"},' % (v3(pk["pos"]), pk["rot"], pk["variant"]))
    lines.append("]")
    lines.append("")
    OUT.write_text("\n".join(lines) + "\n")
    print(f"wrote {OUT} ({len(lines)} lines)")


if __name__ == "__main__":
    main()
