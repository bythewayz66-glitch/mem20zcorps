# Floor 5 (Monsters) — Build Report

- Build: Tower Floor 5 "Monsters" (v1.17.0, versionCode 20)
- Commit: `d7be925f1363eb7fd0cd550b5dc3af12adfaed9e` (build) + this report commit`f6620cf3313c6b2892d38d94017505bbeed5cf9f`
- Branch: `main` (local), pushed to `origin/main` after this report is committed (see handoff note)
- Godot: `4.7.2.stable.official.ed1daf0bf` at `/usr/local/bin/godot4`
- Checkout: `/home/userland/mem20zcorps`

## What was built

- Added `OPENCODE INC — FLOOR 5` as tower floor 5 (level index 11, `Levels.TOWER_F5_INDEX = 11`; track remains index 10 / `TRACK_INDEX = 10`). 12 levels total.
- Floor 5 is a 30x30 m monster lair (same 15.0 half as Floors 2–4) with green fog/moon tint.
- Spawn: **20 monsters + 8 caged monsters** (28 total entities; 20 count, 8 hiders). The 8 caged monsters are dormant in cage props until the player gets within `TowerData.HIDER_RANGE` (8.0 m), then they break out/chase (same hider wake mechanic as other floors).
- Monster kind (`monster`) is the toughest regular zombie type (above Floor 4 board):
  - `MONSTER_HP_MUL = 4.348` => **250.01 HP** (employee baseline 57.5 HP, `hp_mul 1.15`)
  - `MONSTER_SPEED_MUL = 0.589` => **1.1006 speed** (employee baseline 1.87)
  - `MONSTER_DMG_MUL = 3.9` => **35.1 damage** (employee baseline 9)
  - `MONSTER_SCORE = 300` (above board 225)
  - token drop: 3–5
- Caged monsters use the same monster kind/stats; placed at 8 cage anchor points just outside each cage front.
- Lair decor (all real GLBs from `models/swap_src/`, normalized to `models/swap/`):
  - `monster_skeleton.glb` (monster base visual, Jesse-picked) <- `models/swap_src/browser-download-20261208T212328.000258035Z-0-skeleton_zombie.glb` ("Skeleton zombie" by hallercito, CC Attribution). 12,482 tris, normalized to 1.23x2.02x1.57 m (grounded). Used as the in-game monster model (`zombie.make_monster()` loads `res://models/swap/monster_skeleton.glb`).
  - `monster_cage_skeleton.glb` <- `...61-low_poly_skeleton_in_cage.glb` (8 cage props placed)
  - `monster_bones_set.glb` <- `...62-low-poly_stylized_bones_set__bone_prop_pack.glb` (5 bone piles)
  - `monster_containment_cell.glb` <- `...63-containment-cell.glb` (2 cells: one intact, one tilted/broken)
  - `monster_stasis_tube.glb` <- `...64-stasis-tube.glb` (2)
  - `monster_specimen_tank.glb` <- `...65-specimen-tank.glb` (2)
  - `monster_specimen_rack.glb` <- `...66-specimen-rack.glb` (2)
  - `monster_bone_warrior.glb` <- `...67-bone-warrior-3a0f95.glb` (1, used as lair statue/decor, not a separate enemy kind)
- Built in code (no fake models): hanging ceiling/wall chains (box primitives, 63 links) and green glow (emissive green panels + green point lights). Broken containment also has code debris boxes. Central lab table + green spill are code primitives.
- Roof door (east wall) is present but locked: prompt shows `ROOF — LOCKED UNTIL ROOF SHIPS` when approached (same locked-door pattern as Floors 2–4 next-floor door).
- First clear pays **+150 tokens** (`TowerData.CLEAR_BONUS`) and **unlocks fireball permanently** (adds `"fireball"` to `save_data["powers"]` on first clear only; fireball power itself was not reimplemented). Banner: `FLOOR 5 CLEAR!  +150 TOKENS  FIREBALL UNLOCKED!` on first clear.
- Town tower door routes to Floor 5 after Floor 4 is cleared (`TowerData.next_enterable_floor` / `_enter_tower`).

## Files changed (this build / working tree carried in)

- `tower_consts.gd` — Floor 5 def (20 monsters, 8 hiders, kind `monster`) + `MONSTER_*` tuning/score.
- `levels.gd` — `TOWER_F5_INDEX = 11`, Floor 5 level entry (index 11, layout `tower`, half 15).
- `game.gd` — resolve `_tower_floor==5` before `_build_arena()`; `_build_tower_floor5()` arena/decor; monster/caged-monster spawn branch; east-door prompt shows roof locked for floor 5; `_enter_tower()` routes to floor 5; floor-5 first-clear unlocks fireball and pays bonus.
- `zombie.gd` — `make_monster()` (hides humanoid box parts/eyes, loads normalized skeleton GLB, adds green emissive glow marker).
- `tools/normalize_models.py` — manifest entries for the 8 Floor-5 monster/lair GLBs (skeleton scale 0.028; others 1.0 as measured).
- `models/swap/monster_*.glb` (+ textures/imports) — normalized monster/lair assets.
- `models/swap/_report.json` — restored original report (was corrupted to 1 entry in the in-progress state) and merged in 8 monster entries with measured src/out bounds.
- `export_presets.cfg` — version bumped to `version/code=20`, `version/name="1.17.0"`.
- Tests updated for 12-level count / floor-5 routing: `tests/floor2_test.gd`, `tests/floor3_test.gd`, `tests/floor4_test.gd`, `tests/roam_test.gd`, `tests/tower_test.gd`, `tests/track_test.gd` (track had a leftover `11 entries` assertion; updated to 12 to keep green).
- New: `tests/floor5_test.gd`.

## Test results (headless, 0 failed)

Commands (run from `/home/userland/mem20zcorps`):

```sh
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/ambient_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/boss_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/fence_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/gun_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/realmap_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/roam_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/shack_car_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/swap_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/tire_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/token_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/tower_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/zombie_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/floor2_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/floor3_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/floor4_test.gd
timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/track_test.gd
timeout 280 /usr/local/bin/godot4 --headless --path . --script res://tests/floor5_test.gd
```

Results:

| suite | result |
| --- | --- |
| ambient_test.gd | 40 passed, 0 failed |
| boss_test.gd | 42 passed, 0 failed |
| fence_test.gd | 0 failure(s) (PASS checks) |
| gun_test.gd | 57 passed, 0 failed |
| realmap_test.gd | 32 passed, 0 failed |
| roam_test.gd | 45 passed, 0 failed |
| shack_car_test.gd | 0 failure(s) (PASS checks) |
| swap_test.gd | 36 passed, 0 failed |
| tire_test.gd | 0 failure(s) (PASS checks) |
| token_test.gd | 4 passed, 0 failed |
| tower_test.gd | 40 passed, 0 failed |
| zombie_test.gd | 30 passed, 0 failed |
| floor2_test.gd | 59 passed, 0 failed |
| floor3_test.gd | 89 passed, 0 failed |
| floor4_test.gd | 62 passed, 0 failed |
| track_test.gd | 38 passed, 0 failed |
| floor5_test.gd | 62 passed, 0 failed |

All listed suites: 0 failed.

## APK / aapt2

- APK export: **BLOCKED on this machine / not performed by agent** (per brief: "Export APK: Playto does the export, not you."). No APK was exported here and no aapt2 verification was run.
- `export_presets.cfg` bumped to `version/code=20`, `version/name="1.17.0"` for Playto's export.

## Not done / known gaps / notes

- Roof (Build 5 / OpenClaw) not started (next build, per brief order).
- Fireball unlock is wired on Floor 5 first clear by adding `"fireball"` to `save_data["powers"]` (and saving once) with the floor-clear banner; it uses the existing power id/definition in `powers.gd` and does not reimplement fireball.
- `track_test.gd` had a stale `Levels has 11 entries (track added)` assertion; updated to 12 so existing suites stay green after adding Floor 5 (level-count expectation update required by brief).
- `models/swap/_report.json` was found corrupted in the in-progress worktree (reduced to 1 entry: `monster_skeleton` only). Restored original 131-entry report from `HEAD` and added measured entries for the 8 Floor-5 monster/lair models.
- Monster visual uses the normalized `monster_skeleton.glb` (skeleton zombie) as the base; default humanoid box parts/eyes are hidden and a small green emissive glow marker is added. This is a real GLB model (not a placeholder).
- Chains/green glow are code-built primitives/lights (as brief allows). No chain/glow model files were invented or downloaded.
- Headless runs emit known Godot RID/ObjectDB leak warnings on exit (same class of warnings seen in existing suites); test pass/fail lines above are the authoritative results.

## Exact files changed

(See `git show --stat HEAD` for the build commit; report amend will include this file.)
