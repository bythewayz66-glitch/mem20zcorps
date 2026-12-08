#!/usr/bin/env python3
"""Clearance check for generated town_real.gd: sample every NPC route
and traffic loop every 2 m and report any sample inside a building
footprint (+0.5 m margin), the tower, or the shack."""
import math
import re
from pathlib import Path

src = Path("town_real.gd").read_text()


def vecs(s):
    return [(float(a), float(b))
            for a, b in re.findall(r"Vector3\(([-\d.]+), 0, ([-\d.]+)\)", s)]


bsec = src.split("const BUILDINGS := [")[1].split("\n]\n")[0]
buildings = [(float(a), float(b), float(c), float(d)) for a, b, c, d in
             re.findall(r'"x": ([-\d.]+), "z": ([-\d.]+), "w": ([-\d.]+), "d": ([-\d.]+)', bsec)]
extra = [(-86.2, -24.0, 8, 9.5), (27.2, 71.0, 8, 6)]  # tower, shack


def blocked(x, z):
    for bx, bz, w, d in buildings + extra:
        if abs(x - bx) <= w / 2 + 0.5 and abs(z - bz) <= d / 2 + 0.5:
            return (bx, bz)
    return None


def sample(a, b, bad):
    n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 2))
    for j in range(n + 1):
        x = a[0] + (b[0] - a[0]) * j / n
        z = a[1] + (b[1] - a[1]) * j / n
        hit = blocked(x, z)
        if hit:
            bad.append((round(x, 1), round(z, 1), hit))


nsec = src.split("const NPC_ROUTES := [")[1].split("\n]\n")[0]
routes = [vecs(r) for r in re.findall(r"\[Vector3[^\n]+", nsec)]
for i, r in enumerate(routes):
    bad = []
    sample(r[0], r[1], bad)
    print("NPC route", i, "blocked:", bad[:6] if bad else "none")

tsec = src.split("const TRAFFIC_LOOPS := [")[1].split("\n]\n")[0]
loops = re.findall(r'"points": \[([^\]]+)\], "loop": (true|false)', tsec)
for i, (pts, lp) in enumerate(loops):
    pv = vecs(pts)
    bad = []
    segs = ([(pv[k], pv[(k + 1) % len(pv)]) for k in range(len(pv))] if lp == "true"
            else [(pv[k], pv[k + 1]) for k in range(len(pv) - 1)])
    for a, b in segs:
        sample(a, b, bad)
    print("traffic loop", i, "blocked:", bad[:6] if bad else "none")
