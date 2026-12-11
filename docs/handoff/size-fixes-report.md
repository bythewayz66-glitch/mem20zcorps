# v1.24.0 / versionCode 27 — APK size fixes report

## Status
**DONE (Phase 1 gate hit, Phase 3 audit+exclude, Phase 4 downscale, tests + APK exported/verified).** Pushed to `main`.

## Version / commit
- Version: `1.24.0` / versionCode `27` (bumped in `export_presets.cfg` only)
- Branch: `main`

## Baseline
- Playto-verified v1.22.0 baseline (per brief): **509,452,602 bytes**
- v1.23.0 local export (VRAM preset flag only, no material change): **509,448,506 bytes** (`com.zcorpse.app` v1.23.0 vc26)
- This build (v1.24.0, after Phase 3+4): **421,305,408 bytes** (`com.zcorpse.app` v1.24.0 vc27) — **-88,143,098 bytes** vs 1.23.0 local baseline (-17.3%)

## Phase 1 — VRAM import sample (STOPPED per gate)
**Result: no material shrink. VRAM rollout stopped; no remaining texture .import files changed.**

Method (as briefed): selected the 10 largest `.ctex` files in `.godot/imported`, changed their source `.import` `compress/mode=0` -> `2` (VRAM Compressed) only for those 10, then ran `godot --headless --path . --import`, then compared `.ctex` sizes before/after.

Command:
- `timeout 300 /usr/local/bin/godot4 --headless --path . --import`

Sample (all 10 unchanged, delta 0 bytes):

| Texture (.ctex source) | Before bytes | After bytes | Delta |
|---|---:|---:|---:|
| post_office_grimecent_0.png | 15,820,566 | 15,820,566 | 0 |
| school_myrne_0.jpg | 11,951,358 | 11,951,358 | 0 |
| post_office_raja_3.png | 7,144,094 | 7,144,094 | 0 |
| post_office_gary_0.jpg | 6,304,390 | 6,304,390 | 0 |
| post_office_gary_2.png | 6,266,144 | 6,266,144 | 0 |
| gun-ak47_0.png | 6,020,868 | 6,020,868 | 0 |
| gorethax_texture_0.png | 5,982,942 | 5,982,942 | 0 |
| shack-new_0.png | 5,638,038 | 5,638,038 | 0 |
| gorethax_texture_0_metallic_roughness.png | 5,438,280 | 5,438,280 | 0 |
| post_office_raja_0.png | 5,297,418 | 5,297,418 | 0 |

Gate decision: sample did **not** shrink materially, so **VRAM mode changes were stopped** and **not rolled out** to the rest of the project. The 10 sample `.import` changes were reverted (`git restore`) to leave no pointless import-mode churn. No Phase 1 APK export (no `.ctex` change observed).

## Phase 2 — VRAM rollout
**Skipped (blocked by Phase 1 gate).** Per brief: only roll out if Phase 1 proves out. It did not.

## Phase 3 — Unused-asset audit (proven unused only)
Method: scanned code/scenes/resources/config/json for `res://` refs and dynamic-load patterns (`load`/`preload`/`ResourceLoader`/string paths) plus swap table references (`town_swap.gd`, `models/swap/_report.json`). Did not delete anything merely suspicious. Did not touch `models/swap_src/` or `models/new-guns/` (already excluded).

Audit result (conservative):
- `models/swap/*` GLBs/textures: **kept**. Many are referenced by basename/stem in `town_swap.gd` and `models/swap/_report.json` (dynamic swap system) and/or by code; not provably unused.
- `models/sedan-*.glb` + textures: **kept** (referenced by `game.gd` / `tests/shack_car_test.gd`).
- `models/shack.glb`, `models/tire-pile.glb`, `models/gun-*.glb`, `models/arms-*.glb`, `models/gorethax.glb`, `models/sanremo_70.glb` etc.: **kept** (referenced by code/tests).
- Proven unused (no references in `.gd/.tscn/.tres/.json/.cfg` outside self `.import`): `models/new-car/*` and `models/new-shack/*` (old/unwired car+shack source assets; not referenced by runtime, swap report, or tests). 

Action taken (safe exclusion, no source deletion):
- Added to `export_presets.cfg` `exclude_filter`: `models/new-car/*,models/new-shack/*` (in addition to existing `models/new-guns/*` and `models/swap_src/*`).

Size note: Phase 3 is a small/potentially modest export-packaging reduction (the two dirs are ~21MB on-disk source; imported/exported impact depends on exporter). Not measured as a separate APK export (measured in final export after Phase 4).

## Phase 4 — Targeted texture downscale (largest first)
Method: downscaled the largest remaining **environment/building/vehicle/static-prop** textures by integer factor 2 (4096->2048 or 2048->1024). Originals recoverable via git history. Reimported after downscale.

**Not downscaled (hero/close-up / risk noted):**
- `models/gorethax_texture_0*.png` (boss / close-up) — skipped
- `models/gun-ak47_*.png`, `models/gun-winchester_*.png` (first-person/viewmodel) — skipped
- `models/arms-rafferty_*.png`, `models/arms-djmaesen_*.png` (first-person arms, close-up) — skipped
- `models/swap/cop_mixamo_1.png`, `models/swap/dog_rajasree_*.png` (NPC/character textures; close-up risk) — skipped
- `models/new-shack/*`, `models/new-car/*` (already excluded from export) — skipped
- gas_station_monks 1024x1024 textures already at 1024 — skipped

Downscaled files (21):

| File | Before (px) | After (px) | Source bytes before | Source bytes after | Delta |
|---|---:|---:|---:|---:|---:|
| models/swap/post_office_grimecent_0.png | 4096x4096 | 2048x2048 | 16,104,307 | 4,507,863 | -11,596,444 |
| models/swap/post_office_raja_3.png | 2048x2048 | 1024x1024 | 6,906,927 | 1,479,099 | -5,427,828 |
| models/swap/post_office_raja_0.png | 2048x2048 | 1024x1024 | 5,746,324 | 1,606,037 | -4,140,287 |
| models/swap/post_office_gary_2.png | 2048x2048 | 1024x1024 | 5,175,497 | 1,257,213 | -3,918,284 |
| models/swap/subway_counter_0.png | 2048x2048 | 1024x1024 | 4,879,024 | 1,402,075 | -3,476,949 |
| models/swap/school_myrne_0.jpg | 4096x4096 | 2048x2048 | 3,959,950 | 838,287 | -3,121,663 |
| models/swap/hospital_vigneshwar_1.png | 4096x4096 | 2048x2048 | 3,349,441 | 1,573,928 | -1,775,513 |
| models/swap/post_office_gary_0.jpg | 2048x2048 | 1024x1024 | 2,732,369 | 213,251 | -2,519,118 |
| models/swap/cop_cruiser_murphy_10.png | 2048x2048 | 1024x1024 | 2,720,530 | 984,653 | -1,735,877 |
| models/swap/truck_tow_0.png | 2048x2048 | 1024x1024 | 2,677,470 | 976,174 | -1,701,296 |
| models/swap/church_handpainted_0.png | 4096x4096 | 2048x2048 | 2,498,808 | 1,003,321 | -1,495,487 |
| models/swap/post_office_raja_1.png | 2048x2048 | 1024x1024 | 2,164,391 | 599,605 | -1,564,786 |
| models/swap/post_office_gary_1.png | 2048x2048 | 1024x1024 | 1,899,875 | 782,092 | -1,117,783 |
| models/swap/truck_tow_4.png | 2048x2048 | 1024x1024 | 2,114,344 | 665,983 | -1,448,361 |
| models/swap/truck_tow_12.png | 2048x2048 | 1024x1024 | 1,721,641 | 971,893 | -749,748 |
| models/swap/cop_cruiser_murphy_12.png | 2048x2048 | 1024x1024 | 1,721,641 | 971,893 | -749,748 |
| models/swap/cop_cruiser_murphy_13.png | 2048x2048 | 1024x1024 | 2,319,281 | 926,128 | -1,393,153 |
| models/swap/cop_cruiser_murphy_6.png | 2048x2048 | 1024x1024 | 2,286,364 | 791,325 | -1,495,039 |
| models/sedan-blue_0.png | 2048x2048 | 1024x1024 | 4,521,484 | 1,087,639 | -3,433,845 |
| models/sedan-purple_0.png | 2048x2048 | 1024x1024 | 4,518,794 | 1,082,472 | -3,436,322 |
| models/sedan-red_0.png | 2048x2048 | 1024x1024 | 4,485,192 | 1,071,110 | -3,414,082 |

**Source texture delta total:** -59,711,613 bytes across 21 files.

Reimport command (after downscale): `timeout 300 /usr/local/bin/godot4 --headless --path . --import`

## APK measurement (final, after Phase 3+4)

- Before (v1.23.0 local): **509,448,506 bytes** (v1.23.0 vc26)
- After (v1.24.0 this build): **421,305,408 bytes** (v1.24.0 vc27)
- Delta: **-88,143,098 bytes** (-17.3%)

## Export + verification
- Export command: `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 ANDROID_SDK_ROOT=/opt/android-sdk GODOT_BIN=/usr/local/bin/godot4 ZCORPSE_OUT_APK=/home/userland/zcorpse-debug.apk ZCORPSE_TMP_APK_DIR=/home/userland/.tmp-apk python3 tools/run_zcorpse_export.py`
- Godot: `/usr/local/bin/godot4` (4.7.2.stable.official.ed1daf0bf)
- Export templates: `/root/.local/share/godot/export_templates/4.7.2.stable/` (previously sha256-verified)
- `aapt2` command: `aapt2 dump badging /home/userland/zcorpse-debug.apk | head -6`
- `aapt2` key output: `package: name='com.zcorpse.app' versionCode='27' versionName='1.24.0' platformBuildVersionName='16' platformBuildVersionCode='36' compileSdkVersion='36' compileSdkVersionCodename='16'` (pre-existing non-blocking themed_icon warning remains)
- APK: `/home/userland/zcorpse-debug.apk` (421,305,408 bytes)

## Tests (all 19 suites, 0 failed)
Command (per suite): `timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/<name>_test.gd`
Order (zombie last): `ambient,boss,fence,floor2,floor3,floor4,floor5,gun,realmap,roam,roof,shack_car,swap,tire,token,tower,track,car,zombie`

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
- VRAM rollout not performed because Phase 1 sample showed no `.ctex` size change at all (reported honestly). vram_texture_compression/for_mobile remains `true` in preset (from v1.23.0) but actual texture imports remain lossless (`mode=0`) except none changed by this build.
- No `.import` files hand-edited as a bulk hack; Phase 1 was a controlled 10-file sample and was reverted after gate fail.
- No gameplay/model/scene/balance/dialogue/tower/powers changes.
- `models/swap_src/` and `models/new-guns/` untouched (still excluded).
- Did not start 1.25 content packs in this build.
