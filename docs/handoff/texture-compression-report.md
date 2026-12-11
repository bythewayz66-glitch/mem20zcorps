# v1.23.0 / versionCode 26 — VRAM texture compression report

## Status
**DONE (setting flipped + tests + APK exported/verified). No material APK size reduction observed.**

## Commit
- Build commit: `b3ac374` (`v1.23.0: enable mobile VRAM texture compression`)
- Branch: `main`

## What changed
- In `export_presets.cfg` only: set `vram_texture_compression/for_mobile=true` (was `false`) and bumped version to `1.23.0` / code `26`.
- No `.import` files changed. No textures/models/gameplay/prompts/tests changed.

## Before/after APK size comparison
| Build | versionName | versionCode | APK bytes | Delta vs 1.22 baseline |
|---|---|---:|---:|---:|
| 1.22.0 baseline (Playto-verified, per brief) | 1.22.0 | 25 | 509,452,602 | baseline |
| 1.22.0 local export (this machine, previous build) | 1.22.0 | 25 | 509,448,506 | -4,096 bytes |
| 1.23.0 this export (VRAM mobile compression enabled) | 1.23.0 | 26 | 509,448,506 | -4,096 bytes vs baseline (no material change) |

**Result:** no material size drop. The APK size is effectively unchanged. Per brief, numbers reported honestly; no `.import` files were hand-edited and no further texture/import forcing was attempted (separate investigation).

## Export + verification
- Pre-export check: `df -h /tmp` showed 112G available on this machine; no stale `/tmp/tmpexport-*.apk` files found. (`/home/userland/.tmp-apk` also clean/small.)
- Export command: `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 ANDROID_SDK_ROOT=/opt/android-sdk GODOT_BIN=/usr/local/bin/godot4 ZCORPSE_OUT_APK=/home/userland/zcorpse-debug.apk ZCORPSE_TMP_APK_DIR=/home/userland/.tmp-apk python3 tools/run_zcorpse_export.py`
- Godot: `/usr/local/bin/godot4` (4.7.2.stable.official.ed1daf0bf)
- Export templates: already assembled in `/root/.local/share/godot/export_templates/4.7.2.stable/` (from repo `export-templates/`, previously sha256-verified).
- `aapt2` command: `aapt2 dump badging /home/userland/zcorpse-debug.apk | head -6`
- `aapt2` output (key lines):
  - `warn: resource com.godot.game:mipmap/themed_icon for config 'anydpi-v26' is a file reference to 'res/mipmap-anydpi-v26/themed_icon.xml' but no such path exists.` (pre-existing non-blocking)
  - `package: name='com.zcorpse.app' versionCode='26' versionName='1.23.0' platformBuildVersionName='16' platformBuildVersionCode='36' compileSdkVersion='36' compileSdkVersionCodename='16'`
- APK: `/home/userland/zcorpse-debug.apk` (509,448,506 bytes)

## Tests (all 0 failed)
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

## Not done / notes
- No material APK size reduction from `vram_texture_compression/for_mobile=true` alone on this export; reported honestly per brief. No import files hand-edited.
- No gameplay/model/texture/dialogue/tower/powers/balance changes.
- Pre-existing non-blocking `aapt2` themed_icon warning remains.
