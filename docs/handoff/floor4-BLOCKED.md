# Floor 4 (Executive Board) — BLOCKED (APK export)

## Build
- Build: Floor 4 (Executive Board) → v1.15.0, versionCode 18
- Repo: `https://github.com/bythewayz66-glitch/mem20zcorps`
- Local checkout: `/home/userland/mem20zcorps`
- Branch: `main`
- Work commit: `b4b40406c4c713589d9e7e103ec1ba8fbd3920c6`

## Status
Code/tests/version bump are implemented and passing. **APK export is BLOCKED** on this machine (missing Godot Android export templates, same as Floor 3). No APK was produced/faked.

## What was built
- Floor 4 added to tower (`TowerData.FLOORS`): 12 board zombies + 6 hider aides/assistants, kind `board`.
- Stats (actual, wave 1 tower baseline employee = 57.5 HP / 1.87 speed / 9.0 damage; exec = 86.25 / 1.5895 / 13.5):
  - Board zombie: 172.5 HP (57.5*3.0, 2x exec HP), 1.20054 speed (1.87*0.642, slower than exec), 27.0 damage (9*3.0, 2x exec damage), score 225 (above exec 150).
- Arena: 30x30m (half 15.0).
- Decor: boardroom built from office furniture set (`office_desk.glb`, `office_chair.glb`, `office_bookshelf.glb`, `office_coatstand.glb`) arranged as a long boardroom-table formation (desks joined end-to-end) with chairs around it, two bookshelf wall units, coatstands, side aide desks/chairs, framed wall panels (architectural boxes), and big west-wall windows (in-code architecture). **No `boardroom_table.glb` reuse** (Floor 2 centerpiece) and no Floor 2 room duplication.
- Hiders: 6 aides/assistants, dormant until within 8.0m, placed near furniture.
- Stairwell: east-wall next-floor door shows `FLOOR 5 — LOCKED UNTIL FLOOR 5 SHIPS`.
- First clear bonus: +150 tokens (`TowerData.CLEAR_BONUS`).

## Known gap (per brief)
- No leather chair models and no portrait models exist on disk. Boardroom uses `office_chair.glb` and architectural framed panels/windows (code). Leather chairs / portraits remain a gap for Playto/Jesse decision (Kilnz-build vs. small hunt). Floor still ships complete with on-disk assets.

## APK export blocker
Same as Floor 3 on this machine: Godot 4.7.2 Android export templates missing at `/root/.local/share/godot/export_templates/4.7.2.stable/` (android_debug/release.apk). `--install-android-build-template` could not find local template zip. JDK/SDK present (`/usr/lib/jvm/java-21-openjdk-arm64`, `/opt/android-sdk`, aapt2 at `/usr/bin/aapt2`) but no APK produced/faked.

## Test results (all passing)
Run with: `timeout 180 /usr/local/bin/godot4 --headless --path . --script res://tests/<name>_test.gd`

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

## Files changed (work commit)
- `export_presets.cfg` (version 1.15.0 / code 18)
- `tower_consts.gd` (Floor 4 def + BOARD tuning)
- `levels.gd` (TOWER_F4_INDEX + Floor 4 level)
- `zombie.gd` (make_board)
- `game.gd` (Floor 4 resolution/dispatch/build/spawn/tick/enter)
- `tests/floor4_test.gd`
- `tests/floor2_test.gd`, `tests/floor3_test.gd`, `tests/roam_test.gd`, `tests/tower_test.gd` (level-count/next-floor expectation updates)

### git show --stat (work commit)
```
b4b4040 v1.15.0: Tower Floor 4 (Executive Board) — board zombies, boardroom decor
 export_presets.cfg   |   4 +-
 game.gd              | 158 ++++++++++++++++++++++++++++++++-
 levels.gd            |  13 ++-
 tests/floor2_test.gd |   2 +-
 tests/floor3_test.gd |   6 +-
 tests/floor4_test.gd | 243 +++++++++++++++++++++++++++++++++++++++++++++++++++
 tests/roam_test.gd   |   2 +-
 tests/tower_test.gd  |   2 +-
 tower_consts.gd      |  17 +++-
 zombie.gd            |  13 +++
 10 files changed, 445 insertions(+), 15 deletions(-)
```
