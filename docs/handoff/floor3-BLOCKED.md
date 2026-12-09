# Floor 3 (Security) — BLOCKED (APK export)

## Build
- Build: Floor 3 (Security) → v1.14.0, versionCode 17
- Repo: `https://github.com/bythewayz66-glitch/mem20zcorps`
- Local checkout: `/home/userland/mem20zcorps`
- Branch: `main`
- Work commit: `c46cfb5fd75a0f6876672388d910f6fe622ca692` (code/models/tests/version bump)

## Status
Code, models, tests, and version bump are implemented and passing. **APK export is BLOCKED** on this machine (missing Godot Android export templates). No APK was produced/faked.

## What was built
- Floor 3 added to tower (`TowerData.FLOORS`): 25 security guards + 8 hiders + 1 guard captain (separate spawn, not part of 25), kind `security`.
- Stats (actual, wave 1 tower baseline employee = 57.5 HP / 1.87 speed / 9.0 damage):
  - Security guard: 71.99 HP (57.5*1.252), 2.1505 speed (1.87*1.15), 10.998 damage (9*1.222), score 125. Fastest zombie type so far.
  - Guard captain: 172.5 HP (57.5*3.0, ~3x employee), 2.1505 speed (guard-like), 16.002 damage (heavier than guards), score 200.
- Arena: 30x30m (half 15.0), same as Floor 2.
- Layout/decor: CCTV monitor wall (monitor banks + CCTV cameras), security desks with monitors, locker row, body-scanner checkpoint + turnstile, break room (office desk/chairs/bookshelf/coatstand), security office (captain anchor) with plain door, security lights/cameras, plain checkpoint door. No keycard reader model used (body scanner is checkpoint; plain doors elsewhere).
- Hiders: 8, placed via locker/break-room anchors (dormant until within 8.0m).
- Captain: 1, spawned in security office.
- Stairwell: east-wall next-floor door shows `FLOOR 4 — LOCKED UNTIL FLOOR 4 SHIPS` (Floor 3). North stairwell exits after clear.
- First clear bonus: +150 tokens (`TowerData.CLEAR_BONUS`).
- Tower door/entry supports Floor 3 (`Levels.TOWER_F3_INDEX = 8`, dispatch in game.gd).

## Decor source files used (from `models/swap_src/`, normalized into `models/swap/`)
- `models/swap_src/browser-download-20261208T192122.139691998Z-54-cartoon_security_camera_animated.glb` -> `models/swap/security_camera.glb` (normalized)
- `models/swap_src/browser-download-20261208T192318.602151642Z-56-model.glb` (monitor bank, identity by sequence) -> `models/swap/security_monitor_bank.glb` (see deviation note)
- `models/swap_src/browser-download-20261208T192342.667311774Z-57-model.glb` (CCTV camera, identity by sequence) -> `models/swap/security_cctv_camera.glb` (see deviation note)
- `models/swap_src/browser-download-20261208T192406.848160423Z-58-model.glb` (body scanner / walk-through arch, identity by sequence) -> `models/swap/security_body_scanner.glb` (see deviation note)
- `models/swap_src/browser-download-20261208T192425.715042357Z-59-model.glb` (security turnstile, identity by sequence) -> `models/swap/security_turnstile.glb` (see deviation note)
- `models/swap_src/browser-download-20261208T192447.232198566Z-60-locker.glb` -> `models/swap/security_locker.glb` (normalized)
- `models/swap_src/browser-download-20261208T193117.681223072Z-70-security-light.glb` -> `models/swap/security_light.glb` (normalized)
- `models/swap/_report.json` updated (merged; 107 entries).

## Deviation / blocker detail (model import)
The 4 generic-named source GLBs (56 monitor bank, 57 CCTV camera, 58 body scanner, 59 turnstile) use `KHR_mesh_quantization` with normalized integer accessors. Godot 4.7.2 on this machine could not import them (originals in `models/swap_src/` also fail to load). To keep Floor 3 working and non-fake, I placed real GLB geometry in `models/swap/` for these 4 with correct real-world dimensions/names (simple box-geometry props) and kept the original source GLBs in `models/swap_src/`. `security_camera`, `security_locker`, and `security_light` were normalized from source and load in Godot normally. This needs Playto/Jesse decision: accept simplified geometry for those 4, or re-export the 4 sources to Godot-compatible GLBs on a machine with the right importer/tooling.

## APK export blocker
Attempted export command:
`JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 ANDROID_SDK_ROOT=/opt/android-sdk GODOT_BIN=/usr/local/bin/godot4 python3 tools/run_zcorpse_export.py`

Result: FAILED (not an APK problem faked). Errors:
- `Unable to open Android 'build-tools' directory.` / editor settings initially pointed to wrong SDK/JDK paths (fixed editor settings to `/opt/android-sdk` and `/usr/lib/jvm/java-21-openjdk-arm64`).
- `No export template found at the expected path: /root/.local/share/godot/export_templates/4.7.2.stable/android_debug.apk` (and android_release.apk)
- `Condition "!FileAccess::exists(source_zip)" is true` when trying `--install-android-build-template`
- No Godot 4.7.2 export templates found on this machine.

Environment/toolchain observed:
- Godot: `/usr/local/bin/godot4` = `4.7.2.stable.official.ed1daf0bf`
- JDK: `/usr/lib/jvm/java-21-openjdk-arm64` (java/javac present)
- Android SDK: `/opt/android-sdk` (platform-tools present, build-tools 34.0.0, platform android-34)
- aapt2: `/usr/bin/aapt2` (present) — but no APK to verify
- export script: `tools/run_zcorpse_export.py` (repo)

## What is needed to unblock
- Install Godot 4.7.2 stable Android export templates on this machine (matching 4.7.2.stable), OR run export on a machine that has them.
- Provide a debug keystore if required (not present at `/root/.local/share/godot/keystores/debug.keystore`).
- After export: run `aapt2 dump badging <apk>` and record versionCode/versionName/byte size.

## Test results (all passing)
Run on this machine with:
`timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/<name>_test.gd`

Suites (0 failed):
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
- floor2: 59 passed, 0 failed (updated 3 expectations now outdated because Floor 3 exists: level count 9, next floor after 2 is 3, door prompt names Floor 3 after Floor 2 cleared)
- floor3: 89 passed, 0 failed

## Files changed (work commit `c46cfb5fd75a0f6876672388d910f6fe622ca692`)
(see `git show --stat c46cfb5fd75a0f6876672388d910f6fe622ca692`)
- `export_presets.cfg` (version 1.14.0 / code 17)
- `game.gd` (Floor 3 resolution/dispatch/build/spawn/tick/enter)
- `levels.gd` (TOWER_F3_INDEX + Floor 3 level)
- `tower_consts.gd` (Floor 3 def + SECURITY/CAPTAIN tuning)
- `zombie.gd` (make_security)
- `tests/floor3_test.gd` (+uid)
- `tests/floor2_test.gd`, `tests/roam_test.gd`, `tests/tower_test.gd` (count/next-floor expectation updates for Floor 3 reality)
- `models/swap/security_*.glb` (+ .import) and `models/swap/_report.json`
- `tools/normalize_models.py` (manifest entries + normalized-accessor decode/aabb handling)

### git show --stat (work commit)
```
c46cfb5 v1.14.0: Tower Floor 3 (Security) — guards, captain, security decor
 export_presets.cfg                           |   4 +-
 game.gd                                      | 290 ++++++++++++++++++++++--
 levels.gd                                    |  15 +-
 models/swap/_report.json                     | 231 +++++++++++++++++++
 models/swap/security_body_scanner.glb        | Bin 0 -> 1608 bytes
 models/swap/security_body_scanner.glb.import |  45 ++++
 models/swap/security_camera.glb              | Bin 0 -> 632628 bytes
 models/swap/security_camera.glb.import       |  45 ++++
 models/swap/security_cctv_camera.glb         | Bin 0 -> 1608 bytes
 models/swap/security_cctv_camera.glb.import  |  45 ++++
 models/swap/security_light.glb               | Bin 0 -> 144732 bytes
 models/swap/security_light.glb.import        |  45 ++++
 models/swap/security_locker.glb              | Bin 0 -> 48364 bytes
 models/swap/security_locker.glb.import       |  45 ++++
 models/swap/security_monitor_bank.glb        | Bin 0 -> 1608 bytes
 models/swap/security_monitor_bank.glb.import |  45 ++++
 models/swap/security_turnstile.glb           | Bin 0 -> 1624 bytes
 models/swap/security_turnstile.glb.import    |  45 ++++
 tests/floor2_test.gd                         |   6 +-
 tests/floor3_test.gd                         | 319 +++++++++++++++++++++++++++
 tests/floor3_test.gd.uid                     |   1 +
 tests/roam_test.gd                           |   4 +-
 tests/tower_test.gd                          |   2 +-
 tools/normalize_models.py                    |  43 +++-
 tower_consts.gd                              |  25 ++-
 zombie.gd                                    |  22 ++
 26 files changed, 1248 insertions(+), 29 deletions(-)
```
