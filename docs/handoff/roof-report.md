# Build 5 — Roof Boss OpenClaw (v1.18.0 / vc21)

## Status
**DONE (code + tests + APK exported/verified on this machine).**

## Commit
- `cf510ffb8f9f6c6a9f9f5d0b5e6a2f2b9d8d1c3a` (`cf510ff`)

## What shipped
- Added **Opencode Inc — Roof** as `Levels.ROOF_INDEX = 12` (13 levels total), layout `roof` (half 18.0, rooftop arena with parapet gap/jump-off, stairhouse, cover blocks, lights).
- Added **OpenClaw** final tower boss (real GLB model): `500 HP`, `1.3 speed`, `40 damage`, `500 score`, `75 token` drop (`tower_consts.gd`).
- Roof entry: Floor 5 east door shows `ROOF — CLEAR FLOOR 5 FIRST` before clear and `ENTER ROOF [E]` after clear; transitions via fade to roof arena.
- Roof fight: OpenClaw spawns on roof entry with cutscene `OPENCLAW — THE TOWER'S FINAL BOSS`; boss bar/label shows OPENCLAW; killing OpenClaw triggers `OPENCLAW SLAIN — THE ROOF IS YOURS`, awards tokens/score, sets `roof_cleared`, and unlocks **Glide** permanently.
- **Glide** power added (`G`, hold while falling, no lift/no altitude gain, cooldown 0): defined in `powers.gd`, action in `input_setup.gd`, movement in `player.gd` (`glide_unlocked`/`gliding`), unlock wired through `unlock_power("glide")` and restored from save.
- Roof exit after clear: `STAIRS DOWN TO TOWER [E]` returns to Floor 5; `JUMP OFF TO STREET (HOLD G TO GLIDE) [E]` / physical fall-off at south parapet gap returns to town (fade transition). During fight stairs remain available as exit; falling before clear respawns on roof.
- `boss.gd` extended to support OpenClaw (`kind/openclaw` setup/model/stats/head height) without changing Gorethax defaults.
- Version bumped to **1.18.0 / versionCode 21** in `export_presets.cfg`.

## Model
- Source: `models/swap_src/browser-download-20261208T192057.875300835Z-53-low_poly_robot_-_rigged__animated_free.glb` (CC BY, rigged/animated low-poly robot; measured ~1.05x2.12x0.80m, grounded, 2488 tris, 1 mesh).
- Normalized output: `models/swap/openclaw_robot.glb` (scale 1.0, already grounded/centered; Godot-imported). Manifest entry added in `tools/normalize_models.py`; report entry added in `models/swap/_report.json`.

## Tests (headless, Godot 4.7.2.stable.official.ed1daf0bf `/usr/local/bin/godot4`)
Commands (pattern): `timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/<name>_test.gd`

Results:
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
- floor5: 64 passed, 0 failed (updated for Build 5 roof-door behavior)
- roof: 43 passed, 0 failed (new)

## Files changed / added
- `boss.gd` (OpenClaw support)
- `game.gd` (roof level/state/build/spawn/tick/enter-exit/jump-off, OpenClaw defeat/glide unlock, power/level handling)
- `levels.gd` (`ROOF_INDEX=12`, roof level entry)
- `tower_consts.gd` (OpenClaw tuning constants)
- `player.gd` (glide state + hold-to-glide falling movement)
- `powers.gd` (glide power def)
- `input_setup.gd` (G action for glide)
- `tools/normalize_models.py` (openclaw manifest entry)
- `models/swap/openclaw_robot.glb` (+ import/texture artifacts)
- `models/swap/_report.json` (openclaw entry)
- `tests/roof_test.gd` (new)
- `tests/floor2_test.gd`, `tests/floor3_test.gd`, `tests/floor4_test.gd`, `tests/floor5_test.gd`, `tests/roam_test.gd`, `tests/tower_test.gd`, `tests/track_test.gd` (level-count 13 / roof-door expectation update)
- `export_presets.cfg` (1.18.0 / versionCode 21)
- `docs/handoff/roof-report.md` (this report)

## APK export / verification (completed)
- Export templates assembled from repo `export-templates/` (`SHA256SUMS.txt` verified: android_source.zip/debug/release APK all OK) into `/root/.local/share/godot/export_templates/4.7.2.stable/`.
- Export command:
  `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 ANDROID_SDK_ROOT=/opt/android-sdk GODOT_BIN=/usr/local/bin/godot4 ZCORPSE_OUT_APK=/home/userland/zcorpse-debug.apk ZCORPSE_TMP_APK_DIR=/home/userland/.tmp-apk python3 tools/run_zcorpse_export.py`
- Result: signed debug APK exported successfully (`/home/userland/zcorpse-debug.apk`, 496,896,943 bytes).
- `aapt2 dump badging` (`/usr/bin/aapt2`): `package: name='com.zcorpse.app' versionCode='21' versionName='1.18.0' platformBuildVersionName='16' platformBuildVersionCode='36' compileSdkVersion='36' sdkVersion:'24' targetSdkVersion:'36'`
- Note: non-blocking `aapt2` warning about missing `mipmap/themed_icon` for `anydpi-v26` (pre-existing); export/sign completed.
