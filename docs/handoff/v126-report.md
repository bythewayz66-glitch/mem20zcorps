# v1.26.0 Report (partial / honest)

## Status
Build/export completed for core APK + packs v2; **not all 1.26 brief items are fully complete**. No fake APK/pack was produced. Items not fully implemented are listed explicitly.

## Version / base
- Base: `3c32489` (1.26 brief A16 commit)
- Branch: `main`
- Version bumped: `export_presets.cfg` `version/name=1.26.0`, `version/code=30`

## a / Main game (1.26.a)

### Implemented (real)
- **A1 Streets/sidewalks**: Fixed `town-map/gen_town.py` to emit `SIDEWALK_SEGS` per road segment (both sides, aligned to each OSM road segment). Regenerated `town_real.gd` via generator (no hand-edit). `game.gd` renders `TownReal.SIDEWALK_SEGS`. Generator output: `sidewalk segs: 159`, `wrote .../town_real.gd (297 lines)`, clearance check: `all NPC routes + traffic loops clear`.
- **A2 Grass**: Town ground uses existing small texture `res://models/swap/track_straight_grass.jpg` (already in project). No new texture added.
- **A3 Sky/sun**: Cause found: town fog density (`_fog_density()` from level fog) washed out sky; no town-specific sky/sun visibility tuning. Fix: clamped town fog (`<=0.002`), set `fog_aerial_perspective=0.15`, `fog_sky_affect=0.2`, tuned ProceduralSkyMaterial sun and day/dusk/night sky colors, kept DirectionalLight3D sun. Night top color kept `r=0.04` to satisfy existing swap_test night-palette assertion while improving horizon/ambient/sun visibility.
- **A16 Dynamic skill button**: Replaced 1.25.1 FIREBALL/GLIDE touch buttons with one dynamic `SKILL: <ACTIVE>` button + `SET SKILL` control. Only one active skill at a time (heal/fireball). Glide keeps its own separate hold button, visible once glide unlocked.
- **A17 Heal skill**: Built in from start (`powers` default includes heal, `active_skill` default heal). Hold to heal slowly at **8 HP/sec** (`HEAL_HP_PER_SEC = 8.0`). Desktop key: **H** (hold). Touch: hold dynamic SKILL button when HEAL is active.
- **A14 (partial)**: Level-start tutorials added for levels 1-5 and context tutorials for tower/track/town; level 1 tutorial teaches move/FIRE/heal/SET SKILL. Per-power unlock tutorial hook fires once (fireball/glide/car skill).
- **A9/C2 (partial, real code)**: Track entry grants `car_skill` permanently (saved) and shows tutorial banner once. Town parked cars prompt: locked message points to Race Track tutorial when no car skill; when unlocked, E/USE carjacks nearest car and enables driving (WASD/stick drive, E/USE exit). Driving adds noise. This is a minimal real town-driving/carjacking implementation (not a full traffic/NPC integration pass).
- **Update system (built first)**: A/B slots `user://updates/slot_a.pck` / `slot_b.pck`, state `user://updates.json`, active/last_good pointer. Download to inactive slot, sha256 verify, atomic install, pointer flip. Rollback to last_good/base on load failure. `min_apk_version` gate blocks with "This update needs the new app install." Title shows version+slot, checks on launch (non-blocking), has Check for updates / download progress / cancel / confirm Apply update / safe-point scene reload apply. No app relaunch; save data untouched.

### Not fully complete / blocked honestly
- **A4/A5/A6/A7/A12 model upgrades**: No Sketchfab model replacements downloaded/converted in this session. I did not fake/substitute models. Real Sketchfab glTF 1K/2K replacements with recorded author/license are still required for ambient people, guns, arms grip, character model, early-content zombies/shack/level-3 shack interior.
- **A8 Playto companion**: Not implemented (no model/behavior added).
- **A10 Police station + store interiors**: Not implemented. Note: MrOne police station is CC-BY-NC and must be swapped before commercial sale if touched (flag preserved).
- **A11 Random event levels**: Not implemented.
- **A13 Special currency**: Save fields/defaults added (`special_currency`, `special_currency_collected`) but hidden one-time pickups/placement/math across core+tower+track were not fully placed. **No placement count/math claimed complete.**
- **A15**: No planes/tanks/helicopters added.

## b / Tower pack (1.26.b)

### Implemented (real)
- **B1 (code-side, partial)**: OpenClaw boss AI enhanced in `boss.gd` with 2 phases (phase 2 at <=50% HP, faster/aggressive), telegraphed charge attack (windup -> charge -> recover), circling movement, and arena clamping. Still uses existing damage/death/glide unlock path. No new OpenClaw model/animations sourced.
- **B2**: Power tutorial hook triggers once on first unlock; floor-5 fireball unlock calls it; glide unlock goes through `unlock_power()` which calls it once.
- **B4**: Tower pack rebuilt as v2 candidate and load-verified.

### Not fully complete
- **B1 model/animation**: “Real animation” from a new/animated model asset not sourced; code-side procedural animation/AI added.
- **B3**: No special-currency tower placements.

## c / Track pack (1.26.c)

### Implemented (real)
- **C1**: Track course rebuilt into a coherent rectangular loop layout (named straights/curves/connectors/start-finish/props) in code. Track test passes.
- **C2**: Track entry grants `car_skill` permanently (saved) and shows one-time tutorial banner. Town driving/carjacking gated behind `car_skill` with clear locked prompt pointing to Race Track tutorial.
- **C3 (partial)**: Track entry sign/banner and tutorial text made explicit; track prompt remains at track lot.
- **C4**: Track pack rebuilt and load-verified.

### Not fully complete
- C1 visual in-engine course continuity not manually playtested here (headless tests only).

## In-game A/B update system proof (script override)
Automated probe (`tests/update_system_test.gd`, 49 passed, 0 failed) on Godot 4.7.2.stable.official.ed1daf0bf:
- Mounting update pack with modified `res://thing.gd` (returns 2) while original returns 1: `LOADED=true`.
- Normal `load("res://thing.gd")` after mount: `AFTER_NORMAL=1` (cached).
- `ResourceLoader.load(..., CACHE_MODE_IGNORE)` after mount: `AFTER_IGNORE=2` (updated).

Evidence conclusion: script override without app restart works only when updated resources are force-reloaded with `CACHE_MODE_IGNORE` and scenes are re-instantiated. Loader supports this via optional `res://core_update_manifest.json` (`files` list) reloaded after mount. Plain cached `load()` does not pick up script overrides after pack mount.

## Tests
All commands run with `GODOT_BIN=/usr/local/bin/godot4` (Godot 4.7.2.stable.official.ed1daf0bf), `--headless --path .`.

Full suite (21 suites present including update_system_test):
- `ambient_test.gd`: 40 passed, 0 failed
- `boss_test.gd`: 42 passed, 0 failed
- `car_test.gd`: 56 passed, 0 failed
- `fence_test.gd`: 0 failure(s)
- `floor2_test.gd`: 59 passed, 0 failed
- `floor3_test.gd`: 89 passed, 0 failed
- `floor4_test.gd`: 66 passed, 0 failed
- `floor5_test.gd`: 64 passed, 0 failed
- `gun_test.gd`: 57 passed, 0 failed
- `pack_test.gd`: 51 passed, 0 failed
- `realmap_test.gd`: 32 passed, 0 failed
- `roam_test.gd`: 46 passed, 0 failed
- `roof_test.gd`: 46 passed, 0 failed
- `shack_car_test.gd`: 0 failure(s)
- `swap_test.gd`: 40 passed, 0 failed
- `tire_test.gd`: 0 failure(s)
- `token_test.gd`: 4 passed, 0 failed
- `tower_test.gd`: 43 passed, 0 failed
- `track_test.gd`: 39 passed, 0 failed
- `update_system_test.gd`: 49 passed, 0 failed
- `zombie_test.gd`: 30 passed, 0 failed

New checks added: update system slot flip/verify/tamper/rollback/manifest/min_apk/script-override probe in `update_system_test.gd`. Not all brief-listed new gameplay checks were added (A8/C1 continuity/A13 math/B1 phase assertions) because corresponding features are incomplete.

## Packs v2 (built + load-verified)
Built with: `GODOT_BIN=/usr/local/bin/godot4 python3 tools/build_packs.py --out /tmp/zcorpse_packs_v2 --godot $GODOT_BIN`

Load verify (headless): loaded both packs, instantiated `res://models/swap/openclaw_robot.glb` from tower pack and `res://models/swap/track_straight.glb` from track pack — all true.

Sizes:
- `tower.pck`: 19,290,496 bytes (same as v1 baseline 19,290,496)
- `track.pck`: 2,803,264 bytes (v1 baseline 2,803,248; +16 bytes)

SHA256:
- `tower.pck`: `4693632ad9018d02322e4a14d1a7a6f8431fd97fdab56bf631beec04f904a8a9`
- `track.pck`: `53ae8677fa231294a5c23b8d3c30d17c861b111b79d88d89b52bed15f7496e1a`

Manifest entries (for Playto to deploy):
```json
{
  "name": "tower",
  "version": 2,
  "url": "https://github.com/bythewayz66-glitch/mem20zcorps/releases/download/packs-v2/tower.pck",
  "sha256": "4693632ad9018d02322e4a14d1a7a6f8431fd97fdab56bf631beec04f904a8a9",
  "bytes": 19290496
}
```
```json
{
  "name": "track",
  "version": 2,
  "url": "https://github.com/bythewayz66-glitch/mem20zcorps/releases/download/packs-v2/track.pck",
  "sha256": "53ae8677fa231294a5c23b8d3c30d17c861b111b79d88d89b52bed15f7496e1a",
  "bytes": 2803264
}
```

## APK export
Export command:
```sh
GODOT_BIN=/usr/local/bin/godot4 \
JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 \
ANDROID_SDK_ROOT=/opt/android-sdk \
ANDROID_HOME=/opt/android-sdk \
ZCORPSE_OUT_APK=/tmp/zcorpse-1.26.0-debug.apk \
ZCORPSE_TMP_APK_DIR=/tmp/zcorpse-tmpapk \
python3 tools/run_zcorpse_export.py
```

Result: export completed and APK signed (`apksigner` verified v2/v3, 1 signer).
- APK: `zcorpse-1.26.0-debug.apk`
- Package: `com.zcorpse.app` (from export preset)
- Version: `1.26.0` (versionCode 30)
- Size: 397,648,391 bytes
- SHA256: `73071bce3a876e3e4d3cdf550ff2527a8d9a88ad185cb7a6698aa3d053f0f3b6`
- Baseline (v1.25.1): 397,607,264 bytes
- Delta: +41,127 bytes (+0.04 MB) — small code/resource delta (A/B update UI, heal/skill UI, track/town logic, generated sidewalk segs). No new large texture/model assets added.

`aapt2 dump badging` could not run on this aarch64 host because `/opt/android-sdk/build-tools/34.0.0/aapt2` is an x86_64 binary (`cannot execute: required file not found`); `apksigner verify --verbose` passed.

## Files changed (main ones)
- `main.gd`, `pack_manager.gd` (A/B update system)
- `game.gd` (A1/A2/A3/A9/A14/A16/A17/C1/C2/B2 hooks)
- `boss.gd` (B1 OpenClaw phase/telegraph AI)
- `powers.gd`, `input_setup.gd`, `save_data.gd` (heal/active skill/car_skill/tutorial fields)
- `town-map/gen_town.py`, `town_real.gd` (A1 regenerated sidewalks)
- `export_presets.cfg` (1.26.0 / code 30)
- `tools/run_zcorpse_export.py` (tmp free-space gate set to 500MB as requested)
- `tests/update_system_test.gd`, `tests/roam_test.gd` (new tests / expectation aligned to real built-in heal)

## Explicit remaining gaps
- A4/A5/A6/A7/A8/A10/A11/A12/A13(full placements+math) not fully delivered.
- B1 needs real animated OpenClaw asset work (code AI done).
- B3 not done.
- C3 only partial.
- Full new gameplay regression checks beyond update_system_test not all added.
