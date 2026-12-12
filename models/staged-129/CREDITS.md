# Staged for 1.29 — credits and notes

Staged Dec 11, 2026 by Playto at Jesse's go-ahead. Excluded from APK export
until integrated in 1.29 (see export_presets.cfg exclude_filter).

## police-interior.glb
- Source: 3DAssets.dev "Police Station and Detective Office" pack,
  https://3dassets.dev/packs/police-station-and-detective-office
- Licence: **CC0 1.0** — commercial use, no attribution required.
- This file is the pack's starter scene (all pieces placed: lobby/counter,
  squad room, barred cell, detective office), dequantized with
  tools/dequantize_glb.py because the original required
  KHR_mesh_quantization, which Godot 4.7.2 cannot import.
- Verified Dec 11, 2026: Godot 4.7.2 headless import + load; AABB
  14.7 x 3.05 x 11.0 m, ~71k triangles, 877 MeshInstance3D.
- Builder note: 877 mesh instances is a lot of draw calls on phone — merge
  static geometry (or rebuild from individual pieces via the pack manifest
  https://3dassets.dev/api/v1/packs/police-station-and-detective-office)
  and report frame cost.
- Replaces the MrOne police station (CC BY-NC, must not ship) for A10.

## police-exterior.glb
- "Small Town Police Station" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0
- Source page: https://vinish.dev/free-3d-models/police-and-fire-stations
- Licence: **CC BY 4.0** — free for personal and commercial use; the credit
  line above must appear in the in-game credits.
- One-floor brick station, pitched roof, pillared porch, blue lanterns,
  patrol cars, lawn. 1.1 MB, 23,846 triangles, single mesh/node,
  44.0 x 40.0 x 6.8 m (whole plot incl. lawn/cars).
- Builder note: plot is large for the town lot — strip lawn/cars/plot or
  scale to fit; building itself is the keeper. Exterior half of Jesse's
  two-gate rule (enterable only when interior built AND town model upgraded).
