# v1.21.0 / versionCode 24 — Drivable car report

## Status
**DONE (code + tests + APK exported/verified on this machine).**

## Commit
- Build commit: `fb16739` (`v1.21.0: drivable Sanremo on track course`)
- Branch: `main` (pushed to `origin/main` with this report)

## What was built
- **Drivable Sanremo '70 on the race track course only** (`Levels.TRACK_INDEX = 10`, "La Jara Race Track", half 60, layout `track`). No town driving, no carjacking, no tutorial, no police-car driving.
- **Car:** Sanremo '70 - Low poly model (Daniel Zhabotinsky / Sketchfab `danielzhabotinsky`, CC Attribution CC-BY 4.0, https://sketchfab.com/3d-models/sanremo-70-low-poly-model-8b8e6ca707b542f58d6e7a61e88339ba). Reused normalized model from v1.20.0 swap pass: `models/swap/sanremo_70.glb` (source `models/swap_src/browser-download-20261208T221445.601495596Z-3-sanremo_70_-_low_poly_model.glb`, 13.6k tris, 4.19x1.26x1.71m, scale 1.0). No new model normalization needed.
- **Spawn:** Sanremo spawns on the track course at `(3.0, 0.05, 24.0)` near start/finish, facing down-track (-Z, yaw 0). Visual model rotated +90° Y to align model's X-length with car forward (-Z).
- **Enter/exit:** walk near car on track and press **E** (`interact`) to enter ("DRIVE SANREMO [E] (WASD drive, E exit)"); press **E** to exit. Exit places player beside car on foot. Leaving track (`LEAVE TRACK [E]`) also exits car safely before scene change.
- **Controls (exact):** `move_forward` / `W` = accelerate, `move_back` / `S` = brake/reverse, `move_left` / `A` = steer left, `move_right` / `D` = steer right, `interact` / `E` = enter/exit car. No new input actions added; uses existing movement keys. **F (fireball) and G (glide) are not reused.**
- **Handling (arcade/SR2 feel, not sim):** direct arcade speed model (`CAR_MAX_SPEED=18.0`, `CAR_ACCEL=10.0`, `CAR_BRAKE=14.0`, `CAR_FRICTION=4.0`, `CAR_TURN_RATE=1.8`, reverse capped to 45% max). Speed integrates via `CharacterBody3D.move_and_collide()` for solid collisions; collision stops speed on impact (arcade stop). No physics engine/suspension/tire sim.
- **Collisions:** boundary walls are existing StaticBody3D colliders (track course). Added invisible static collision boxes for track props (checkpoint arch, gantry, tyre stacks, bollard cones) so the car collides with walls and props. Car is a `CharacterBody3D` with box collision (1.9x1.2x4.3).
- **Track prompts updated (no "DRIVING LOCKED"):** town track-entry prompt now says `RACE TRACK — ENTER  [E]  (DRIVE THE SANREMO)`; track banner says `RACE TRACK — DRIVE THE SANREMO`; track sign says `RACE TRACK / DRIVE THE SANREMO`; exit prompt says `LEAVE TRACK  [E]`. No "DRIVING LOCKED" remains.
- **Camera:** third-person follow camera behind car while driving; player camera/process restored on exit.
- **Scope limits preserved:** driving only in track state (`state == "track"`); no track car spawned in town; no enter_car prompt outside track; no carjacking, no tutorial, no town driving, no police-car driving, no tower/dialogue/balance/swap-pass changes.

## Tests (all 0 failed)
Ran on `/usr/local/bin/godot4` (4.7.2.stable.official.ed1daf0bf), headless, from `/home/userland/mem20zcorps` (`--path .`).

Commands:
- Per suite: `timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/<name>_test.gd`
- Full run order (zombie last per request): `ambient,boss,fence,floor2,floor3,floor4,floor5,gun,realmap,roam,roof,shack_car,swap,tire,token,tower,track,car,zombie`

| Suite | Result |
|---|---:|
| ambient_test.gd | 40 passed, 0 failed |
| boss_test.gd | 42 passed, 0 failed |
| fence_test.gd | 0 failure(s) |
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
| track_test.gd | 39 passed, 0 failed |
| car_test.gd | 33 passed, 0 failed |
| zombie_test.gd | 30 passed, 0 failed |

New/extended coverage:
- `tests/car_test.gd` (new): car spawns on track, CharacterBody3D, Sanremo visual present, not driving initially, enter prompt near car/no DRIVING LOCKED, enter/exit toggles driving + player visibility/physics, driving moves car, car stays on ground, boundary wall blocks car, track prop (tyre stack) blocks car, exit prompt no DRIVING LOCKED, driving off outside track (town has no track car / no driving / no enter_car action).
- `tests/track_test.gd` (updated): track entry/exit/banner no longer say DRIVING LOCKED; still verifies track boots, course pieces, exit prompt.

## APK export / verification
- Export command: `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 ANDROID_SDK_ROOT=/opt/android-sdk GODOT_BIN=/usr/local/bin/godot4 ZCORPSE_OUT_APK=/home/userland/zcorpse-debug.apk ZCORPSE_TMP_APK_DIR=/home/userland/.tmp-apk python3 tools/run_zcorpse_export.py`
- Godot: `/usr/local/bin/godot4` (4.7.2.stable.official.ed1daf0bf)
- Export templates: already assembled in `/root/.local/share/godot/export_templates/4.7.2.stable/` (from repo `export-templates/`, previously sha256-verified).
- Result: signed debug APK exported successfully.
- APK: `/home/userland/zcorpse-debug.apk` (509,444,410 bytes)
- `aapt2 dump badging` (`/usr/bin/aapt2`): `package: name='com.zcorpse.app' versionCode='24' versionName='1.21.0' platformBuildVersionName='16' platformBuildVersionCode='36' compileSdkVersion='36' sdkVersion:'24' targetSdkVersion:'36'`
- Note: non-blocking `aapt2` warning about missing `mipmap/themed_icon` for `anydpi-v26` (pre-existing); export/sign completed.

## Files changed
- `game.gd` (track car build/enter/exit/drive, track prompts/banner/sign updates, prompt action handling)
- `tests/car_test.gd` (new)
- `tests/car_test.gd.uid` (new, Godot uid)
- `tests/track_test.gd` (updated for no-DRIVING-LOCKED / car-enabled track)
- `export_presets.cfg` (version bump 1.21.0 / 24)

## Not done / known gaps (explicit)
- **No carjacking** (steal ambient cars by running in front) — out of scope per brief (next build after driving exists).
- **No track driving tutorial** — out of scope.
- **No free-roam town driving** — driving is track-course only in this build.
- **No police-car driving** — cops stay ambient.
- No tower/powers/dialogue/balance/swap-pass changes.
- Car collision uses simple arcade stop-on-impact (not slide/bounce physics). Boundary walls and added prop colliders block the car; visual track GLB meshes themselves are not mesh-colliders.
- The pre-existing non-blocking `aapt2` themed_icon warning remains.
