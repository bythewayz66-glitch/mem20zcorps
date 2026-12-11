# AI BUILD BRIEF — ZCorpse v1.22.0: touch driving on Android

## Goal
Make the drivable Sanremo playable on Android, where there is **no keyboard at all** — no E, no WASD. v1.21.0 driving reads keyboard actions only, so on a phone you can get in the car but you cannot drive it. Fix that. Nothing else changes.

## Starting point
- Start from latest `main` (v1.21.0, versionCode 24). Work on `main` directly, one build, then push.
- Bump `export_presets.cfg` to versionName **1.22.0**, versionCode **25**.
  (`version/code`, `version/name`. Version bumps live in `export_presets.cfg` only —
  never in `project.godot`.)

## The problem (verified in the code, read it before you change it)
- `_drive_car()` in `game.gd` reads ONLY `Input.is_action_pressed("move_forward" /
  "move_back" / "move_left" / "move_right")` — keyboard actions (`input_setup.gd`).
  On Android none of those ever fire.
- Entering/exiting the car already works on touch — do NOT rebuild it: the USE
  button (`_interact_btn`, "USE") sets `_interact_pressed`, and `game.gd:4044`
  handles `Input.is_action_just_pressed("interact") or _interact_pressed`, which
  runs the `enter_car` / `exit_car` prompt actions. Verify it still works; do not
  change that path.
- The touch joystick already exists and already drives on-foot movement:
  `_joy_vec` (left half of screen, drag from touch origin, clamped to 60px,
  normalized to -1..1) is copied to `player.touch_move` every frame
  (`game.gd:4026`), and `player.gd` uses `touch_move` as its movement input.
  Screen coordinates: pushing the stick UP gives `_joy_vec.y` negative;
  pushing LEFT gives `_joy_vec.x` negative.

## What to build
- **Touch driving, joystick reuse (no new UI):** when `touch_mode` is true
  (`DisplayServer.is_touchscreen_available()`), `_drive_car()` reads the
  joystick instead of the keyboard actions:
  - accelerate: `accel_input = -player.touch_move.y` (stick up = gas)
  - brake/reverse: stick down = brake then reverse, same thresholds and caps
    as the keyboard path (`CAR_BRAKE`, reverse capped at 45% of `CAR_MAX_SPEED`)
  - steer: `steer_input = -player.touch_move.x` (stick left = steer left,
    matching the keyboard path where `move_left` gives `steer_input +1.0`)
  - Same speed model, same constants (`CAR_MAX_SPEED=18.0`, `CAR_ACCEL=10.0`,
    `CAR_BRAKE=14.0`, `CAR_FRICTION=4.0`, `CAR_TURN_RATE=1.8`), same collision
    behaviour (arcade stop on impact), same track-bounds clamping, same camera.
  - Dead zone: ignore joystick input below 0.05 magnitude (same as on-foot
    `touch_move` handling in `player.gd`), so a resting stick never creeps.
- **Desktop unchanged:** when `touch_mode` is false, the keyboard path stays
  exactly as it is (WASD + E). Do not touch it.
- **Touch prompt wording:** on touch, prompts must not mention keys. While
  driving show `EXIT CAR  [USE]`; at the car show
  `DRIVE SANREMO  [USE]  (stick to drive, USE to exit)`. On desktop the
  existing `[E]` / WASD wording stays. (The track entry/banner/sign wording
  from v1.21.0 stays as-is.)
- **Scope — do NOT:** add on-screen pedals or new buttons, add carjacking,
  town driving, a tutorial, police-car driving, or any tower/powers/dialogue/
  balance/swap-pass changes. Joystick reuse only.

## Tests (must all pass, 0 failed)
- Extend `tests/car_test.gd` with touch-mode coverage:
  - joystick up drives the car forward (speed rises, car moves) with
    `touch_mode` on and no keyboard input
  - joystick down brakes then reverses; joystick left/right steers
  - joystick at rest (below dead zone) does not move the car
  - enter/exit via `_interact_pressed` (USE button path) works in touch mode
  - driving prompts in touch mode contain no `[E]` / `WASD` text
  - desktop keyboard driving still works with `touch_mode` off
- Run the FULL suite (19 suites at v1.21.0, plus the new car checks) with
  `timeout 180 <godot> --headless --path . --script res://tests/<name>_test.gd`
  for every suite. All 0 failed. Record per-suite counts in the report.
- New GLBs: none. No import pass needed. If you add no models, do not run one.

## Export + verify (you build AND export the APK yourself)
- Reassemble the export templates from the repo's `export-templates/`
  (split 50MB pieces — follow `export-templates/README.md`, then
  `sha256sum -c SHA256SUMS.txt`) into your Godot export-templates dir, run the
  export with `tools/run_zcorpse_export.py` (read it first for its env vars:
  `GODOT_BIN`, `JAVA_HOME`, `ANDROID_SDK_ROOT`, `ZCORPSE_OUT_APK`), and verify
  the APK yourself with `aapt2 dump badging` (versionCode 24→25, versionName
  1.22.0, byte size). Record the exact commands and their output in the report.
- Do NOT fake an APK. If the export fails, write `docs/handoff/touch-drive-BLOCKED.md`
  instead of the report, with the exact failure, and stop.

## Done means
1. Touch joystick drives the car on the track; USE enters/exits; desktop
   keyboard driving unchanged; touch prompts show no key names.
2. All 19 suites pass, 0 failed.
3. Version bumped (`export_presets.cfg`); APK exported by you and `aapt2`-verified
   (versionCode, versionName, byte size); Playto re-verifies after you push.
4. Committed and pushed to `origin/main`.
5. Handoff report at `docs/handoff/touch-drive-report.md`: what changed, the
   touch input mapping, per-suite test counts, the exact export commands and
   `aapt2` output, and anything not done. If stuck, `docs/handoff/touch-drive-BLOCKED.md`.

## Rules
- Read the code before you change it. Never guess a function name or a file path.
- No stubs, no fakes, no placeholders. No removing features.
- If a listed file is missing in your clone, stop and write BLOCKED. Never
  re-download, substitute, or fake a model.
- When done, tell Jesse only: "Build pushed — tell Playto to verify."
  If blocked: "Build blocked — the report is in the repo, tell Playto to look."
