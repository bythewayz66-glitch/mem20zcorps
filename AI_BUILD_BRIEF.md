# AI BUILD BRIEF — ZCorpse Floor 5 (Monsters) + Roof Boss OpenClaw

> **Who this is for:** another AI agent. Jesse (the founder) is handing you these two
> builds because Playto's own builders kept getting flagged. You build them, you push
> them, you hand them back to Playto — **read the whole file before touching anything.**
>
> **What this is:** ZCorpse, a Godot 4.7.2 3D zombie survival game set in the real town
> of La Jara, Colorado. Repo: `https://github.com/bythewayz66-glitch/mem20zcorps`
> (local checkout: `~/workspace/zcorpse`). Branch: `main`.
>
> **Current state (verified Dec 8, 2026):** v1.16.0, versionCode 19, commit `b904357`,
> on `main` and `origin/main`, working tree clean. 16 headless test suites, 574 checks,
> 0 failed. APK `~/workspace/zcorpse-debug.apk`, 489,603,826 bytes, signed, apksigner OK.
> Shipped: free-roam real La Jara town (49 buildings, 18 streets), tower Floors 1–4
> (employees, execs, security guards + captain, board zombies), Gorethax boss,
> weapons, ambient NPCs/vehicles, cop behaviour, day/night, and the race track
> (representative lot + drivable course, driving locked).
> **NOT built yet:** Floor 5 (monsters) and the roof boss OpenClaw. That is what this
> file is about. Fireball unlocks on Floor 5 clear and glide is earned by killing
> OpenClaw — both are part of these builds (see below). The drivable car comes
> **after** these two builds (Jesse picked the Sanremo '70 detailed rally car;
> Playto runs the model-swap pass for it separately).
>
> **Models:** every model this brief lists is committed in this repo under
> `models/swap_src/` — clone the repo and you have them. Do NOT look in
> `~/workspace/browser_downloads/`; those are Playto's local copies, not the
> source of truth. Local-only files are how agents fall out of sync.
>
> **What came before (read the old reports before you start):**
> `docs/handoff/floor3-BLOCKED.md`, `docs/handoff/floor4-BLOCKED.md`,
> `docs/handoff/track-BLOCKED.md` — the pattern for every build in this file.
> Floors 1–4 and the track are the reference implementations; read them first.

---

## 1. The two builds, in this exact order

Do them **one at a time, in order**: Floor 5, then the roof boss. Finish, test,
export, commit, push, and write the handoff report for one build before starting
the next. Do not batch them into one commit.

### Build 4 — Tower Floor 5: Monsters → v1.17.0, versionCode 20

**Design (decided by Jesse, Dec 8, 2026):** monster floor — the tower's lair.
**20 monsters + 8 caged monsters that break out on approach.**

- Monsters are the **toughest regular zombies in the tower** — tougher than the
  Floor 4 board zombies. Lab-made, wrong, hungry.
- The 8 caged monsters are **dormant in their cages until the player approaches**
  (same mechanic as hiders: dormant until within `HIDER_RANGE`, 8.0 m — then they
  break out of the cage and attack). They are the same monster kind, not a
  separate type.
- Decor must read as a monster lair: **cages, chains, lab equipment, broken
  containment, bones, green glow.**
- Own larger arena (Floors 2–4 are 30×30 m, half 15.0 — match that scale unless
  the decor needs more; record the actual size in your report).
- Same door + fade entry as Floors 1–4. The roof door up is **locked until the
  roof ships** (prompt: "ROOF — LOCKED UNTIL ROOF SHIPS").
- First clear pays **+150 tokens** (`CLEAR_BONUS` in `tower_consts.gd`).
- **Clearing Floor 5 unlocks fireball permanently.** Fireball already exists in
  `powers.gd` (`Powers.DEFS`, F key, 2-second cooldown, AoE 80 damage, 4.5 m
  radius, implemented v1.7.0, locked until the tower is cleared) — your job is
  to wire the unlock to Floor 5 first clear, following the existing power-unlock
  pattern in the code. Read `powers.gd` first; do not re-implement fireball.

**Stats — targets derived from Jesse's stated ratios (record the actual values
you ship in your report):**

| kind | HP | speed | damage | notes |
| --- | --- | --- | --- | --- |
| board (Floor 4, shipped) | 172.5 | 1.20054 | 27 | score 225, slowest human zombie |
| **monster (target)** | ~250 | ~1.1 | ~35 | ~1.5× board HP, slow, heaviest regular hits; score above board's 225; record value |
| caged monster | same as monster | same | same | dormant in cage until player within 8.0 m, then breaks out |

**Decor — already downloaded and verified on disk (do NOT re-hunt, do NOT
Kilnz-build these):**

All in `models/swap_src/` in this repo (committed — clone and they're there).
None of these use `KHR_mesh_quantization` — they import directly.

| file | what it is |
| --- | --- |
| `browser-download-20261208T212328.000258035Z-0-skeleton_zombie.glb` | **the monster base** — "Skeleton zombie" by hallercito, CC Attribution (credit it in the spec credits), 12.5k tris, rigged, 1 animation "Take 001". Jesse picked this one Dec 8, 2026. All 20 + 8 monsters use this base. |
| `browser-download-20261208T192541.681908846Z-61-low_poly_skeleton_in_cage.glb` | skeleton in a cage (caged monsters sit in these) |
| `browser-download-20261208T192606.992119560Z-62-low-poly_stylized_bones_set__bone_prop_pack.glb` | bones set |
| `browser-download-20261208T192641.378050649Z-63-containment-cell.glb` | containment cell |
| `browser-download-20261208T192717.760929854Z-64-stasis-tube.glb` | stasis tube (lab equipment) |
| `browser-download-20261208T192803.032714395Z-65-specimen-tank.glb` | specimen tank (lab equipment) |
| `browser-download-20261208T192847.614980832Z-66-specimen-rack.glb` | specimen rack (lab equipment) |
| `browser-download-20261208T192910.139056609Z-67-bone-warrior-3a0f95.glb` | bone warrior (extra monster variant / lair statue — use as lair decor, not a separate enemy kind unless it fits the count) |

- **Chains and green glow have no model files — build them in code** the way
  Floors 1–4 build walls, frames, and windows in code. Chains: primitives
  (torus/cylinder links) hung from the ceiling and walls. Green glow: green
  point lights + emissive panels in code. **Do not fake a chain model, do not
  download one.**
- Normalise every new GLB with `tools/normalize_models.py` first (read that file
  for its usage; the track normalisation is the reference: real-world metres,
  ground origin, consistent facing). Place the normalised GLBs in `models/swap/`
  and update `models/swap/_report.json` following the existing entries.
  **Scale note (learned Dec 8, 2026):** check each source's real size in the
  report before choosing a scale — the track go-kart props were wrongly set to
  0.01 and came out 1 cm tall; their sources were already in metres, so 1.0 was
  correct. Do not assume a scale; measure.

**Code touchpoints (mirror Floor 4 exactly — read the files first):**

- `tower_consts.gd`: add a Floor 5 entry to `FLOORS` (count 20, caged 8, kind
  `"monster"`). Add `MONSTER_*` tuning consts following the `BOARD_*` pattern.
  `next_enterable_floor()` extends automatically from `FLOORS`.
- `levels.gd`: add a Floor 5 level entry following Floor 4 (index 9) — Floor 5
  is index 10... **CAREFUL: the race track already took index 10**
  (`Levels.TRACK_INDEX = 10`). Floor 5 is index **11**. Add a `TOWER_F5_INDEX`
  constant following the F1–F4 constants. Update every level-count expectation
  (the track build updated floor2/floor3/floor4/roam/tower tests for 11 levels;
  there are now 12 — update them again and keep them green).
- `game.gd`: `_tower_floor` **must be resolved BEFORE `_build_arena()`** (a Floor 2
  bug was exactly this ordering). Add a `_build_tower_floor5()` case in
  `_build_tower_floor()` following `_build_tower_floor4()`. Advance the roof-door
  lock prompt to "ROOF — LOCKED UNTIL ROOF SHIPS".
- `zombie.gd`: add a `make_monster()` following `make_board()`. The caged
  monsters use the same constructor with a dormant-until-approach flag,
  following the hider pattern.
- `powers.gd`: wire fireball's permanent unlock to Floor 5 first clear.
- `tests/`: add `tests/floor5_test.gd` following `tests/floor4_test.gd` (62 checks).
  It must cover: floor def exists, 20 + 8 spawn, monster HP above board, monster
  damage above board, caged monsters dormant until 8.0 m then active, decor GLBs
  present, roof door locked, first-clear bonus 150, fireball unlocked on clear.

### Build 5 — Roof Boss: OpenClaw → v1.18.0, versionCode 21

**Design (decided by Jesse, Dec 8, 2026):** the tower roof, final boss fight.
**OpenClaw — one boss, named by Jesse.**

- The roof is a **bounded parapet-roof arena** with a rooftop block — handled
  similar to a floor during the fight (Jesse's words: "Roof is handles similer
  to a floor during the fight afterwards you can jump off or run downt he
  stirs"). After the fight you can **jump off the roof or run down the stairs**.
- The fight opens with a **Gorethax-style cutscene: letterbox + caption card**
  — follow the Gorethax boss code pattern (read it first; the boss test suite
  is the reference for how a boss fight is structured and tested).
- **Killing OpenClaw grants glide permanently** — power #2, the second bonus
  skill (Jesse Dec 8, 2026 ~12:10 MST: "Glideing is a second bonus skill you
  get for killing openclaw"). Glide is "skillful falling" — **never flight,
  never altitude gain**, and it never makes driving pointless. Wire the grant
  to the OpenClaw kill in `powers.gd`, following the fireball-unlock pattern
  from Build 4. The roof jump-off is glide's first use.
- The roof is entered through the roof door from Floor 5, which opens once
  Floor 5 is cleared (Build 4) — your build makes the door lead somewhere.
- After the kill: an in-game prompt offering the jump-off (glide) or the stairs
  down. Both must work — the jump-off glides the player to the street, the
  stairs return to the tower.

**Stats — targets (record the actual values you ship in your report):**

| kind | HP | speed | damage | notes |
| --- | --- | --- | --- | --- |
| monster (Floor 5) | ~250 | ~1.1 | ~35 | score above board's 225 |
| **OpenClaw (target)** | ~500 | ~1.3 | ~40 | the tower's final boss — toughest single fight; clearly above any one monster; score above all regular zombies; record value |

- Boss attacks, telegraphs, and arena details are **not pre-designed** — design
  them following the Gorethax boss pattern (telegraphed attacks the player can
  dodge, phases if the pattern supports them) and **record exactly what you
  built** in your handoff report. Do not invent lore beyond "OpenClaw, the
  tower's final boss". Do not change Gorethax.

**Decor — already downloaded and verified on disk:**

| file | what it is |
| --- | --- |
| `browser-download-20261208T192057.875300835Z-53-low_poly_robot_-_rigged__animated_free.glb` | **OpenClaw's body** — Vuena low-poly robot, CC BY 4.0 (credit CC-BY in the spec credits). Rigged + animated. Use as the boss model. |

- The parapet, rooftop block, and roof floor are **architecture built in code**,
  following how Floors 1–4 build walls and rooms in code. No roof model exists
  on disk and none is needed.
- Normalise the robot GLB with `tools/normalize_models.py`, place in
  `models/swap/`, update `models/swap/_report.json`.

**Code touchpoints:**

- `tower_consts.gd`: add a roof entry (boss count 1, kind `"openclaw"`),
  `OPENCLAW_*` tuning consts. The roof is a level, not a floor — follow how
  the race track (`TRACK_INDEX`) is a level entry, not a `FLOORS` entry.
- `levels.gd`: add a roof level entry (index 12), `ROOF_INDEX` constant.
  Update level-count expectations again (13 levels total).
- `game.gd`: add the roof build + boss-fight case, the Gorethax-style cutscene
  (letterbox + caption card), the post-fight jump-off (glide) / stairs-down
  prompts, and the roof-door entry from Floor 5. Resolve the level before
  building the arena.
- `zombie.gd` (or the boss code where Gorethax lives — read it first): add
  `make_openclaw()` following the boss pattern.
- `powers.gd`: wire glide's permanent grant to the OpenClaw kill.
- `tests/`: add `tests/roof_test.gd` following `tests/floor2_test.gd`. Cover:
  roof level def exists, OpenClaw spawns (1), boss HP/damage above monster,
  cutscene triggers (letterbox + caption), glide granted on kill, glide is
  falling-only (no altitude gain), jump-off and stairs-down both work, roof
  door opens after Floor 5 clear.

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
- **Do not touch anything outside these two builds.** No drivable car (that is
  the NEXT build after these two, and Jesse picked the Sanremo '70 detailed
  rally car for it — Playto runs the model-swap pass separately), no police-car
  driving, no balance changes to shipped floors. Police cars stay ambient/parked.
  Fireball and glide are in scope ONLY as the unlock/grant wiring described in
  Builds 4 and 5 — do not redesign the powers themselves.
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
- Export APK: **Playto does the export, not you.** She has the Godot
  export templates and the Android SDK on her machine. Do NOT download
  templates, do NOT run the export, do NOT fake an APK. After your code
  and tests pass, write your handoff report, note the export as BLOCKED
  (Playto exports), and stop — she verifies the APK herself with `aapt2`
  (versionCode, versionName, size) before anyone is told the build is done.
  (The export script `tools/run_zcorpse_export.py` is Playto's; it checks
  for the templates first and fails with download instructions if they are
  missing — that path is for her machine, not yours.)
- Verify APK: `aapt2 dump badging <apk>` — find `aapt2` in your own Android
  SDK's build-tools dir (e.g. `$ANDROID_SDK_ROOT/build-tools/*/aapt2`).
  Check `versionCode`, `versionName`, and byte size match what you shipped.
- Existing suites to keep green (16 suites, 574 checks at v1.16.0, 0 failed):
  ambient, boss, fence, gun, realmap, roam, shack_car, swap, tire, token, tower,
  zombie, floor2, floor3, floor4, track — plus your new floor5 / roof suites.

**A build is done only when ALL of these are true:**

1. Code + normalised models are in the repo; `models/swap/_report.json` updated.
2. Its new test suite exists and **every suite runs headless with 0 failed**
   (old suites included — no regressions).
3. Version bumped (`export_presets.cfg`); APK exported and `aapt2`-verified
   by Playto (you do not export — see Section 3).
4. Committed and pushed to `origin/main`.
5. Handoff report written and pushed (Section 4).

## 4. Passing it back to Playto (the handoff — do not skip this)

Playto is Jesse's Chief of Staff. She independently verifies every build before
Jesse is told it is done. **Your job is to make her verification easy, not to
tell Jesse it is done yourself.**

After EACH build:

1. Write a report file in the repo at `docs/handoff/<build>-report.md`
   (e.g. `docs/handoff/floor5-report.md`, `docs/handoff/roof-report.md`).
   Commit and push it with the build.
2. The report must contain:
   - Build name, version + versionCode, **commit hash** (full, from `git rev-parse HEAD`).
   - What was built: zombie counts, stats actually shipped (HP / speed / damage /
     score per kind), arena size, decor used + which source file each came from.
   - Test results: every suite name + check count, **0 failed**, and the exact
     commands you ran.
   - APK verification: `aapt2` output values (versionCode, versionName, byte size).
   - What was NOT done / known gaps / deviations from this brief — especially
     the Floor 5 chains/green-glow approach and the OpenClaw fight design you
     chose (attacks, phases). No surprises.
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
