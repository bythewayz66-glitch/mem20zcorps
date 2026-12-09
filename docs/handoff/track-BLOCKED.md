# Race Track (v1.16.0) — BLOCKED (APK export)

## Build
- Build: Race Track → v1.16.0, versionCode 19
- Repo: `https://github.com/bythewayz66-glitch/mem20zcorps`
- Local checkout: `/home/userland/mem20zcorps`
- Branch: `main`
- Work commit: `41b48622ce55c8c6a6a923eb9dbb7b3f471dfffa`

## Status
Code/models/tests/version bump are implemented and passing. **APK export is BLOCKED** on this machine (missing Godot Android export templates, same blocker as Floor 3/4). No APK was produced/faked.

## What was built
- Gas station moved off Track Lot: `gas_station_small` moved from `Vector3(110.0, 0, 60.0)` (TRACK_POS lot) to `Vector3(130.0, 0, 90.0)` in `town_swap.gd`.
- Track Lot dressed with representative track pieces (standalone ground placements around TRACK_POS `110,0,60`): `track_checkpoint_arch` (110,0,52), `track_grandstand` (124,0,60), `track_pit_garage` (96,0,60), `track_control_tower` (110,0,72), `track_tyre_stack` x2 (104,0,52 / 116,0,52), `track_bollard_cone` x2 (102,0,68 / 118,0,68), `track_flag_post` x2 (100,0,54 / 120,0,54). No car-containing pieces placed (`86-pit-garage-block` and `87-start-finish-gantry` not placed; contain cars).
- Drivable race track course added as own level (`Levels.TRACK_INDEX = 10`, layout `track`, half 60.0, "La Jara Race Track"). Entered on foot from town Track Lot entry (`TOWN_TRACK_POS + Vector3(0,0,-10)`), prompt: `RACE TRACK — ENTER  [E]  (DRIVING LOCKED)`.
- Track course scene (`_build_track_course`) includes track kit pieces: start/finish, straights, curves, chicane, bridge, slope, checkpoint arch, go-kart gantry prop, tyre stacks, bollard cones, entry/exit signage, boundary walls, lights. Exit prompt: `LEAVE TRACK  [E]  (DRIVING ARRIVES WITH CAR BUILD)`.
- Driving locked with clear prompts; no car/vehicle/driving code paths added (no vehicle state/methods).
- Normalized track models 71-89 into `models/swap/track_*.glb` (+ Godot-imported textures/import files). Added 90-95 as box fallback GLBs (see deviations). Updated `models/swap/_report.json` (131 entries total).
- Added `tests/track_test.gd`. Updated level-count expectations in floor2/floor3/floor4/roam/tower tests for 11 levels.

## Model deviations / known gaps
- Track source models `90-95` (`track_tyre_stack`, `track_flag_post`, `track_gokart_gantry`, `track_kerb_section`, `track_bollard_cone`, `track_apex_marker_cone`) were KHR_mesh_quantization GLBs (scale 0.01) that were not importable by Godot 4.7.2 headless on this machine (same class of issue as Floor 3 security 56-59). Box-geometry fallback GLBs were created in `models/swap/` with representative sizes; original source GLBs remain in `models/swap_src/`. Reported in `models/swap/_report.json` as `src: models/swap_src/(box fallback - original KHR_mesh_quantization GLB not importable in Godot 4.7.2)`.
- Security models 56-59 remain box fallbacks from Floor 3 (previously reported).
- No car/vehicle/driving implemented (locked by brief). Track pieces containing cars (86 pit garage block, 87 start/finish gantry) were not placed.

## APK export blocker
Godot 4.7.2 Android export templates missing on this machine:
- Missing: `/root/.local/share/godot/export_templates/4.7.2.stable/android_debug.apk` (and release)
- `--install-android-build-template` failed: `ERROR: Condition "!FileAccess::exists(source_zip)" is true. Returning: ERR_CANT_OPEN` (no local template zip found).
- JDK/SDK present: `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64`, `ANDROID_SDK_ROOT=/opt/android-sdk`, `aapt2` at `/usr/bin/aapt2`.
- No APK produced/faked.

Export command attempted:
```bash
cd /home/userland/mem20zcorps
JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 ANDROID_SDK_ROOT=/opt/android-sdk GODOT_BIN=/usr/local/bin/godot4 python3 tools/run_zcorpse_export.py
```

## Test results (all passing)
Run with: `timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/<name>_test.gd`
Godot: `/usr/local/bin/godot4` (4.7.2.stable.official.ed1daf0bf)

- ambient: 40 passed, 0 failed
- boss: 42 passed, 0 failed
- fence: 0 failure(s)
- gun: 57 passed, 0 failed
- realmap: 32 passed, 0 failed
- roam: 45 passed, 0 failed
- shack_car: 0 failure(s)
- swap: 36 passed, 0 failed
- tire: 0 failure(s)
- token: 4 passed, 0 failed
- tower: 40 passed, 0 failed
- zombie: 30 passed, 0 failed
- floor2: 59 passed, 0 failed
- floor3: 89 passed, 0 failed
- floor4: 62 passed, 0 failed
- track: 38 passed, 0 failed

## Files changed (work commit)
See `git show --stat 41b48622ce55c8c6a6a923eb9dbb7b3f471dfffa` (code/tests/models/version bump + imported track assets).

### git show --stat (work commit)
```
5d6c54a v1.16.0: Race Track — lot props, drivable course entry (driving locked)
 export_presets.cfg                                 |   4 +-
 game.gd                                            | 128 ++++
 levels.gd                                          |  13 +
 models/swap/_report.json                           | 720 +++++++++++++++++++++
 models/swap/track_apex_marker_cone.glb             | Bin 0 -> 1616 bytes
 models/swap/track_apex_marker_cone.glb.import      |  45 ++
 models/swap/track_banked_curve.glb                 | Bin 0 -> 236372 bytes
 models/swap/track_banked_curve.glb.import          |  45 ++
 models/swap/track_banked_curve_concrete.jpg        | Bin 0 -> 9292 bytes
 models/swap/track_banked_curve_concrete.jpg.import |  43 ++
 models/swap/track_banked_curve_concrete_normal.jpg | Bin 0 -> 19683 bytes
 .../track_banked_curve_concrete_normal.jpg.import  |  43 ++
 models/swap/track_banked_curve_grass.jpg           | Bin 0 -> 10483 bytes
 models/swap/track_banked_curve_grass.jpg.import    |  43 ++
 models/swap/track_banked_curve_grass_normal.jpg    | Bin 0 -> 19624 bytes
 .../track_banked_curve_grass_normal.jpg.import     |  43 ++
 models/swap/track_banked_curve_kerb.jpg            | Bin 0 -> 426 bytes
 models/swap/track_banked_curve_kerb.jpg.import     |  43 ++
 models/swap/track_banked_curve_road.jpg            | Bin 0 -> 9075 bytes
 models/swap/track_banked_curve_road.jpg.import     |  43 ++
 models/swap/track_bollard_cone.glb                 | Bin 0 -> 1604 bytes
 models/swap/track_bollard_cone.glb.import          |  45 ++
 models/swap/track_bridge.glb                       | Bin 0 -> 86100 bytes
 models/swap/track_bridge.glb.import                |  45 ++
 models/swap/track_bridge_concrete.jpg              | Bin 0 -> 9292 bytes
 models/swap/track_bridge_concrete.jpg.import       |  43 ++
 models/swap/track_bridge_concrete_normal.jpg       | Bin 0 -> 19683 bytes
 .../swap/track_bridge_concrete_normal.jpg.import   |  43 ++
 models/swap/track_bridge_road.jpg                  | Bin 0 -> 9075 bytes
 models/swap/track_bridge_road.jpg.import           |  43 ++
 models/swap/track_checkpoint_arch.glb              | Bin 0 -> 90264 bytes
 models/swap/track_checkpoint_arch.glb.import       |  45 ++
 models/swap/track_checkpoint_arch_bcheck.jpg       | Bin 0 -> 21052 bytes
 .../swap/track_checkpoint_arch_bcheck.jpg.import   |  43 ++
 models/swap/track_chicane.glb                      | Bin 0 -> 189036 bytes
 models/swap/track_chicane.glb.import               |  45 ++
 models/swap/track_chicane_grass.jpg                | Bin 0 -> 10483 bytes
 models/swap/track_chicane_grass.jpg.import         |  43 ++
 models/swap/track_chicane_grass_normal.jpg         | Bin 0 -> 19624 bytes
```
