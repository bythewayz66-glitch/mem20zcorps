# v1.25.0 / versionCode 28 — Content packs report (tower + track)

## Status
**DONE (code + tests + packs built/load-verified + core APK exported/aapt2-verified).** Not deployed to server (per brief).

## Version / commit
- Version: `1.25.0` / versionCode `28` (bumped in `export_presets.cfg` only)
- Branch: `main`

## What changed
- Split tower and track into downloadable `.pck` content packs (`tower.pck`, `track.pck`) built by `tools/build_packs.py`.
- Core APK excludes tower-only and track-only resources via Android preset `exclude_filter`.
- Added `pack_manager.gd` (manifest parse/validate, version compare, sha256 verify, local state in `user://packs.json`, install/load helpers, entry gating).
- Added game-side pack gating/download/load flow in `game.gd`: tower/track entry checks pack, downloads if manifest says missing/stale, verifies sha256, installs atomically, loads pack, then enters. Missing pack + no manifest/offline shows clear block message. Cancel button available during download.
- Added `tests/pack_test.gd`.
- No server deploy. No project.godot version bump.

## Pack split (derived, not guessed)

### Tower pack (tower floors 1-5 + roof + boss/monster/tower decor)
Source of truth: tower floor builders in `game.gd` (`_build_tower_floor*`), `boss.gd` (`OPENCLAW_GLB_PATH`), `zombie.gd` (`monster_skeleton.glb`), `tower_consts.gd`/levels.
Tower-only models:
- `boardroom_table`, `office_chair`, `office_desk`, `office_bookshelf`, `office_coatstand`
- floor 5 monster decor: `monster_cage_skeleton`, `monster_containment_cell`, `monster_stasis_tube`, `monster_specimen_tank`, `monster_specimen_rack`, `monster_bones_set`, `monster_bone_warrior`
- monster enemy model: `monster_skeleton` (zombie monster kind, tower floor 5 only)
- floor 4 decor: `floor4_leather_chair`, `floor4_victorian_painting`
- floor 3 security decor: `security_monitor_bank`, `security_cctv_camera`, `security_body_scanner`, `security_turnstile`, `security_locker`
- roof boss: `openclaw_robot` (OpenClaw boss)

Files (144):
- `models/swap/boardroom_table.glb`
- `models/swap/boardroom_table.glb.import`
- `models/swap/floor4_leather_chair.glb`
- `models/swap/floor4_leather_chair.glb.import`
- `models/swap/floor4_leather_chair_0.png`
- `models/swap/floor4_leather_chair_0.png.import`
- `models/swap/floor4_victorian_painting.glb`
- `models/swap/floor4_victorian_painting.glb.import`
- `models/swap/floor4_victorian_painting_0.png`
- `models/swap/floor4_victorian_painting_0.png.import`
- `models/swap/floor4_victorian_painting_1.png`
- `models/swap/floor4_victorian_painting_1.png.import`
- `models/swap/floor4_victorian_painting_2.png`
- `models/swap/floor4_victorian_painting_2.png.import`
- `models/swap/monster_bone_warrior.glb`
- `models/swap/monster_bone_warrior.glb.import`
- `models/swap/monster_bones_set.glb`
- `models/swap/monster_bones_set.glb.import`
- `models/swap/monster_cage_skeleton.glb`
- `models/swap/monster_cage_skeleton.glb.import`
- `models/swap/monster_cage_skeleton_0.png`
- `models/swap/monster_cage_skeleton_0.png.import`
- `models/swap/monster_cage_skeleton_1.png`
- `models/swap/monster_cage_skeleton_1.png.import`
- `models/swap/monster_containment_cell.glb`
- `models/swap/monster_containment_cell.glb.import`
- `models/swap/monster_containment_cell_dark.jpg`
- `models/swap/monster_containment_cell_dark.jpg.import`
- `models/swap/monster_containment_cell_dark_normal.jpg`
- `models/swap/monster_containment_cell_dark_normal.jpg.import`
- `models/swap/monster_containment_cell_grey.jpg`
- `models/swap/monster_containment_cell_grey.jpg.import`
- `models/swap/monster_containment_cell_grey_normal.jpg`
- `models/swap/monster_containment_cell_grey_normal.jpg.import`
- `models/swap/monster_containment_cell_screens.jpg`
- `models/swap/monster_containment_cell_screens.jpg.import`
- `models/swap/monster_containment_cell_white.jpg`
- `models/swap/monster_containment_cell_white.jpg.import`
- `models/swap/monster_containment_cell_white_normal.jpg`
- `models/swap/monster_containment_cell_white_normal.jpg.import`
- `models/swap/monster_skeleton.glb`
- `models/swap/monster_skeleton.glb.import`
- `models/swap/monster_skeleton_0.png`
- `models/swap/monster_skeleton_0.png.import`
- `models/swap/monster_skeleton_1.png`
- `models/swap/monster_skeleton_1.png.import`
- `models/swap/monster_skeleton_2.png`
- `models/swap/monster_skeleton_2.png.import`
- `models/swap/monster_skeleton_3.png`
- `models/swap/monster_skeleton_3.png.import`
- `models/swap/monster_specimen_rack.glb`
- `models/swap/monster_specimen_rack.glb.import`
- `models/swap/monster_specimen_rack_dark.jpg`
- `models/swap/monster_specimen_rack_dark.jpg.import`
- `models/swap/monster_specimen_rack_dark_normal.jpg`
- `models/swap/monster_specimen_rack_dark_normal.jpg.import`
- `models/swap/monster_specimen_rack_grey.jpg`
- `models/swap/monster_specimen_rack_grey.jpg.import`
- `models/swap/monster_specimen_rack_grey_normal.jpg`
- `models/swap/monster_specimen_rack_grey_normal.jpg.import`
- `models/swap/monster_specimen_rack_white.jpg`
- `models/swap/monster_specimen_rack_white.jpg.import`
- `models/swap/monster_specimen_rack_white_normal.jpg`
- `models/swap/monster_specimen_rack_white_normal.jpg.import`
- `models/swap/monster_specimen_tank.glb`
- `models/swap/monster_specimen_tank.glb.import`
- `models/swap/monster_specimen_tank_dark.jpg`
- `models/swap/monster_specimen_tank_dark.jpg.import`
- `models/swap/monster_specimen_tank_dark_normal.jpg`
- `models/swap/monster_specimen_tank_dark_normal.jpg.import`
- `models/swap/monster_specimen_tank_screens.jpg`
- `models/swap/monster_specimen_tank_screens.jpg.import`
- `models/swap/monster_specimen_tank_skin.jpg`
- `models/swap/monster_specimen_tank_skin.jpg.import`
- `models/swap/monster_specimen_tank_skin_normal.jpg`
- `models/swap/monster_specimen_tank_skin_normal.jpg.import`
- `models/swap/monster_specimen_tank_white.jpg`
- `models/swap/monster_specimen_tank_white.jpg.import`
- `models/swap/monster_specimen_tank_white_normal.jpg`
- `models/swap/monster_specimen_tank_white_normal.jpg.import`
- `models/swap/monster_stasis_tube.glb`
- `models/swap/monster_stasis_tube.glb.import`
- `models/swap/monster_stasis_tube_dark.jpg`
- `models/swap/monster_stasis_tube_dark.jpg.import`
- `models/swap/monster_stasis_tube_dark_normal.jpg`
- `models/swap/monster_stasis_tube_dark_normal.jpg.import`
- `models/swap/monster_stasis_tube_grey.jpg`
- `models/swap/monster_stasis_tube_grey.jpg.import`
- `models/swap/monster_stasis_tube_grey_normal.jpg`
- `models/swap/monster_stasis_tube_grey_normal.jpg.import`
- `models/swap/monster_stasis_tube_screens.jpg`
- `models/swap/monster_stasis_tube_screens.jpg.import`
- `models/swap/monster_stasis_tube_white.jpg`
- `models/swap/monster_stasis_tube_white.jpg.import`
- `models/swap/monster_stasis_tube_white_normal.jpg`
- `models/swap/monster_stasis_tube_white_normal.jpg.import`
- `models/swap/office_bookshelf.glb`
- `models/swap/office_bookshelf.glb.import`
- `models/swap/office_bookshelf_0.png`
- `models/swap/office_bookshelf_0.png.import`
- `models/swap/office_bookshelf_1.png`
- `models/swap/office_bookshelf_1.png.import`
- `models/swap/office_bookshelf_2.png`
- `models/swap/office_bookshelf_2.png.import`
- `models/swap/office_chair.glb`
- `models/swap/office_chair.glb.import`
- `models/swap/office_chair_0.png`
- `models/swap/office_chair_0.png.import`
- `models/swap/office_chair_1.png`
- `models/swap/office_chair_1.png.import`
- `models/swap/office_chair_2.png`
- `models/swap/office_chair_2.png.import`
- `models/swap/office_coatstand.glb`
- `models/swap/office_coatstand.glb.import`
- `models/swap/office_coatstand_0.png`
- `models/swap/office_coatstand_0.png.import`
- `models/swap/office_coatstand_1.png`
- `models/swap/office_coatstand_1.png.import`
- `models/swap/office_coatstand_2.png`
- `models/swap/office_coatstand_2.png.import`
- `models/swap/office_desk.glb`
- `models/swap/office_desk.glb.import`
- `models/swap/office_desk_0.png`
- `models/swap/office_desk_0.png.import`
- `models/swap/office_desk_1.png`
- `models/swap/office_desk_1.png.import`
- `models/swap/office_desk_2.png`
- `models/swap/office_desk_2.png.import`
- `models/swap/openclaw_robot.glb`
- `models/swap/openclaw_robot.glb.import`
- `models/swap/openclaw_robot_0.png`
- `models/swap/openclaw_robot_0.png.import`
- `models/swap/openclaw_robot_1.png`
- `models/swap/openclaw_robot_1.png.import`
- `models/swap/security_body_scanner.glb`
- `models/swap/security_body_scanner.glb.import`
- `models/swap/security_cctv_camera.glb`
- `models/swap/security_cctv_camera.glb.import`
- `models/swap/security_locker.glb`
- `models/swap/security_locker.glb.import`
- `models/swap/security_monitor_bank.glb`
- `models/swap/security_monitor_bank.glb.import`
- `models/swap/security_turnstile.glb`
- `models/swap/security_turnstile.glb.import`

### Track pack (track level 10 + track props/textures)
Source of truth: `_build_track_course()` in `game.gd`.
Track-only models: `track_start_finish`, `track_straight`, `track_curve`, `track_chicane`, `track_bridge`, `track_slope`, `track_checkpoint_arch`, `track_gokart_gantry`, `track_tyre_stack`, `track_bollard_cone`.

Files (78):
- `models/swap/track_bollard_cone.glb`
- `models/swap/track_bollard_cone.glb.import`
- `models/swap/track_bridge.glb`
- `models/swap/track_bridge.glb.import`
- `models/swap/track_bridge_concrete.jpg`
- `models/swap/track_bridge_concrete.jpg.import`
- `models/swap/track_bridge_concrete_normal.jpg`
- `models/swap/track_bridge_concrete_normal.jpg.import`
- `models/swap/track_bridge_road.jpg`
- `models/swap/track_bridge_road.jpg.import`
- `models/swap/track_checkpoint_arch.glb`
- `models/swap/track_checkpoint_arch.glb.import`
- `models/swap/track_checkpoint_arch_bcheck.jpg`
- `models/swap/track_checkpoint_arch_bcheck.jpg.import`
- `models/swap/track_chicane.glb`
- `models/swap/track_chicane.glb.import`
- `models/swap/track_chicane_grass.jpg`
- `models/swap/track_chicane_grass.jpg.import`
- `models/swap/track_chicane_grass_normal.jpg`
- `models/swap/track_chicane_grass_normal.jpg.import`
- `models/swap/track_chicane_kerb.jpg`
- `models/swap/track_chicane_kerb.jpg.import`
- `models/swap/track_chicane_road.jpg`
- `models/swap/track_chicane_road.jpg.import`
- `models/swap/track_curve.glb`
- `models/swap/track_curve.glb.import`
- `models/swap/track_curve_grass.jpg`
- `models/swap/track_curve_grass.jpg.import`
- `models/swap/track_curve_grass_normal.jpg`
- `models/swap/track_curve_grass_normal.jpg.import`
- `models/swap/track_curve_kerb.jpg`
- `models/swap/track_curve_kerb.jpg.import`
- `models/swap/track_curve_road.jpg`
- `models/swap/track_curve_road.jpg.import`
- `models/swap/track_gokart_gantry.glb`
- `models/swap/track_gokart_gantry.glb.import`
- `models/swap/track_slope.glb`
- `models/swap/track_slope.glb.import`
- `models/swap/track_slope_concrete.jpg`
- `models/swap/track_slope_concrete.jpg.import`
- `models/swap/track_slope_concrete_normal.jpg`
- `models/swap/track_slope_concrete_normal.jpg.import`
- `models/swap/track_slope_grass.jpg`
- `models/swap/track_slope_grass.jpg.import`
- `models/swap/track_slope_grass_normal.jpg`
- `models/swap/track_slope_grass_normal.jpg.import`
- `models/swap/track_slope_kerb.jpg`
- `models/swap/track_slope_kerb.jpg.import`
- `models/swap/track_slope_road.jpg`
- `models/swap/track_slope_road.jpg.import`
- `models/swap/track_start_finish.glb`
- `models/swap/track_start_finish.glb.import`
- `models/swap/track_start_finish_bstart.jpg`
- `models/swap/track_start_finish_bstart.jpg.import`
- `models/swap/track_start_finish_concrete.jpg`
- `models/swap/track_start_finish_concrete.jpg.import`
- `models/swap/track_start_finish_concrete_normal.jpg`
- `models/swap/track_start_finish_concrete_normal.jpg.import`
- `models/swap/track_start_finish_grass.jpg`
- `models/swap/track_start_finish_grass.jpg.import`
- `models/swap/track_start_finish_grass_normal.jpg`
- `models/swap/track_start_finish_grass_normal.jpg.import`
- `models/swap/track_start_finish_kerb.jpg`
- `models/swap/track_start_finish_kerb.jpg.import`
- `models/swap/track_start_finish_start.jpg`
- `models/swap/track_start_finish_start.jpg.import`
- `models/swap/track_straight.glb`
- `models/swap/track_straight.glb.import`
- `models/swap/track_straight_grass.jpg`
- `models/swap/track_straight_grass.jpg.import`
- `models/swap/track_straight_grass_normal.jpg`
- `models/swap/track_straight_grass_normal.jpg.import`
- `models/swap/track_straight_kerb.jpg`
- `models/swap/track_straight_kerb.jpg.import`
- `models/swap/track_straight_road.jpg`
- `models/swap/track_straight_road.jpg.import`
- `models/swap/track_tyre_stack.glb`
- `models/swap/track_tyre_stack.glb.import`

### Core (kept in APK)
- Levels 0-5 (waves/shack interior/Main Street/town roam), player, guns, zombies, NPCs/cops, town models/textures, shared assets.
- `models/swap/sanremo_70.glb` (+ textures) **kept in core** (shared): used by track (`_build_track_car`) AND by town parked showpiece placement in `town_swap.gd` at Track Lot (108,0,62). Per brief rule "shared files stay in the core, never duplicated into a pack".
- `models/gorethax.glb` stays in core (yard boss, not tower pack).
- `models/swap_src/*` and `models/new-guns/*` remain excluded as before.

### Ambiguity note
- `track_start_finish_gantry.glb` exists on disk but is not referenced by code; it was not included in the track pack and not added to excludes (left in core/untouched).
- No other ambiguous tower/track ownership found; shared/ambiguous rule applied (keep in core).

## Sizes
| Artifact | Size (bytes) |
|---|---:|
| v1.22.0 baseline APK (brief baseline) | 509,452,602 |
| v1.24.0 APK (previous build) | 421,305,408 |
| v1.25.0 core APK (this build) | 397,603,168 |
| `tower.pck` | 19290496 |
| `track.pck` | 2803264 |
| core + both packs | 419696928 |

Core APK delta vs 1.22.0 baseline: **-111849434 bytes**. Delta vs 1.24.0: **-23702240 bytes**.

## Pack manager behavior
- Manifest URL (const in `pack_manager.gd`): `https://mem20.com/zcorpse/packs/manifest.json`
- Local state: `user://packs.json` (installed pack version/hash/path). Packs installed to `user://packs/<name>.pck`.
- Manifest schema (JSON):
```json
{
  "packs": {
    "tower": {"name":"tower","version":1,"url":"https://mem20.com/zcorpse/packs/tower.pck","sha256":"<64-hex-sha256>","bytes":12345},
    "track": {"name":"track","version":1,"url":"https://mem20.com/zcorpse/packs/track.pck","sha256":"<64-hex-sha256>","bytes":12345}
  }
}
```
- Validation: requires object root, `packs` object, per-pack required fields (`name,version,url,sha256,bytes`), name==key, version>=1 int, bytes>=1 int, sha256 64-hex, url http/https/file.
- Version check: `manifest.version > installed.version` => stale/update needed.
- SHA256: verified before install and before load (`FileAccess.get_sha256`). Tampered/mismatched pack is rejected.
- Install: download to temp file, verify sha256, copy+verify to `user://packs/<name>.pck.tmp`, atomic rename over destination, then record state. Never silently deletes a working pack.
- Gating: tower entry (`_enter_tower` -> pack gate) and track entry (`_enter_track` -> pack gate). If installed+current (or installed+valid when manifest unavailable), pack is loaded then entry proceeds. If missing/stale and manifest known, download starts with progress/status label and cancel button. If missing and no manifest/offline, entry blocked with clear message (`"<Pack> pack not downloaded — connect to download it."`).
- Launch: manifest fetched non-blocking on startup (`_fetch_pack_manifest()`); stale packs are detected on entry (and manifest is available for update decisions).
- Core game (levels 0-5, town roam) does not require packs.

## Deploy layout (for Playto / mem20.com) — NOT deployed by this build
Place files behind existing web server at:
- `https://mem20.com/zcorpse/packs/manifest.json`
- `https://mem20.com/zcorpse/packs/tower.pck`
- `https://mem20.com/zcorpse/packs/track.pck`

Manifest values for this build (real hashes/sizes):
- tower: version `1`, sha256 `4693632ad9018d02322e4a14d1a7a6f8431fd97fdab56bf631beec04f904a8a9`, bytes `19290496`, url `https://mem20.com/zcorpse/packs/tower.pck`
- track: version `1`, sha256 `53ae8677fa231294a5c23b8d3c30d17c861b111b79d88d89b52bed15f7496e1a`, bytes `2803264`, url `https://mem20.com/zcorpse/packs/track.pck`

Suggested manifest to publish:
```json
{
  "packs": {
    "tower": {
      "name": "tower",
      "version": 1,
      "url": "https://mem20.com/zcorpse/packs/tower.pck",
      "sha256": "4693632ad9018d02322e4a14d1a7a6f8431fd97fdab56bf631beec04f904a8a9",
      "bytes": 19290496
    },
    "track": {
      "name": "track",
      "version": 1,
      "url": "https://mem20.com/zcorpse/packs/track.pck",
      "sha256": "53ae8677fa231294a5c23b8d3c30d17c861b111b79d88d89b52bed15f7496e1a",
      "bytes": 2803264
    }
  }
}
```

## Build script / reproducible commands
- Pack build script: `tools/build_packs.py` (derives file lists from confirmed tower/track model bases; excludes sanremo_70 shared asset).
- Build packs:
  - `python3 tools/build_packs.py --list-only`
  - `python3 tools/build_packs.py --out /tmp/zcorpse-packs-build --godot /usr/local/bin/godot4`
- Pack export uses Godot `--export-pack` with presets `TowerPack` / `TrackPack` (Android platform presets, `export_filter=resources`, explicit file lists) in `export_presets.cfg`.
- Core APK export:
  - `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-arm64 ANDROID_SDK_ROOT=/opt/android-sdk GODOT_BIN=/usr/local/bin/godot4 ZCORPSE_OUT_APK=/home/userland/zcorpse-debug.apk ZCORPSE_TMP_APK_DIR=/home/userland/.tmp-apk python3 tools/run_zcorpse_export.py`
- APK verify:
  - `aapt2 dump badging /home/userland/zcorpse-debug.apk | head -6`

## Load verification (real packs)
Command (clean temp project, no project assets; loads each pack and instantiates one resource):
- `timeout 120 /usr/local/bin/godot4 --headless --path /tmp/packtest --script res://pack_verify.gd` (temp project containing only `project.godot` + verify script)

Observed output:
```
tower_pack_loaded=true
tower_resource_loaded=true
tower_instantiated=true
track_pack_loaded=true
track_resource_loaded=true
track_instantiated=true
```

## Test results
`pack_test.gd` command: `timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/pack_test.gd`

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
| pack_test.gd | 51 passed, 0 failed |

## Not done / notes
- Packs/manifest **not deployed** to mem20.com/jnet1 (explicitly out of scope). Local build+load verified only.
- `sanremo_70` kept in core because it is shared (town parked showpiece + track drivable car).
- Pack download progress is shown as status text + cancellable button (no byte-by-byte progress bar; HTTPRequest download is buffered in this implementation).
- Pre-existing non-blocking `aapt2` themed_icon warning remains.
