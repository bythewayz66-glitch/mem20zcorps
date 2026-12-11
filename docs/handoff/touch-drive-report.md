# v1.22.0 / versionCode 25 — Touch driving report

## Status
**DONE (code + tests + APK exported/verified on this machine).**

## Commit
- Build commit: `0a9369c` (`v1.22.0: touch joystick driving on Android`)
- Branch: `main`

## What changed
- Made the Sanremo drivable on Android touch (no keyboard). v1.21.0 enter/exit already worked via USE button (`_interact_pressed`) — that path was not changed.
- **Touch driving (joystick reuse, no new UI):** when `touch_mode` is true (`DisplayServer.is_touchscreen_available()`), `_drive_car()` reads the existing on-screen joystick (`player.touch_move`, copied from `_joy_vec` each frame) instead of keyboard actions:
  - `accel_input = -player.touch_move.y` (stick up = gas)
  - stick down = brake then reverse (same thresholds/caps as keyboard path: `CAR_BRAKE`, reverse capped at 45% of `CAR_MAX_SPEED`)
  - `steer_input = -player.touch_move.x` (stick left = steer left, matching keyboard `move_left` => `+1.0`)
  - Dead zone: joystick ignored when `joy.length() < 0.05` (so resting stick never creeps).
  - Same speed model/constants (`CAR_MAX_SPEED=18.0`, `CAR_ACCEL=10.0`, `CAR_BRAKE=14.0`, `CAR_FRICTION=4.0`, `CAR_TURN_RATE=1.8`), same collision behaviour (arcade stop on impact via `move_and_collide`), same track-bounds clamping, same camera.
- **Desktop unchanged:** when `touch_mode` is false, keyboard WASD + E path is unchanged.
- **Touch prompt wording (driving prompts only):** touch shows `EXIT CAR  [USE]` while driving and `DRIVE SANREMO  [USE]  (stick to drive, USE to exit)` at the car. Desktop keeps `[E]` / WASD wording. Track entry/banner/sign wording from v1.21.0 left as-is.
- **Enter banner:** touch shows `DRIVING — STICK TO DRIVE  USE TO EXIT`; desktop keeps `DRIVING — WASD DRIVE  E EXIT`.

## Touch input mapping
- Joystick source: existing `_joy_vec` (left-screen drag, clamped 60px, normalized -1..1) -> `player.touch_move` (set every frame in `game.gd`).
- Up (`touch_move.y` negative) => accelerate (`accel_input = -touch_move.y`)
- Down (`touch_move.y` positive) => brake/reverse
- Left (`touch_move.x` negative) => steer left (`steer_input = -touch_move.x`)
- Right (`touch_move.x` positive) => steer right
- USE button (`_interact_btn`) => sets `_interact_pressed` => handled by existing `_process` interact path (`enter_car` / `exit_car` prompt actions)

## Tests (all 0 failed)
Ran on `/usr/local/bin/godot4` (4.7.2.stable.official.ed1daf0bf), headless, from `/home/userland/mem20zcorps`.

Command (per suite): `timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/<name>_test.gd`
Full run order (zombie last): `ambient,boss,fence,floor2,floor3,floor4,floor5,gun,realmap,roam,roof,shack_car,swap,tire,token,tower,track,car,zombie`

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
| car_test.gd | 56 passed, 0 failed |
| zombie_test.gd | 30 passed, 0 failed |

New car_test touch coverage: joystick up drives forward (moves + speed rises) with touch_mode on/no keyboard; joystick down brakes then reverses; joystick left/right steers; dead-zone joystick (<0.05 magnitude) does not move car; enter/exit via `_interact_pressed` USE path works in touch mode; touch driving prompts contain no `[E]`/`WASD`; desktop keyboard driving still works with touch_mode off (desktop path ignores touch_move).

## APK export / verification
- Export command: `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 ANDROID_SDK_ROOT=/opt/android-sdk GODOT_BIN=/usr/local/bin/godot4 ZCORPSE_OUT_APK=/home/userland/zcorpse-debug.apk ZCORPSE_TMP_APK_DIR=/home/userland/.tmp-apk python3 tools/run_zcorpse_export.py`
- Godot: `/usr/local/bin/godot4` (4.7.2.stable.official.ed1daf0bf)
- Export templates: already assembled in `/root/.local/share/godot/export_templates/4.7.2.stable/` (from repo `export-templates/`, previously sha256-verified).
- `aapt2` command: `aapt2 dump badging /home/userland/zcorpse-debug.apk | head -6`
- `aapt2` output (key lines): `package: name='com.zcorpse.app' versionCode='25' versionName='1.22.0' platformBuildVersionName='16' platformBuildVersionCode='36' compileSdkVersion='36' compileSdkVersionCodename='16'` (plus pre-existing non-blocking themed_icon warning)
- APK: `/home/userland/zcorpse-debug.apk` (509,448,506 bytes)

## Not done / known gaps
- No on-screen pedals or new buttons (joystick reuse only, per brief).
- No carjacking, no town driving, no tutorial, no police-car driving, no tower/powers/dialogue/balance/swap-pass changes.
- Track entry/banner/sign wording from v1.21.0 kept as-is (brief allowed).
- Pre-existing non-blocking `aapt2` themed_icon warning remains.
