# AI BUILD BRIEF — ZCorpse Drivable Car → v1.21.0, versionCode 24

> **Who this is for:** another AI agent. Jesse (the founder) is handing you this
> build because Playto's own builders kept getting flagged. You build it, you push
> it, you hand it back to Playto — **read the whole file before touching anything.**
>
> **What this is:** ZCorpse, a Godot 4.7.2 3D zombie survival game set in the real town
> of La Jara, Colorado. Repo: `https://github.com/bythewayz66-glitch/mem20zcorps`
> (local checkout: `~/workspace/zcorpse`). Branch: `main`.
>
> **Current state (verified Dec 10, 2026):** v1.19.0, versionCode 22, commit `a9289d5`,
> on `main` and `origin/main`. 18 headless test suites, 784 checks, 0 failed.
> Shipped: free-roam real La Jara town (49 buildings, 18 streets), tower Floors 1–5
> + roof boss OpenClaw (tower complete, 180 zombies + OpenClaw), Gorethax boss,
> weapons, ambient NPCs/vehicles, cop behaviour, day/night, race track
> (representative lot + drivable course, driving locked), Floor 4 decor (real
> leather chairs + Victorian paintings).
> **v1.20.0 (model-swap pass) is the build before this one** — its brief is
> `AI_BUILD_BRIEF.md` in this repo (Sanremo '70 detailed parked showpiece at the
> Track Lot + other fitting models). **This build is v1.21.0 and it builds ON
> 1.20:** start from latest `main`; if 1.20 has landed, reuse its placed Sanremo;
> if it has not landed yet, normalise the Sanremo yourself from the source GLB
> (Section 1). Do NOT redo 1.20's placements — the swap pass is the other brief's
> job, not yours.

## 1. The build: enable driving → v1.21.0, versionCode 24

**Design (decided by Jesse, Dec 8–10, 2026):** enable driving. Arcade handling
with a Saints Row 2 feel — **NOT simulation**. The drivable car is the Sanremo
'70 detailed, Jesse's pick Dec 8, 2026.

- **Where you drive:** the race track's drivable course, `Levels.TRACK_INDEX = 10`,
  "La Jara Race Track", half-extent 60.0. The course already exists — start/finish,
  straights, curves, chicane, bridge, slope, checkpoint arch, go-kart gantry prop,
  tyre stacks, bollard cones, entry/exit signage, boundary walls, lights. Your job
  is to make the car drivable on it, not to rebuild the course.
- **The locked state you are replacing:** the track entry prompt currently says
  `RACE TRACK — ENTER [E] (DRIVING LOCKED)` and the exit prompt says
  `LEAVE TRACK [E] (DRIVING ARRIVES WITH CAR BUILD)`. Update both prompts to match
  what ships — entering the track with the car available lets the player drive.
- **The car:** Sanremo '70 detailed GLB — "Sanremo '70 - Low poly model" by Daniel
  Zhabotinsky, CC Attribution, 7,157,500 bytes, 26 meshes, 81 nodes, 16 images,
  13.6k tris, four separate wheel stocks + steering wheel. Source (committed in
  `models/swap_src/`):
  `browser-download-20261208T221445.601495596Z-3-sanremo_70_-_low_poly_model.glb`.
  It has NO `KHR_mesh_quantization` — it imports directly. Reuse 1.20's normalised
  copy in `models/swap/` if it is there; otherwise normalise it yourself with
  `tools/normalize_models.py` (real-world metres, feet on the ground, consistent
  facing; check the source's real size in the report before choosing a scale —
  the track go-kart props were wrongly set to 0.01 and came out 1 cm tall).
- **Driving:** enter/exit the car, drive the course, arcade handling
  (acceleration / braking / steering, collision with boundary walls and track
  props). Follow the existing vehicle / NPC movement patterns in the code — read
  them first; do not invent a physics engine. Pick sensible controls following the
  existing input patterns (F is fireball, G is glide — do not reuse those keys)
  and record the exact controls in your handoff report. HUD prompt for enter/exit.
- **NOT in this build — do not build these:**
  - Free-roam town driving. Driving is on the track course only in this build.
  - Carjacking (steal cars by running in front to stop them). Jesse approved it,
    but only AFTER driving exists — it is the next build, not this one.
  - The track driving tutorial. It is owed after the car skill — not this build.
  - Cop cars stay ambient/parked. Police cars are never player-drivable.
  - No tower, powers, dialogue, or swap-pass changes.

**Code touchpoints (mirror the track build — read the files first):**

- `game.gd`: car enter/exit, driving state, the track prompts. Resolve the level
  before building the arena (a Floor 2 bug was exactly this ordering).
- `levels.gd`: add a driving flag for the track level if the code needs one,
  following the existing level-entry pattern. Do not renumber levels.
- `tests/`: add `tests/car_test.gd` following `tests/track_test.gd`. Cover: the
  car spawns on the track, the player can enter and exit it, driving moves the
  car, boundary walls and track props stop it, the track prompts no longer say
  DRIVING LOCKED, driving stays off outside the track. Run ALL suites headless
  with 0 failed (18 suites, 784 checks at v1.19.0, plus 1.20's extended swap /
  track coverage, plus your new car suite).
- `export_presets.cfg`: bump to versionName **1.21.0**, versionCode **24**.
- **Credit:** record the full Sanremo credit line in your handoff report
  (author, licence, Sketchfab URL) if 1.20 has not already recorded it — Playto
  adds credits to the spec. Do not edit the spec yourself; it lives outside
  this repo.

**Models:** every model this brief lists is committed in this repo under
`models/swap_src/` — clone the repo and you have them. Do NOT look in
`~/workspace/browser_downloads/`; those are Playto's local copies, not the
source of truth. Local-only files are how agents fall out of sync.

**What came before (read the old reports before you start):**
`docs/handoff/floor3-BLOCKED.md`, `docs/handoff/floor4-BLOCKED.md`,
`docs/handoff/track-BLOCKED.md`, `docs/handoff/floor5-report.md`,
`docs/handoff/roof-report.md`, `docs/handoff/swap-report.md` (if it exists —
the 1.20 build). Floors 1–4, the track, Floor 5, the roof, and the swap pass are
the reference implementations; read them first.

---

## 2. Rules that are not negotiable (Jesse's rules)

- **No removing features and no faking them.** No stubs, no placeholders, no
  invented models, no "TODO" left in shipped code. Completion is the only
  acceptable result. If a model does not exist on disk, say so in your report —
  never fake one.
- **Verify, don't guess.** Read the file before you change it. The track build
  is the reference implementation for this brief — read the track sections of
  `game.gd`, `levels.gd`, and `tests/track_test.gd` before writing a line.
- **Never local-only.** Every finished build is committed AND pushed to
  `origin/main` in the same session. If a push conflicts, pull, rebase, re-run
  the tests, and push again — never force-push.
- **Do not hand-edit `town_real.gd`.** It is generated from OSM
  (`town-map/lajara-osm.xml` via `town-map/gen_town.py`).
- **Do not renumber versions.** v1.10.0 was once renumbered from a briefly shipped
  v2.0.0 — never again. Version bumps are in `export_presets.cfg`
  (`version/code`, `version/name`).
- **Do not touch anything outside this build.** No drivable anything outside the
  track course, no carjacking, no tutorial, no police-car driving, no balance
  changes to shipped floors, no tower changes, no dialogue changes, no swap-pass
  changes. The Sanremo is drivable on the track in this build — nothing more.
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
- **Import note (learned Dec 10, 2026):** new GLBs need a Godot import pass
  before `load()` can instantiate them — run
  `timeout 180 <godot> --headless --path <your checkout> --import` after adding
  models, or the game will load nulls.
- Export APK: **you build AND export the APK yourself** (Jesse's direction,
  Dec 10, 2026). Reassemble the export templates from the repo's
  `export-templates/` (split 50MB pieces — follow `export-templates/README.md`,
  then `sha256sum -c SHA256SUMS.txt`) into your Godot export-templates dir,
  run the export with `tools/run_zcorpse_export.py` (read it first for its env
  vars: `GODOT_BIN`, `JAVA_HOME`, `ANDROID_SDK_ROOT`, `ZCORPSE_OUT_APK`), and
  verify the APK yourself with `aapt2 dump badging` (versionCode, versionName,
  byte size). Playto independently re-verifies the APK after you push — only her
  verification counts as done — but you do not wait on her to export.
  Do NOT fake an APK.
- Existing suites to keep green (18 suites, 784 checks at v1.19.0, 0 failed):
  ambient, boss, fence, floor2, floor3, floor4, floor5, gun, realmap, roam,
  roof, shack_car, swap, tire, token, tower, track, zombie — plus 1.20's
  extended swap / track coverage, plus your new car suite.

**A build is done only when ALL of these are true:**

1. Code + normalised models are in the repo; `models/swap/_report.json` updated
   if you normalised anything.
2. Its new test suite exists and **every suite runs headless with 0 failed**
   (old suites included — no regressions).
3. Version bumped (`export_presets.cfg`); APK exported by you and `aapt2`-verified
   (versionCode, versionName, byte size); Playto re-verifies after you push.
4. Committed and pushed to `origin/main`.
5. Handoff report written and pushed (Section 4).

## 4. Passing it back to Playto (the handoff — do not skip this)

Playto is Jesse's Chief of Staff. She independently verifies every build before
Jesse is told it is done. **Your job is to make her verification easy, not to
tell Jesse it is done yourself.**

After the build:

1. Write a report file in the repo at `docs/handoff/car-report.md`.
   Commit and push it with the build.
2. The report must contain:
   - Build name, version + versionCode, **commit hash** (full, from `git rev-parse HEAD`).
   - What was built: the driving controls (exact keys), the handling feel, the
     track prompt changes, where the car spawns, and what the car is (source file).
   - Test results: every suite name + check count, **0 failed**, and the exact
     commands you ran.
   - APK verification: `aapt2` output values (versionCode, versionName, byte size).
   - What was NOT done / known gaps / deviations from this brief — especially
     carjacking, the tutorial, and town driving, which are explicitly out of
     scope. No surprises.
   - Exact files changed (`git show --stat HEAD` output is fine).
3. Then tell Jesse, in one sentence: **"Build pushed — tell Playto to verify."**
   Do not tell him the build is done, working, or ready. Playto pulls
   `origin/main`, re-runs every test suite headless, re-verifies the APK with
   `aapt2`, and only then reports to Jesse. **Only Playto's verification counts
   as done.**

If you get stuck:

1. Write `docs/handoff/car-BLOCKED.md` in the repo stating what blocked you,
   what you tried, and what you need (e.g. a missing file, a decision). Commit
   and push it.
2. Tell Jesse: **"Build blocked — the report is in the repo, tell Playto to look."**
3. Stop. Do not guess, do not fake, do not silently stall.
