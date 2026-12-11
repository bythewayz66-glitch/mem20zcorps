# v1.26.0 BLOCKED (partial progress)

## Status
BLOCKED — v1.26.0 is not complete/releasable. This report documents real progress made, evidence, and exact blockers. No APK/pack was faked.

## Base / branch
- Repo: `/home/userland/mem20zcorps`
- Branch: `main` (synced with `origin/main` before work)
- Starting commit: `3c32489` (`1.26 brief A16: glide gets its own separate button`)
- Version NOT bumped yet (still 1.25.1 / versionCode 29 in `export_presets.cfg`) because release criteria are not met.

## What was implemented (real, in working tree)

### Update system (brief "build first") — partial
Files: `pack_manager.gd`, `main.gd`, `tests/update_system_test.gd`

Implemented:
- A/B update state in `user://updates.json` with slots `user://updates/slot_a.pck` / `user://updates/slot_b.pck`, active pointer, and `last_good_slot`.
- Manifest parsing extended (`parse_core_manifest`) to accept `min_apk_version` and optional `core` entry (`name,version,url,sha256,bytes`) plus existing `packs`.
- Download to inactive slot temp file, sha256 verify, atomic install, pointer flip. Old slot kept.
- Boot/load path: `load_active_core_update()` loads active slot, verifies sha256, marks boot_ok on success; on failure rolls back to last_good slot, or to base game if no good slot.
- `min_apk_version` gate: blocks with clear message "This update needs the new app install."
- Title screen: shows running version+slot (`1.26.0` label base / slot label from state), non-blocking update check on launch, "Check for updates" button, download with progress text and cancel, verify, "Apply update" confirmation, apply-at-safe-point via scene reload (no app relaunch). Save data untouched.
- Update system tests added (`tests/update_system_test.gd`): 49 passed, 0 failed.

Not fully complete:
- Pause-menu update check/apply UI not added (title screen has it; brief allows title or pause).
- Background download is HTTPRequest-buffered (progress shown from downloaded bytes/body size), not streamed-to-file chunked; functional but simple.
- Script-override proof shows limitation (see below) — requires `core_update_manifest.json` file list for CACHE_MODE_IGNORE reload; not proven for arbitrary scripts without manifest.

### A1 Streets/sidewalks alignment (partial fix)
Files: `town-map/gen_town.py`, `town_real.gd` (regenerated), `game.gd`
- Fixed generator source to emit `SIDEWALK_SEGS` per road segment (offset to both sides of each named street segment), so visual sidewalks align to actual OSM road segments.
- Regenerated `town_real.gd` via `python3 town-map/gen_town.py` (no hand-edit). Generator output: `sidewalk segs: 159`, wrote `town_real.gd` (297 lines), clearance check reported `clearance: all NPC routes + traffic loops clear`.
- `game.gd` now renders `TownReal.SIDEWALK_SEGS` for sidewalk visuals; NPC routes remain unchanged for NPC walking.

### A2 Grass in free roam
File: `game.gd`
- Town ground uses existing small texture `res://models/swap/track_straight_grass.jpg` (already in project, ~10KB source) with tiling material. No new texture added; no material APK growth expected from asset addition.

### A3 Sky/sun visible
File: `game.gd`
- Actual cause (evidence from code): town fog density came from level fog (`_fog_density()` = level fog_density * 0.6 * porch factor) and was applied globally; fog washed out sky/sun. Procedural sky sun was not tuned for visibility.
- Fix: clamped town fog density (`<=0.002`), set `fog_aerial_perspective=0.15`, `fog_sky_affect=0.2`, tuned ProceduralSkyMaterial sun (`sun_angle_max`, `sun_curve`) and brighter day/dusk/night sky colors; kept DirectionalLight3D as sun.

### A16/A17 Dynamic skill button + Heal
Files: `powers.gd`, `input_setup.gd`, `save_data.gd`, `game.gd`
- Added `heal` power (built-in from start, key `H`, hold to heal slowly). Heal rate: `HEAL_HP_PER_SEC = 8.0` (8 HP/sec while held). Desktop key: `H` (hold).
- `save_data` defaults include `powers:["heal"]`, `active_skill:"heal"`, tutorial/special-currency/car_skill fields.
- Replaced 1.25.1 separate FIREBALL touch button with one dynamic `SKILL: <ACTIVE>` button + `SET SKILL` cycle control. Only one active skill at a time (heal/fireball). Glide keeps its own separate hold button, visible once unlocked.
- Fireball keyboard (F) still works; heal keyboard hold (H) works. Active skill is saved.

### B2 tutorial trigger hook
File: `game.gd`
- `unlock_power()` now triggers one-time tutorial banner per power (`tutorials_seen` saved). Floor 5 fireball unlock path also triggers `_maybe_show_power_tutorial("fireball")` once. OpenClaw glide unlock goes through `unlock_power("glide")` and will trigger once.

## Script-override proof (Godot 4.7.2 headless) — EVIDENCE
Required by brief: prove script override actually works in Godot 4.7.2 or report BLOCKED with evidence.

Probe (automated in `tests/update_system_test.gd`, also reproduced manually):
- Build PCK containing modified `res://thing.gd` (returns 2; original returns 1).
- `ProjectSettings.load_resource_pack(update.pck, true)` returns true.
- Normal `load("res://thing.gd")` after pack load returns cached old script (`AFTER_NORMAL=1`).
- `ResourceLoader.load("res://thing.gd", "", ResourceLoader.CACHE_MODE_IGNORE)` returns updated script (`AFTER_IGNORE=2`).

Conclusion (honest): a plain scene reload after mounting a pack does **not** apply script overrides in Godot 4.7.2 because scripts/resources remain cached. Script override works without app restart only when changed resources are explicitly reloaded with `CACHE_MODE_IGNORE` and then scenes are re-instantiated. The implemented loader supports this via optional `res://core_update_manifest.json` (`{"files":["res://..."]}`) which is reloaded with CACHE_MODE_IGNORE after pack mount. Arbitrary script updates without a manifest/list are BLOCKED by engine cache behavior (no restart-in-disguise performed).

## Tests run (real)
Environment: `/usr/local/bin/godot4` (Godot 4.7.2.stable.official.ed1daf0bf), headless.

Passed:
- `tests/update_system_test.gd`: 49 passed, 0 failed
- `tests/pack_test.gd`: 51 passed, 0 failed
- `tests/ambient_test.gd`: 40 passed, 0 failed
- `tests/boss_test.gd`: 42 passed, 0 failed
- `tests/car_test.gd`: 56 passed, 0 failed
- `tests/floor2_test.gd`: 59 passed, 0 failed
- `tests/floor3_test.gd`: 89 passed, 0 failed
- `tests/floor4_test.gd`: 66 passed, 0 failed
- `tests/floor5_test.gd`: 64 passed, 0 failed
- `tests/gun_test.gd`: 57 passed, 0 failed
- `tests/roof_test.gd`: 46 passed, 0 failed
- `tests/fence_test.gd`: 0 failure(s) (passes; summary format differs)

Not fully re-run in this interrupted session after later edits: full 20-suite sweep + remaining suites (`player_model_test`, `save_test`, `shop_test`, `smoke_test`, `texture_test`, `tower_test`, `track_test`, `zombie_mesh_test`, etc.) need a clean full run before any release claim.

## Blockers / not done (must be completed for 1.26.0)

### Release-blocking
- Version not bumped to 1.26.0 / versionCode 30.
- Core APK not exported / not `aapt2`-verified.
- Tower/track packs v2 not rebuilt / not load-verified / no manifest entries (sha256/bytes).
- Full 20+ suite run not completed cleanly after all edits; new required checks not all implemented (A1 alignment regression, C1 continuity, A8 companion follow/attack/retrieve, C2/A9 car-skill grant+town-driving gate, B1 boss phases+glide grant, B2 tutorial triggers fire once, A13 special-currency total math).
- `docs/handoff/v126-report.md` (release report) not produced because release is not done.

### A-section incomplete
- A1: visual/road alignment improved by generator segs; needs in-game visual verification/regression check.
- A4/A5/A6/A7/A12: require real Sketchfab/model assets (converted glTF 1K/2K, never Original) with recorded author+license. No fake models added. Blocked without sourcing real licensed assets in-workspace or explicit provided assets.
- A8 Playto companion: not implemented.
- A9 town driving+carjacking behind car skill: not implemented (existing driving is track-only). C2 skill grant/gating not wired.
- A10 police station + store interiors: not implemented (police station is CC-BY-NC MrOne asset; must flag/swap before commercial sale if touched).
- A11 random event levels: not implemented.
- A13 special currency: fields added to save defaults only; no pickups/placement/math.
- A14 tutorials: only power-unlock tutorial hook added; full first-5-level + per-skill tutorial flow not implemented.
- A15 planes/tanks/helicopters: correctly absent.

### B-section incomplete
- B1 OpenClaw real animation + real fight AI: not implemented.
- B3 special-currency placements: not implemented.
- B4 tower.pck v2 rebuild/load-verify/manifest: not done.

### C-section incomplete
- C1 track pieces coherent drivable course + regression check: not verified/fixed.
- C2 track tutorial grants car skill permanently; gate town driving/carjacking: not implemented.
- C3 car/tutorial unmissable: not implemented.
- C4 track.pck v2 rebuild/load-verify/manifest: not done.

## Files changed locally (real)
- `pack_manager.gd`
- `main.gd`
- `game.gd`
- `powers.gd`
- `input_setup.gd`
- `save_data.gd`
- `town-map/gen_town.py`
- `town_real.gd` (regenerated)
- `tests/update_system_test.gd`
- `docs/handoff/v126-BLOCKED.md` (this file)

## Exact next commands (for continuation)
- Run full suite: `export GODOT_BIN=/usr/local/bin/godot4; for t in tests/*_test.gd; do echo === $t; timeout 300 $GODOT_BIN --headless --path . --script res://$t 2>&1 | tail -2; done`
- Build packs: `python3 tools/build_packs.py --out /tmp/zcorpse-packs --godot $GODOT_BIN`
- Export APK (after bump): read `tools/run_zcorpse_export.py` then run with required env vars; verify with `aapt2 dump badging`.

