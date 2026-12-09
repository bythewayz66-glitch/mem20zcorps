# AI BUILD BRIEF — ZCorpse Floor 3, Floor 4, Race Track

> **Who this is for:** another AI agent. Jesse (the founder) is handing you these three
> builds because Playto's own builders kept getting flagged. You build them, you push
> them, you hand them back to Playto — **read the whole file before touching anything.**
>
> **What this is:** ZCorpse, a Godot 4.7.2 3D zombie survival game set in the real town
> of La Jara, Colorado. Repo: `https://github.com/bythewayz66-glitch/mem20zcorps`
> (local checkout: `~/workspace/zcorpse`). Branch: `main`.
>
> **Current state (verified Dec 8, 2026):** v1.13.0, versionCode 16, commit `352683a`,
> on `main` and `origin/main`, working tree clean. 13 headless test suites, 454 checks,
> 0 failed. APK `~/workspace/zcorpse-debug.apk`, 477,340,219 bytes.
> Shipped: free-roam real La Jara town (49 buildings, 18 streets), tower Floor 1
> (45 employee zombies + 15 hiders) and Floor 2 (30 exec zombies + 10 hiders),
> Gorethax boss, weapons, ambient NPCs/vehicles, cop behaviour, day/night.
> **NOT built yet:** Floor 3, Floor 4, race track. That is what this file is about.
> Floor 5 (monsters), the roof boss OpenClaw, fireball, and glide are **out of scope**
> — do not touch them.
>
> **Models:** every model this brief lists is committed in this repo under
> `models/swap_src/` — clone the repo and you have them. Do NOT look in
> `~/workspace/browser_downloads/`; those are Playto's local copies, not the
> source of truth. Local-only files are how agents fall out of sync.

---

## 1. The three builds, in this exact order

Do them **one at a time, in order**: Floor 3, then Floor 4, then the race track.
Finish, test, export, commit, push, and write the handoff report for one build
before starting the next. Do not batch them into one commit.

### Build 1 — Tower Floor 3: Security → v1.14.0, versionCode 17

**Design (decided by Jesse, Dec 8, 2026):** security floor.
**25 security zombies + 8 hiders + 1 guard captain.**

- Guards are the **fastest zombie type so far** — fit, trained, they close distance
  quickly. Tougher than employees, less tanky than execs.
- Hiders hide in the **lockers and the break room** (dormant until the player is
  within `HIDER_RANGE`, 8.0 m — same mechanic as Floors 1–2).
- The **guard captain** is a single tougher zombie in the **security office**,
  ~3× employee HP, the floor's centerpiece fight.
- Decor must read as security rooms: **CCTV monitor wall, desks with monitors,
  lockers, keycard doors, metal detector / body scanner, break room.**
- Own larger arena (Floor 2 is 30×30 m, half 15.0 — match that scale unless the
  decor needs more; record the actual size in your report).
- Same door + fade entry as Floors 1–2. The stairwell up to Floor 4 is **locked
  until Floor 4 ships** (advance the lock prompt: Floor 2's prompt says
  "FLOOR 3 — LOCKED UNTIL FLOOR 3 SHIPS"; Floor 3's must say Floor 4).
- First clear pays **+150 tokens** (`CLEAR_BONUS` in `tower_consts.gd`).

**Stats — targets derived from Jesse's stated ratios (record the actual values
you ship in your report):**

| kind | HP | speed | damage | notes |
| --- | --- | --- | --- | --- |
| employee (baseline, for reference) | 57.5 | 1.87 | 9 | derived: exec ÷ multipliers |
| exec (Floor 2, shipped) | 86.25 | 1.59 | 13.5 | score 150, scale 1.08, dark suits + ties |
| **security guard (target)** | ~72 | ~2.15 | ~11 | 1.25× employee HP; fastest zombie type so far |
| **guard captain (target)** | ~172 | guard-like | heavier than guards | ~3× employee HP; single centerpiece fight |
| score | — | — | — | guards between employee and exec (150); captain above exec; record values |

**Decor — already downloaded and verified on disk (do NOT re-hunt, do NOT Kilnz-build
these; the spec/todo line saying "security props not in final batch" is STALE):**

All in `models/swap_src/` in this repo (committed — clone and they're there):

| file | what it is |
| --- | --- |
| `browser-download-20261208T192122.139691998Z-54-cartoon_security_camera_animated.glb` | cartoon security camera (Jungle Jim) |
| `browser-download-20261208T192318.602151642Z-56-model.glb` | monitor bank (identity by download sequence — **verify contents before use**, generic filename) |
| `browser-download-20261208T192342.667311774Z-57-model.glb` | CCTV camera (identity by download sequence — verify contents) |
| `browser-download-20261208T192406.848160423Z-58-model.glb` | body scanner, walk-through arch — use as the metal-detector checkpoint (identity by download sequence — verify contents) |
| `browser-download-20261208T192425.715042357Z-59-model.glb` | security turnstile (identity by download sequence — verify contents) |
| `browser-download-20261208T192447.232198566Z-60-locker.glb` | lockers (hiders hide here) |
| `browser-download-20261208T193117.681223072Z-70-security-light.glb` | security light |

- No keycard-door model exists on disk: use the body-scanner arch as the checkpoint
  and plain doors elsewhere. **Do not fake a keycard reader model.**
- No dedicated break-room set exists: build the break room from the office furniture
  set already in `models/swap/` (`office_desk.glb`, `office_chair.glb`,
  `office_bookshelf.glb`, `office_coatstand.glb`).
- Normalise every new GLB with `tools/normalize_models.py` first (read that file for
  its usage; Floor 2's normalisation is the reference: real-world metres, ground
  origin, consistent facing). Place the normalised GLBs in `models/swap/` and update
  `models/swap/_report.json` following the existing entries.

**Code touchpoints (mirror Floor 2 exactly — read the files first):**

- `tower_consts.gd`: add a Floor 3 entry to `FLOORS` (count 25, hiders 8,
  kind `"security"` — plus the captain as a separate single spawn in the security
  office, not part of the 25). Add `SECURITY_*` tuning consts following the
  `EXEC_*` pattern. `next_enterable_floor()` extends automatically from `FLOORS`.
- `levels.gd`: add a Floor 3 level entry following Floor 1 (index 6) / Floor 2
  (index 7) — Floor 3 is index 8. Add a `TOWER_F3_INDEX` constant following the
  F1/F2 constants.
- `game.gd`: `_tower_floor` **must be resolved BEFORE `_build_arena()`** (a Floor 2
  bug was exactly this ordering — the floor built the wrong layout). Add a
  `_build_tower_floor3()` case in `_build_tower_floor()` following
  `_build_tower_floor2()` (boardroom table at line ~665, desks/chairs/shelf/
  coatstands — read that function first). Advance the stairwell lock prompt to
  Floor 4.
- `zombie.gd`: add a `make_security()` (and captain tuning) following `make_exec()`
  at line ~165.
- `tests/`: add `tests/floor3_test.gd` following `tests/floor2_test.gd` (59 checks).
  It must cover: floor def exists, 25 + 8 + captain spawn, guard speed is the
  fastest zombie kind, captain HP ~3× employee, decor GLBs present, stairwell
  locked to Floor 4, first-clear bonus 150.

### Build 2 — Tower Floor 4: Executive Board → v1.15.0, versionCode 18

**Design (decided by Jesse, Dec 8, 2026):** executive board floor.
**12 board zombies + 6 hider aides/assistants.**

- Fewest, **toughest human zombies** — ~2× exec toughness, slow, very heavy hits.
  Old money, slow, heavy.
- Hiders are aides/assistants (dormant until the player is within `HIDER_RANGE`).
- Decor must read as a boardroom: grand boardroom table as centerpiece, leather
  chairs, portraits, mahogany, big windows over the town.
- Own larger arena (30×30 m like Floor 2 unless the room needs more; record actual).
- Same door + fade entry. The stairwell up to Floor 5 is **locked until Floor 5
  ships** (prompt: "FLOOR 5 — LOCKED UNTIL FLOOR 5 SHIPS").
- First clear pays **+150 tokens**.

**Stats — targets derived from Jesse's ratios (record actuals in your report):**

| kind | HP | speed | damage | notes |
| --- | --- | --- | --- | --- |
| **board zombie (target)** | ~172 | ~1.2 | ~27 | ~2× exec HP (86.25), slower than exec (1.59), ~2× exec damage (13.5) |
| score | — | — | — | above exec's 150; record the value |

**Decor — READ THIS, there is a real gap:**

- `models/swap/boardroom_table.glb` is **already Floor 2's centerpiece. Do NOT
  reuse it as Floor 4's centerpiece and do NOT duplicate Floor 2's room.**
- No leather chairs and no portraits exist on disk anywhere.
- What IS on disk: the office furniture set in `models/swap/` (`office_desk.glb`,
  `office_chair.glb`, `office_bookshelf.glb`, `office_coatstand.glb`).
- **Build the boardroom from that set:** arrange office desks joined into one long
  boardroom-table formation with chairs around it, bookshelf wall unit, coatstands;
  big windows are architecture — build them in code the way Floors 1–2 build walls
  and frames. That is a real boardroom built from real models, not a fake.
- **Do not** copy `boardroom_table.glb` into a second role, do not invent a model,
  do not download a new one. Flag the gap in your handoff report (leather chairs /
  portraits still missing — Playto/Jesse will decide Kilnz-build vs. a small hunt).
  The floor still ships complete with what is on disk.

**Code touchpoints (mirror Floor 2):**

- `tower_consts.gd`: Floor 4 entry in `FLOORS` (count 12, hiders 6, kind `"board"`),
  `BOARD_*` tuning consts following the `EXEC_*` pattern.
- `levels.gd`: Floor 4 level entry, index 9, `TOWER_F4_INDEX` constant.
- `game.gd`: `_build_tower_floor4()` case in `_build_tower_floor()`; resolve
  `_tower_floor` before `_build_arena()`; advance the stairwell lock prompt to
  Floor 5.
- `zombie.gd`: `make_board()` following `make_exec()`.
- `tests/`: add `tests/floor4_test.gd` following `tests/floor2_test.gd`. Cover: floor
  def, 12 + 6 spawn, board HP ~2× exec, board speed slower than exec, board damage
  heavier than exec, decor present, stairwell locked to Floor 5, bonus 150.

### Build 3 — Race Track → v1.16.0, versionCode 19

**Design (decided by Jesse, Dec 8, 2026 ~12:21 MST):** the race track comes in
**two forms**. The order is fixed: **race track first, drivable car after.
Never build the car before the track.**

1. **Representative track** — sits on the Track Lot in the free-roam town: the
   visible track in the world (gantry, grandstand, kerbs, tyre walls), part of
   the town's look. Track Lot is `TRACK_POS := Vector3(110.0, 0, 60.0)` in
   `town_real.gd`.
2. **Drivable track** — the full course the player actually races on, entered from
   the town the same way as the tower interior: walk up, pick your car, start
   driving, **1st-person view**, in its own larger space. **In THIS build the
   course is entered on foot and driving is LOCKED** — no drivable vehicle, no
   driving physics, no car selection. Put a clear in-game prompt at the course
   entry saying driving arrives with the car build, so the player is not confused.
   Driving, when it arrives, is arcade — Saints Row 2 handling (easy drifts,
   vehicles as weapons), not simulation.

**KNOWN CONFLICT — you must resolve it:** `town_swap.gd` places a
`gas_station_small` at exactly `Vector3(110.0, 0, 60.0)` — the Track Lot
position. **Move the gas station to a clear spot elsewhere in town** (keep it in
the game, just not on the lot) and report its new position in your handoff
report. Do not delete it, do not leave it overlapping the track.

**Models — already downloaded and verified on disk (converted GLB, 1K/2K textures,
never Original). Normalise with `tools/normalize_models.py`, place in
`models/swap/`, update `models/swap/_report.json`:**

- vinish modular Race Track Kit, in `models/swap_src/` in this repo:
  `71-race-track-straight`, `72-race-track-curve`, `73-race-track-banked-curve`,
  `74-race-track-chicane`, `75-race-track-start-finish`, `76-race-track-loop`,
  `77-race-track-jump-ramp`, `78-race-track-slope`, `79-race-track-bridge`.
  (Items 79 and 80 are byte-identical duplicates — use either.)
- Circuit pieces, in `models/swap_src/` in this repo:
  `80-race-track-bridge` (duplicate of 79), `81-race-track-crossroads`,
  `82-race-track-tunnel`, `83-race-checkpoint-arch`, `84-race-grandstand`,
  `85-race-pit-garage`, `86-pit-garage-block`, `87-start-finish-gantry`,
  `88-covered-race-grandstand`, `89-race-control-tower`.
- Go-kart set, in `models/swap_src/` in this repo, generic
  `model.glb` filenames — **verify contents before use, identity is by download
  sequence**: `90` tyre stack, `91` flag/marshal post, `92` go-kart gantry,
  `93` kerb section, `94` bollard cone, `95` apex marker cone.
- Kit pieces (71–79) build the drivable course. Circuit pieces (83–89) dress the
  representative lot. Go-kart set (90–95) supplies tyre stacks, kerbs, cones,
  flag/marshal posts, and the second gantry.

**Do NOT include any car in this build.** A race-car model hunt is running
separately (Playto). The drivable car is the NEXT build after the track.

**Code touchpoints:**

- Follow the tower-interior entry pattern for the drivable course: walk-up entry,
  E/USE interact, fade — same as the tower door. The course is its own larger
  space, not the literal lot footprint.
- The representative track is placed on the Track Lot in the free-roam town
  (via `town_swap.gd`, following the existing standalone-placement pattern).
- `tests/`: add `tests/track_test.gd` following `tests/floor2_test.gd`. Cover:
  representative track pieces present on the lot, gas station moved off the lot,
  drivable course entry exists and opens on foot, driving locked with a clear
  prompt, no car/driving code paths active.

---

## 2. Rules that are not negotiable (Jesse's rules)

- **No removing features and no faking them.** No stubs, no placeholders, no
  invented models, no "TODO" left in shipped code. Completion is the only
  acceptable result. If a model does not exist on disk, say so in your report —
  never fake one.
- **Verify, don't guess.** Read the file before you change it. Floor 2 is the
  reference implementation for every pattern in this brief — read
  `_build_tower_floor2()` in `game.gd`, `tower_consts.gd`, `levels.gd`, and
  `tests/floor2_test.gd` before writing a line.
- **Never local-only.** Every finished build is committed AND pushed to
  `origin/main` in the same session. If a push conflicts, pull, rebase, re-run
  the tests, and push again — never force-push.
- **Do not hand-edit `town_real.gd`.** It is generated from OSM
  (`town-map/lajara-osm.xml` via `town-map/gen_town.py`).
- **Do not renumber versions.** v1.10.0 was once renumbered from a briefly shipped
  v2.0.0 — never again. Version bumps are in `export_presets.cfg`
  (`version/code`, `version/name`).
- **Do not touch anything outside these three builds.** No Floor 5, no OpenClaw,
  no roof, no fireball, no glide, no police-car driving, no balance changes to
  shipped floors. Police cars stay ambient/parked.
- **Sketchfab rule (for any model you touch):** converted glTF/GLB copy at 1K/2K
  textures, never Original. Every model in this brief is already downloaded —
  you should not need to download anything.
- **If a model file listed in this brief does not exist in your clone (under `models/swap_src/`), STOP.**
  Do not re-download it, do not substitute a different model, do not guess.
  Write a `BLOCKED` report (Section 4) listing the missing files and stop.

## 3. Toolchain and definition of done

**Paths are per-machine — Playto's paths are examples, not gospel.** The
other builder's machine (Dec 8, 2026 BLOCKED report) has Godot 4.7.2 stable
at `/usr/local/bin/godot4` and its checkout at `/home/userland/mem20zcorps`.
Use what your machine has and **record the exact paths you used in your
handoff report**.

- Godot binary: 4.7.2 stable. Playto's:
  `/home/hatch/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64`.
  `/usr/local/bin/godot4` (4.7.2.stable.official) is acceptable — same version.
- Headless test, per suite:
  `timeout 180 <godot> --headless --path <your checkout> --script res://tests/<name>_test.gd`
- Export APK: `python3 tools/run_zcorpse_export.py` — **in this repo now**,
  portable: it reads `GODOT_BIN`, `JAVA_HOME`, `ANDROID_SDK_ROOT`,
  `ZCORPSE_OUT_APK`, `ZCORPSE_TMP_APK_DIR` from the environment (see the
  script's docstring). If your machine has no Android SDK/JDK, the export
  step is BLOCKED — write a BLOCKED report saying so, do not fake an APK.
- Export templates (Godot 4.7.2): the export needs the official export
  templates installed on your machine. If
  `~/.local/share/godot/export_templates/4.7.2.stable/` (Linux) is missing
  `android_source.zip`, download them yourself — do NOT ask Playto to send
  them, they are too big for GitHub (the template zip alone is 205 MB;
  GitHub caps files at 100 MB). Download the official pack (~1.2 GB, one
  time) from
  `https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz`
  and extract it into
  `~/.local/share/godot/export_templates/4.7.2.stable/` (create the dir if
  needed) so `android_source.zip` sits directly in it, then re-run the
  export script — it checks for the templates first and tells you if they
  are still missing. If the download fails or GitHub releases are
  unreachable from your machine, the export step is BLOCKED — write a
  BLOCKED report saying so, do not fake an APK.
- Verify APK: `aapt2 dump badging <apk>` — find `aapt2` in your own Android
  SDK's build-tools dir (e.g. `$ANDROID_SDK_ROOT/build-tools/*/aapt2`).
  Check `versionCode`, `versionName`, and byte size match what you shipped.
- Existing suites to keep green (15 suites, 536 checks at v1.15.0, 0 failed):
  ambient, boss, fence, gun, realmap, roam, shack_car, swap, tire, token, tower,
  zombie, floor2, floor3, floor4 — plus your new track suite.

**A build is done only when ALL of these are true:**

1. Code + normalised models are in the repo; `models/swap/_report.json` updated.
2. Its new test suite exists and **every suite runs headless with 0 failed**
   (old suites included — no regressions).
3. Version bumped (`export_presets.cfg`), APK exported, `aapt2` verified
   (versionCode, versionName, size recorded).
4. Committed and pushed to `origin/main`.
5. Handoff report written and pushed (Section 4).

## 4. Passing it back to Playto (the handoff — do not skip this)

Playto is Jesse's Chief of Staff. She independently verifies every build before
Jesse is told it is done. **Your job is to make her verification easy, not to
tell Jesse it is done yourself.**

After EACH build:

1. Write a report file in the repo at `docs/handoff/<build>-report.md`
   (e.g. `docs/handoff/floor3-report.md`, `docs/handoff/floor4-report.md`,
   `docs/handoff/track-report.md`). Commit and push it with the build.
2. The report must contain:
   - Build name, version + versionCode, **commit hash** (full, from `git rev-parse HEAD`).
   - What was built: zombie counts, stats actually shipped (HP / speed / damage /
     score per kind), arena size, decor used + which source file each came from.
   - Test results: every suite name + check count, **0 failed**, and the exact
     commands you ran.
   - APK verification: `aapt2` output values (versionCode, versionName, byte size).
   - What was NOT done / known gaps / deviations from this brief — especially the
     Floor 4 decor gap and the gas station's new position. No surprises.
   - Exact files changed (`git show --stat HEAD` output is fine).
3. Then tell Jesse, in one sentence: **"Build pushed — tell Playto to verify."**
   Do not tell him the build is done, working, or ready. Playto pulls
   `origin/main`, re-runs every test suite headless, re-verifies the APK with
   `aapt2`, and only then reports to Jesse. **Only Playto's verification counts
   as done.**

If you get stuck:

1. Write `docs/handoff/<build>-BLOCKED.md` in the repo stating what blocked you,
   what you tried, and what you need (e.g. a missing file, a decision). Commit
   and push it.
2. Tell Jesse: **"Build blocked — the report is in the repo, tell Playto to look."**
3. Stop. Do not guess, do not fake, do not silently stall.
