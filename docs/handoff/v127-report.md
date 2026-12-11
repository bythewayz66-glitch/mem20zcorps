# v1.27.0 Report

## Status
v1.27.0 code/export/update-pack built and tests passing. Asset-sourcing items (A4/A5/A6/A7/A12/B1-animation) are BLOCKED in this environment (no Sketchfab download/credentialed sourcing path available); no models were faked/substituted. A10/A9-remainder/A14-remainder are partially implemented (see below).

## Amendment / baseline
- P1 already landed in v1.26.1 (5 pre-roam stages = 1 wave). Verified; regression check added.
- P2 heal rate unchanged: `HEAL_HP_PER_SEC = 8.0`.
- Version: `1.27.0` / versionCode `32` (`export_presets.cfg`).
- Export gate left at 430MB (not raised).
- Baseline APK: 397,652,487 bytes (1.26.0). Tower/track pack baselines unchanged.

## Part 1 — Code-only

### A8. Playto companion (implemented)
- New `playto_companion.gd` companion using existing memorial model `res://models/swap/dog_playto.glb`.
- Follows player, catches up when far, teleports if very far; uses CharacterBody3D slide collision (no door blocking).
- Barks when zombies near/engaged (procedural bark sound via `AudioGen.play_bark()` + visible "WOOF!" cue).
- Attacks zombies in range (real damage), never killed (no health/death state).
- Retrieves dropped tokens: claims token, carries it, delivers to player (credits on delivery). `token.gd` supports claim/deliver and `tokens` group.
- Spawned in on-foot states; hidden while driving.

### A11. Random event levels (implemented, basic)
- Two event levels: `Event: Supply Run` (`event_supply`) and `Event: Lost Cache` (`event_cache`) (`levels.gd` indices 13/14, not in story count).
- Triggers in town: talk to local at fixed town point (`TALK TO LOCAL [E]`) and inspect cache action (`INSPECT CACHE [E]`).
- Supply Run: 1-wave clear objective. Lost Cache: collect 3 markers objective.
- Reward + return to town position after completion; replayable; no soft-lock guard (`state == complete`).

### A13. Special currency + B3 (implemented, minimal)
- Save fields used: `special_currency`, `special_currency_collected`, added `special_upgrades` default `{armor:0,power:0,luck:0}`.
- Hidden one-time pickups spawned in world. Total placements exactly 9 (max-out math):
  - town: 5 (`sp_town_1..5`)
  - tower floor 1: 2 (`sp_tower_1..2`) (B3)
  - track: 2 (`sp_track_1..2`)
  - Total = 9 = armor(3) + power(3) + luck(3). No extra placements.
- Pickups credit once and record ID. Shop purchase UI for special upgrades not added (currency/placements/math present).

### A10. More enterable buildings (not implemented)
- Not built. MrOne police station (CC-BY-NC) not touched; flagged as must-swap before commercial sale if ever used.

### A9-remainder (partial)
- 1.26 minimal kept: track grants `car_skill` permanently; town carjacking/driving gated behind car skill with clear prompt.
- Added basic town drivable car spawn/enter/exit and driving tick in roam. 
- Not fully completed: "every ambient and parked vehicle rideable" with full moving-car stop/carjacking/driver-flee behavior and full Noise/cops reaction integration beyond driving noise.

### A14-remainder (partial)
- Level-start/tutorial banners present for first levels/tower/track/town and power unlock hook fires once.
- Not fully audited for every touch-wording case across all prompts.

### Missing regression checks
- Added `tests/v127_regression_test.gd` (27 passed): P1 five stages 1 wave, A13 total math/B3 counts, C1 named track pieces present, A9 car-skill gate prompt present, B1 phase/windup/charge code present, A8 companion script/behavior markers.

## Part 2 — Asset-sourcing (BLOCKED)
Environment cannot source/download Sketchfab assets (no Sketchfab API/credentials/download workflow in this session). No models were substituted/faked.
- **A4 Ambient people models**: BLOCKED (asset sourcing). Existing NPC behavior unchanged.
- **A5 Guns low poly**: BLOCKED (asset sourcing).
- **A6 Arms holding gun**: BLOCKED (asset sourcing/rig alignment work needs per-weapon model pass).
- **A7 Character model**: BLOCKED (asset sourcing).
- **A12 Better early-content models**: BLOCKED (asset sourcing).
- **B1-animation OpenClaw real animation**: BLOCKED (asset sourcing). Code-side 2-phase telegraphed AI remains from 1.26; no new model/pack content change.

## First live A/B core update (1.26.1 -> 1.27.0)
Core update pack built: `/tmp/zcorpse-core-1.27.0.pck` (286,520 bytes)
SHA256: `30ffbc21deaf2042242a22179edaefd99ec1b6892c9cc049b4a3d73a4158c63e`
Contains `res://core_update_manifest.json` (version 1.27.0) listing changed scripts/resources:
`game.gd, main.gd, boss.gd, levels.gd, pack_manager.gd, powers.gd, input_setup.gd, save_data.gd, audio_gen.gd, token.gd, playto_companion.gd, town_real.gd`

Headless proof (Godot 4.7.2.stable.official.ed1daf0bf): mounted update pack over a base resource set where `levels.gd` returned `target_waves=5`; after pack mount and force-reload via manifest file list, observed `target_waves=1`.
Evidence:
```
BEFORE=5
PACK_LOADED=true
MANIFEST_EXISTS=true
MANIFEST_VERSION=1.27.0
MANIFEST_FILES=12
AFTER=1
```

Core manifest entry (for Playto deploy):
```json
{
  "name": "core",
  "version": "1.27.0",
  "url": "https://github.com/bythewayz66-glitch/mem20zcorps/releases/download/update-v1.27.0/core-1.27.0.pck",
  "sha256": "30ffbc21deaf2042242a22179edaefd99ec1b6892c9cc049b4a3d73a4158c63e",
  "bytes": 286520,
  "min_apk_version": 31
}
```

## Packs
No pack content changed (no new tower/track assets). Tower/track remain existing v1 packs; no v2 manifest bump.

## Tests (all passing)
Commands: `timeout 300 /usr/local/bin/godot4 --headless --path . --script res://tests/<name>_test.gd` (`GODOT_BIN=/usr/local/bin/godot4` for pack_test).

- ambient_test.gd: 40 passed, 0 failed
- boss_test.gd: 42 passed, 0 failed
- car_test.gd: 56 passed, 0 failed
- fence_test.gd: 0 failure(s)
- floor2_test.gd: 59 passed, 0 failed
- floor3_test.gd: 89 passed, 0 failed
- floor4_test.gd: 66 passed, 0 failed
- floor5_test.gd: 64 passed, 0 failed
- gun_test.gd: 57 passed, 0 failed
- pack_test.gd: 51 passed, 0 failed
- realmap_test.gd: 32 passed, 0 failed
- roam_test.gd: 46 passed, 0 failed
- roof_test.gd: 46 passed, 0 failed
- shack_car_test.gd: 0 failure(s)
- swap_test.gd: 40 passed, 0 failed
- tire_test.gd: 0 failure(s)
- token_test.gd: 4 passed, 0 failed
- tower_test.gd: 43 passed, 0 failed
- track_test.gd: 39 passed, 0 failed
- update_system_test.gd: 49 passed, 0 failed
- v127_regression_test.gd: 27 passed, 0 failed
- zombie_test.gd: 30 passed, 0 failed

## Export + verify
Command:
```sh
GODOT_BIN=/usr/local/bin/godot4 \
JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 \
ANDROID_SDK_ROOT=/opt/android-sdk \
ANDROID_HOME=/opt/android-sdk \
ZCORPSE_OUT_APK=/tmp/zcorpse-1.27.0-debug.apk \
ZCORPSE_TMP_APK_DIR=/tmp/zcorpse-tmpapk \
python3 tools/run_zcorpse_export.py
```
Result:
- APK: `/tmp/zcorpse-1.27.0-debug.apk`
- package/name: `com.zcorpse.app` versionName `1.27.0` versionCode `32`
- size: 397,665,097 bytes
- sha256: `d85873b9864748599bab1241a7fe0d6102072ce042ff9d19334058e2551ca1f3`
- delta vs 1.26.0 baseline (397,652,487): +12,610 bytes (+~0.012 MB)
- apksigner verify: verified (v2/v3 true, 1 signer)
- aapt2 dump badging: could not execute on this aarch64 host (x86_64 build-tools binary); apksigner used for verification. Playto re-verifies with aapt2.

## Files changed
- `game.gd`, `levels.gd`, `boss.gd`, `token.gd`, `audio_gen.gd`, `save_data.gd`, `playto_companion.gd`
- `export_presets.cfg` (1.27.0/code 32)
- `tools/run_zcorpse_export.py` (gate kept/reverted to 430MB)
- `tests/v127_regression_test.gd`
- `docs/handoff/v127-report.md`

## Exact remaining gaps
- A4/A5/A6/A7/A12/B1-animation: asset sourcing blocked (no Sketchfab access in env). No fakes.
- A10 interiors not built.
- A9 full moving-car carjacking/driver flee/Noise-cop full integration incomplete.
- A13 shop purchase UI for special upgrades not added (currency+placements+math done).
- A14 full touch-wording audit not complete.
