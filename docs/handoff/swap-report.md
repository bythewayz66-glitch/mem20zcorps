# v1.20.0 / versionCode 23 — Model-swap pass report

## Status
**DONE (code + tests). APK not exported (not requested for this build; brief DoD lists APK export/aapt2 verification for the 1.21 car brief).**

## What changed (v1.20.0 model-swap pass)
- Normalized and placed **Sanremo '70 - Low poly model** as a static parked showpiece at the La Jara Track Lot (town map). No vehicle/driving code added.
- Audited every GLB in `models/swap_src/` against `models/swap/_report.json` and existing placements. No other unplaced, in-scope, fitting, licence-verifiable models were found; all others were already normalized/placed or excluded by brief.
- Extended `tests/swap_test.gd` and `tests/track_test.gd` with Sanremo placement/existence checks.
- Bumped `export_presets.cfg` to `version/name="1.20.0"`, `version/code=23`.

## Sanremo '70 (placed)
- **Source (swap_src):** `models/swap_src/browser-download-20261208T221445.601495596Z-3-sanremo_70_-_low_poly_model.glb`
- **Normalised output:** `models/swap/sanremo_70.glb` (+ Godot-imported textures/import sidecars `sanremo_70_*.jpg/png` and `.import` files)
- **Placement:** `town_swap.gd` `STANDALONE` entry: `model="sanremo_70"`, `kind="parked"` (static prop; invisible collision box via existing STANDALONE ground/parked/rail handling in `game.gd`), `pos=Vector3(108.0, 0, 62.0)`, `rot=0.0`, footprint `w=4.19 d=1.71 h=1.26`.
- **Location confirmation:** placed in the Track Lot area (Track Lot center is `TownReal.TRACK_POS = (110,0,60)`, lot 24x18, z 51-69 / x 98-122). Sanremo footprint (x 105.9-110.1, z 61.1-62.9) does not overlap existing track-lot props (checkpoint arch 110,0,52; grandstand 95,0,65; barrier stack 125,0,60; flag posts 100,0,54 / 120,0,68) and does not block the track entry prompt at (110,0,50).
- **Static / no driving code:** confirmed. No vehicle scene, no driving controller, no input map changes. The model is a normal GLB prop placed through `TownSwap.STANDALONE` (`kind="parked"`).
- **Measured source (real-world units):** size `[4.1829, 1.2493, 1.715]` m (L/W/H by axes as measured), min `[-2.0914, -0.0, -0.8575]`, 26 meshes, 81 nodes, 13,629 tris, scale 1.0. Grounded at min Y ~0. Normalizer kept scale 1.0 (real size already sensible).
- **Normaliser:** `python3 tools/normalize_models.py sanremo_70` (manifest entry added in `tools/normalize_models.py`: `{"out":"sanremo_70","src":"*3-sanremo_70*","scale":1.0}`).
- **Report:** `models/swap/_report.json` updated (merged) to include `sanremo_70` (143 entries total). Note: normalizer rewrites `_report.json` to only processed entries; I restored/merged with the existing full report so no prior entries were lost.

## Full swap_src audit (every GLB)
Source root audited: `models/swap_src/` (44 GLB files).

| swap_src file | report key | status | reason |
|---|---|---|---|
| `browser-download-20261208T192057.875300835Z-53-low_poly_robot_-_rigged__animated_free.glb` | `openclaw_robot` | ALREADY PLACED | Roof boss model (v1.18.0); excluded from new swap placement as already-used/active build asset. |
| `browser-download-20261208T192122.139691998Z-54-cartoon_security_camera_animated.glb` | `security_camera` | ALREADY PLACED | Floor 5 security camera prop (placed in `game.gd`). |
| `browser-download-20261208T192447.232198566Z-60-locker.glb` | `security_locker` | ALREADY PLACED | Floor 5 security locker prop. |
| `browser-download-20261208T192541.681908846Z-61-low_poly_skeleton_in_cage.glb` | `monster_cage_skeleton` | EXCLUDED (brief) | Monster / Floor 5 lair decor; brief excludes monster/Floor 5 lair decor. |
| `browser-download-20261208T192606.992119560Z-62-low-poly_stylized_bones_set__bone_prop_pack.glb` | `monster_bones_set` | EXCLUDED (brief) | Monster / Floor 5 lair decor. |
| `browser-download-20261208T192641.378050649Z-63-containment-cell.glb` | `monster_containment_cell` | EXCLUDED (brief) | Monster / Floor 5 lair decor. |
| `browser-download-20261208T192717.760929854Z-64-stasis-tube.glb` | `monster_stasis_tube` | EXCLUDED (brief) | Monster / Floor 5 lair decor. |
| `browser-download-20261208T192803.032714395Z-65-specimen-tank.glb` | `monster_specimen_tank` | EXCLUDED (brief) | Monster / Floor 5 lair decor. |
| `browser-download-20261208T192847.614980832Z-66-specimen-rack.glb` | `monster_specimen_rack` | EXCLUDED (brief) | Monster / Floor 5 lair decor. |
| `browser-download-20261208T192910.139056609Z-67-bone-warrior-3a0f95.glb` | `monster_bone_warrior` | EXCLUDED (brief) | Monster / Floor 5 lair decor. |
| `browser-download-20261208T193117.681223072Z-70-security-light.glb` | `security_light` | ALREADY PLACED | Floor 5 security light prop. |
| `browser-download-20261208T193201.694977265Z-71-race-track-straight.glb` | `track_straight` | EXCLUDED (brief) | Race-track kit (71–95) excluded by brief. |
| `browser-download-20261208T193240.525388703Z-72-race-track-curve.glb` | `track_curve` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T193318.422136564Z-73-race-track-banked-curve.glb` | `track_banked_curve` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T193433.175605654Z-74-race-track-chicane.glb` | `track_chicane` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T193538.825362964Z-75-race-track-start-finish.glb` | `track_start_finish` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T193647.759033620Z-76-race-track-loop.glb` | `track_loop` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T193818.719656767Z-77-race-track-jump-ramp.glb` | `track_jump_ramp` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T193904.258438408Z-78-race-track-slope.glb` | `track_slope` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T193944.385304722Z-79-race-track-bridge.glb` | `track_bridge` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T194231.717650931Z-80-race-track-bridge.glb` | *(none in report)* | EXCLUDED (brief) | Race-track kit variant (80, bridge duplicate/alt); 71–95 excluded. Not normalized/placed. |
| `browser-download-20261208T194352.885792427Z-81-race-track-crossroads.glb` | `track_crossroads` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T194453.500896014Z-82-race-track-tunnel.glb` | `track_tunnel` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T194548.597152673Z-83-race-checkpoint-arch.glb` | `track_checkpoint_arch` | EXCLUDED (brief) | Race-track kit (71–95); already used as static Track Lot prop (existing placement kept, not a new placement). |
| `browser-download-20261208T194647.753095138Z-84-race-grandstand.glb` | `track_grandstand` | EXCLUDED (brief) | Race-track kit (71–95); already used as static Track Lot prop. |
| `browser-download-20261208T194734.872256981Z-85-race-pit-garage.glb` | `track_pit_garage` | EXCLUDED (brief) | Race-track kit (71–95); already used as static Track Lot prop. |
| `browser-download-20261208T194836.299449410Z-86-pit-garage-block.glb` | `track_pit_garage_block` | EXCLUDED (brief) | Race-track kit (71–95); contains cars - explicitly excluded. |
| `browser-download-20261208T195051.988540390Z-87-start-finish-gantry.glb` | `track_start_finish_gantry` | EXCLUDED (brief) | Race-track kit (71–95); contains cars - explicitly excluded. |
| `browser-download-20261208T195202.755008499Z-88-covered-race-grandstand.glb` | `track_covered_grandstand` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T195254.984025287Z-89-race-control-tower.glb` | `track_control_tower` | EXCLUDED (brief) | Race-track kit (71–95). |
| `browser-download-20261208T212328.000258035Z-0-skeleton_zombie.glb` | `monster_skeleton` | EXCLUDED (brief) | Monster / Floor 5 lair decor (skeleton). |
| `browser-download-20261208T221445.601495596Z-3-sanremo_70_-_low_poly_model.glb` | `sanremo_70` | **PLACED (this build)** | Static parked showpiece at Track Lot (108,0,62), no driving code. |
| `dequant-56-monitor-bank.glb` | `security_monitor_bank` | EXCLUDED / ALREADY PLACED (Floor 5) | Brief excludes security_monitor_bank (placed Floor 5 set). |
| `dequant-57-cctv-camera.glb` | `security_cctv_camera` | EXCLUDED / ALREADY PLACED (Floor 5) | Brief excludes security_cctv_camera (placed Floor 5 set). |
| `dequant-58-body-scanner.glb` | `security_body_scanner` | EXCLUDED / ALREADY PLACED (Floor 5) | Brief excludes security_body_scanner (placed Floor 5 set). |
| `dequant-59-turnstile.glb` | `security_turnstile` | EXCLUDED / ALREADY PLACED (Floor 5) | Brief excludes security_turnstile (placed Floor 5 set). |
| `dequant-90-tyre-stack.glb` | `track_tyre_stack` | EXCLUDED (brief) | Race-track kit dequant 90–95; already used as static Track Lot prop. |
| `dequant-91-flag-post.glb` | `track_flag_post` | EXCLUDED (brief) | Race-track kit dequant 90–95; already used as static Track Lot prop. |
| `dequant-92-gokart-gantry.glb` | `track_gokart_gantry` | EXCLUDED (brief) | Race-track kit dequant 90–95. |
| `dequant-93-kerb-section.glb` | `track_kerb_section` | EXCLUDED (brief) | Race-track kit dequant 90–95. |
| `dequant-94-bollard-cone.glb` | `track_bollard_cone` | EXCLUDED (brief) | Race-track kit dequant 90–95. |
| `dequant-95-apex-cone.glb` | `track_apex_marker_cone` | EXCLUDED (brief) | Race-track kit dequant 90–95. |
| `floor4-decor/collings-victorian-framed-painting.glb` | `floor4_victorian_painting` | ALREADY PLACED | Floor 4 decor (v1.19.0). |
| `floor4-decor/renend-leather-office-chair.glb` | `floor4_leather_chair` | ALREADY PLACED | Floor 4 decor (v1.19.0). |

**No other new models placed.** The only in-scope, unplaced, fitting, licence-clear model in `swap_src` was the Sanremo '70.

## Credits for newly placed models (this build)
- **Sanremo '70 - Low poly model** — author: Daniel Zhabotinsky (Sketchfab: `danielzhabotinsky`) — licence: CC Attribution (CC-BY 4.0) — source URL: https://sketchfab.com/3d-models/sanremo-70-low-poly-model-8b8e6ca707b542f58d6e7a61e88339ba — source file: `models/swap_src/browser-download-20261208T221445.601495596Z-3-sanremo_70_-_low_poly_model.glb` — used as static parked showpiece prop (no driving).

## Tests (all 0 failed)
Ran on `/usr/local/bin/godot4` (4.7.2.stable.official.ed1daf0bf), headless, from `/home/userland/mem20zcorps`:

| Suite | Result |
|---|---:|
| ambient_test.gd | 40 passed, 0 failed |
| boss_test.gd | 42 passed, 0 failed |
| fence_test.gd | 0 failure(s) (PASS lines observed) |
| floor2_test.gd | 59 passed, 0 failed |
| floor3_test.gd | 89 passed, 0 failed |
| floor4_test.gd | 66 passed, 0 failed |
| floor5_test.gd | 64 passed, 0 failed |
| gun_test.gd | 57 passed, 0 failed |
| realmap_test.gd | 32 passed, 0 failed |
| roam_test.gd | 45 passed, 0 failed |
| roof_test.gd | 43 passed, 0 failed |
| shack_car_test.gd | 0 failure(s) |
| swap_test.gd | 40 passed, 0 failed |
| tire_test.gd | 0 failure(s) |
| token_test.gd | 4 passed, 0 failed |
| tower_test.gd | 40 passed, 0 failed |
| track_test.gd | 42 passed, 0 failed |
| zombie_test.gd | 30 passed, 0 failed |

Also ran: `timeout 180 /usr/local/bin/godot4 --headless --path . --import` after adding GLB (completed).

## Files changed (build commit)
Build commit: `8480693` (`v1.20.0: model-swap pass (Sanremo '70 showpiece + audit)`)
- `export_presets.cfg` (version bump to 1.20.0 / code 23)
- `models/swap/_report.json` (merged to include `sanremo_70`; preserved existing entries)
- `models/swap/sanremo_70.glb` + Godot import sidecars/textures (`sanremo_70*.jpg/png`, `*.import`)
- `tests/swap_test.gd` (Sanremo presence/kind/location/report checks)
- `tests/track_test.gd` (Sanremo present/at lot/parked/GLB exists checks)
- `tools/normalize_models.py` (sanremo_70 manifest entry)
- `town_swap.gd` (sanremo_70 parked standalone placement)

## Commands run (exact)
- `python3 tools/normalize_models.py sanremo_70` (normalized sanremo_70; output size [4.19,1.26,1.71], tris 13629)
- `timeout 180 /usr/local/bin/godot4 --headless --path . --import` (completed; imported sanremo resources)
- Tests (all 0 failed): looped `timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/<name>_test.gd` for: ambient,boss,fence,floor2,floor3,floor4,floor5,gun,realmap,roam,roof,shack_car,swap,tire,token,tower,track,zombie
- APK export/verification: **not run** (not part of this build's requested export step; v1.21 brief includes export/aapt2 DoD)

## Not done / gaps / notes
- No APK exported for v1.20.0 in this pass (device/export was not performed; v1.21 brief carries explicit export/aapt2 verification DoD).
- No other swap_src models placed: only Sanremo '70 qualified as new + in-scope + fitting + licence-clear. Track kit 71–95 (including dequant 90–95 and unreported 80-bridge variant) excluded per brief; monster/Floor 5 lair decor excluded; Floor 5 security set already placed; floor4 decor already placed; openclaw already placed.
- `browser-download-20261208T194231.717650931Z-80-race-track-bridge.glb` has no `_report.json` entry (not normalized); left untouched as excluded race-kit item.
- No gameplay/balance/town-driving/police/car/tower/dialogue changes. No car/vehicle/driving code added.
