# ZCorpse v1.28.0 handoff (partial / not finished)

## Status
**NOT FINISHED / NOT PUSHED.** Core 1.28 code+model integration work is in place and tests pass after fixes, but the brief is not fully completed (remaining A9/A10/A14/dialogue-trigger coverage/audio/visual verification) and APK export was not completed/verified in this run. Per instructions, no "finished build" push was made.

## Version
- `export_presets.cfg`: 1.28.0 / versionCode 34
- `main.gd`: `BASE_VERSION = "1.28.0"`, `_installed_apk_version_code()` returns 34
- Export gate in `tools/run_zcorpse_export.py` remains 430MB

## Tests (headless, `/usr/local/bin/godot4 --path . --script res://tests/<name>_test.gd`, `GODOT_BIN` set for pack_test)
Full suite run (`/tmp/test_results2.json`) after parse fixes: **22/23 PASS, 1 FAIL** (`shack_car_test.gd` - test expected old shack model; test updated for intentional A12 cabin swap, then re-run passed).
Re-run confirmed passing after fixes:
- `tests/shack_car_test.gd`: 0 failure(s)
- `tests/gun_test.gd`: 57 passed, 0 failed (updated for intentional A5 pistol/M4 swap expectations)
- `tests/swap_test.gd`: 40 passed, 0 failed (rail naming/count updated for P1 continuous-rail rework)
- `tests/update_system_test.gd`: 52 passed, 0 failed
- `tests/v127_regression_test.gd`: 27 passed, 0 failed
- `tests/v128_regression_test.gd`: all checks passed
- `tests/pack_test.gd`: passed

Full suite files (23): ambient, boss, car, fence, floor2, floor3, floor4, floor5, gun, pack, realmap, roam, roof, shack_car, swap, tire, token, tower, track, update_system, v127_regression, v128_regression, zombie.

## What landed
- P1: rail rebuilt from `TownReal.RAILWAYS` continuously (`game.gd` `_build_railways()`), STANDALONE rail entries skipped. `swap_test` adjusted for rework naming/count.
- P2: options panel layout responsive/scroll-safe (`options_panel.gd`).
- P4: clouds softened/raised/unshaded.
- P5: town ground extended.
- P6: banner top-wide/autowrap.
- P8: simple town grass MultiMesh.
- P3/P7: not visually verified end-to-end.
- A4: townsfolk models integrated (`models/npc-kim.glb`, `models/npc-mechanic.glb`, `models/npc-granny/scene.gltf`), clips per CREDITS (kim/mechanic mixamo_com, granny ArmatureAction_001); no fake walk cycle, code-driven movement.
- A5/A6: staged gun swaps for pistol/shotgun/SMG/Rifle(M4) (`models/guns128/*`); Winchester/M170/AK unchanged. Per-weapon gun/arms offset table in `player.gd`. Pistol uses existing arms rig (no doubled-hands code path); visual grip needs on-device verification.
- A7: `models/player-survivor.glb` integrated (Idle clip), code-driven movement, blue star kept.
- A12: `models/zombie-animated.glb` (Idle/Walk/Attack/Death) and `models/zombie-melee/scene.gltf` (idle/move/melee attack/lunge) used for base zombies; monster visuals unaffected. Shack visual swap to `models/shack-cabin.glb` + `models/shack-furniture.glb` (collision/layout unchanged).
- B1-animation: OpenClaw model swapped to `models/swap/openclaw_robot_new.glb` (staged openclaw-robot-new). Animation hook maps states to available RobotArmature clips (Idle/Jump used; no confirmed walk cycle — code-driven movement, honest). Existing 2-phase AI kept. Tower pack v2 rebuilt.
- A13: SPECIAL shop tab (Armor/Power/Luck, 1 special token/level, max 3, save/load persisted). Armor reduces damage taken; luck adds small extra token chance. Power purchase persists (no dedicated damage multiplier wired yet).
- Radio: `radio_dialogue.gd` contains verbatim KZED 104.7 batch 1 (12 ads + 6 host segments) + Batch 2 (51 ids present in file). HUD radio text overlay, toggle button + R key, plays in car-driving/track. No fake TTS audio.
- Dialogue: partial Batch 2 trigger wiring (shop open, track entry, tower floor/roof entry, OpenClaw phase2, event completion). Not all ids have live triggers.
- Update UX: title update status made visible/colored; BASE_VERSION/code synced.
- Credits: `docs/MODEL_CREDITS_1.28.md` (from staged CREDITS) + in-game "MODEL CREDITS (CC BY)" menu button with embedded fallback.

## Packs
Rebuilt with `GODOT_BIN=/usr/local/bin/godot4 python3 tools/build_packs.py --out /tmp/zcorpse_packs_128`:
- `tower.pck` (v2): 29,094,648 bytes, sha256 `04667136ff452460d10fb1532d02ce6b05838f7bd59fe5f7e0bd9797c133f5f6`
- `track.pck` (unchanged content): 2,803,264 bytes, sha256 `53ae8677fa231294a5c23b8d3c30d17c861b111b79d88d89b52bed15f7496e1a`
`pack_test.gd` passed. Tower preset updated to include `openclaw_robot_new` assets.

## Core update pack (1.27.0 -> 1.28.0)
Built with `tools/build_core_update.gd`:
- `/tmp/zcorpse-core-1.28.0.pck` (not in git)
- bytes: 61,689,372
- sha256: `73f1269690f1ce2139b3db836864f7ab1a413451446e01d830cd43f6aaf17401`
- manifest files: 138 (+ `res://core_update_manifest.json`)
- includes changed scripts/resources and integrated model files.

Headless proof (`/tmp/prove_core.gd`, mount+force-reload):
- `MOUNTED=true`
- `MANIFEST_FILES=138`
- `MAIN_LOADED=true` (`ResourceLoader.load(..., CACHE_MODE_IGNORE)`)
- `HAS_128=true`
- `HAS_CODE34=true`
- `RADIO_DIALOGUE=true`

Manifest entry for Playto (suggested):
- name: `core`
- version: `34`
- sha256: `73f1269690f1ce2139b3db836864f7ab1a413451446e01d830cd43f6aaf17401`
- bytes: `61689372`
- min_apk_version: `33` (1.27.x base; APK 1.28 is code 34)

Note: update pack is ~59MB because it carries new model resources (honest size).

## APK
Not exported/verified in this run. `aapt2` not runnable on this aarch64 host (`/opt/android-sdk/build-tools/34.0.0/aapt2`); apksigner available. Export not attempted due to unfinished brief items and risk of producing a "finished" but incomplete build.

## Not completed / blocked
- A9 remainder: full carjacking (run in front of moving car to stop/take, driver exits/flees) + Noise tie-in + all ambient/parked town vehicles rideable.
- A10 interiors: not built. MrOne police station is CC BY-NC (do not ship) and no staged CC0/CC-BY replacement; BLOCKED for Playto sourcing/licensing decision. hospital_props/subway_counter license verification not completed.
- A14 remainder: full tutorial/touch-wording audit across game (only partial existing tutorial touched indirectly).
- Batch 2: not all 51 ids wired to live gameplay triggers.
- OpenClaw taunts real machine-voice audio: BLOCKED in this environment (no real voice generator); text shipped.
- P3/P7: visual fixes not fully verified.
- Tower pack load-verified beyond pack_test/export build not done on device; core update not deployed.

## Files of note
- Code: `game.gd`, `player.gd`, `npc.gd`, `boss.gd`, `zombie.gd`, `main.gd`, `shop_panel.gd`, `options_panel.gd`, `radio_dialogue.gd`
- Tests updated for intentional swaps: `tests/gun_test.gd`, `tests/shack_car_test.gd`, `tests/swap_test.gd`; added `tests/v128_regression_test.gd`
- Pack builder/preset: `tools/build_packs.py`, `export_presets.cfg`
- Credits: `docs/MODEL_CREDITS_1.28.md`
