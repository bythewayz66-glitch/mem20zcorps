#!/usr/bin/env python3
"""Build tower.pck and track.pck for ZCorpse content packs.

Usage:
  GODOT_BIN=/usr/local/bin/godot4 python3 tools/build_packs.py --out dist/packs

Builds reproducible content packs from the current checkout. Pack file lists are
derived from the tower/track model references in game.gd/boss.gd/zombie.gd.
Shared assets (e.g. sanremo_70 used by both town and track) stay in core.
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# Tower-only models (referenced by tower floor builders, tower monsters, and
# OpenClaw roof boss). Derived from game.gd, boss.gd, zombie.gd.
TOWER_MODEL_BASES = [
    "boardroom_table",
    "office_chair",
    "office_desk",
    "office_bookshelf",
    "office_coatstand",
    "monster_cage_skeleton",
    "monster_containment_cell",
    "monster_stasis_tube",
    "monster_specimen_tank",
    "monster_specimen_rack",
    "monster_bones_set",
    "monster_bone_warrior",
    "monster_skeleton",
    "floor4_leather_chair",
    "floor4_victorian_painting",
    "security_monitor_bank",
    "security_cctv_camera",
    "security_body_scanner",
    "security_turnstile",
    "security_locker",
    "openclaw_robot",
    "openclaw_robot_new",
    "openclaw-robot-new",
]

# Track-only models (referenced by _build_track_course). sanremo_70 is
# intentionally NOT included because it is also placed in town (town_swap.gd)
# as the parked showpiece at Track Lot (108,0,62), so it is shared and stays in core.
TRACK_MODEL_BASES = [
    "track_start_finish",
    "track_straight",
    "track_curve",
    "track_chicane",
    "track_bridge",
    "track_slope",
    "track_checkpoint_arch",
    "track_gokart_gantry",
    "track_tyre_stack",
    "track_bollard_cone",
]


def collect_model_files(bases: list[str]) -> list[str]:
    out: list[str] = []
    swap = ROOT / "models" / "swap"
    all_bases = set(TOWER_MODEL_BASES + TRACK_MODEL_BASES)
    # also know other model stems present on disk to avoid overmatching
    disk_glb_bases = {p.name[:-4] for p in swap.glob("*.glb")}
    for base in bases:
        # include the .glb, its .import, and any associated textures/imports
        # (textures share the basename prefix, e.g. office_chair_0.png).
        # Avoid overmatching a different model whose name extends this base
        # (e.g. track_start_finish must not capture track_start_finish_gantry_*).
        seen: set[str] = set()
        for p in sorted(swap.glob(f"{base}*")):
            if not p.is_file():
                continue
            if p.suffix.lower() not in {".glb", ".png", ".jpg", ".jpeg", ".import"}:
                continue
            name = p.name
            # exact GLB files for this base only
            if name == f"{base}.glb" or name == f"{base}.glb.import":
                pass
            elif name.startswith(f"{base}_"):
                # belongs to a different GLB base that also starts with base_?
                belongs_to_other = False
                for other in disk_glb_bases:
                    if other == base:
                        continue
                    if name == other or name.startswith(other + ".") or name.startswith(other + "_"):
                        belongs_to_other = True
                        break
                if belongs_to_other:
                    continue
            else:
                continue
            rel = p.relative_to(ROOT).as_posix()
            if rel in seen:
                continue
            seen.add(rel)
            out.append(rel)
    # stable order
    return sorted(set(out))


def godot_export_pack(godot: str, preset: str, out_path: Path) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = [godot, "--headless", "--path", str(ROOT), "--export-pack", preset, str(out_path)]
    print("+", " ".join(cmd))
    proc = subprocess.run(cmd, cwd=ROOT)
    if proc.returncode != 0:
        raise SystemExit(proc.returncode)
    if not out_path.exists() or out_path.stat().st_size == 0:
        raise SystemExit(f"pack not created: {out_path}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="dist/packs", help="Output directory for .pck files")
    ap.add_argument("--godot", default=os.environ.get("GODOT_BIN") or shutil.which("godot") or shutil.which("godot4") or "/usr/local/bin/godot4")
    ap.add_argument("--list-only", action="store_true", help="Print derived file lists and exit")
    args = ap.parse_args()

    tower_files = collect_model_files(TOWER_MODEL_BASES)
    track_files = collect_model_files(TRACK_MODEL_BASES)
    overlap = sorted(set(tower_files) & set(track_files))
    if overlap:
        print("ERROR: overlap between tower and track packs:", overlap, file=sys.stderr)
        return 2

    print(f"tower files: {len(tower_files)}")
    for f in tower_files:
        print("  TOWER", f)
    print(f"track files: {len(track_files)}")
    for f in track_files:
        print("  TRACK", f)

    if args.list_only:
        return 0

    out_dir = Path(args.out)
    if not out_dir.is_absolute():
        out_dir = ROOT / out_dir
    godot_export_pack(args.godot, "TowerPack", out_dir / "tower.pck")
    godot_export_pack(args.godot, "TrackPack", out_dir / "track.pck")

    for name in ("tower.pck", "track.pck"):
        p = out_dir / name
        print(f"{name}\t{p.stat().st_size} bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
