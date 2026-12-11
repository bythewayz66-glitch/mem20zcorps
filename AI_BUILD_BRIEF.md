# AI BUILD BRIEF — ZCorpse Model-Swap Pass → v1.20.0, versionCode 23

> **Who this is for:** another AI agent. Jesse (the founder) is handing you this
> build because Playto's own builders kept getting flagged. You build it, you push
> it, you hand it back to Playto — **read the whole file before touching anything.**
>
> **What this is:** ZCorpse, a Godot 4.7.2 3D zombie survival game set in the real town
> of La Jara, Colorado. Repo: `https://github.com/bythewayz66-glitch/mem20zcorps`
> (local checkout: `~/workspace/zcorpse`). Branch: `main`.
>
> **Current state (verified Dec 10, 2026):** v1.19.0, versionCode 22, commit `a9289d5`,
> on `main` and `origin/main`, working tree clean. 18 headless test suites, 784 checks,
> 0 failed. APK 500,617,885 bytes, signed, apksigner OK. Shipped: free-roam real La Jara
> town (49 buildings, 18 streets), tower Floors 1–5 + roof boss OpenClaw (tower
> complete, 180 zombies + OpenClaw), Gorethax boss, weapons, ambient NPCs/vehicles,
> cop behaviour, day/night, race track (representative lot + drivable course, driving
> locked), Floor 4 decor (real leather chairs + Victorian paintings).
> **NOT built yet:** the model-swap pass and the drivable car. This file is about
> the swap pass ONLY. The drivable car comes **after** this build.

## 1. The build: model-swap pass → v1.20.0, versionCode 23

**Design (Jesse's order, Dec 8–10, 2026):** swap in the downloaded models that fit
now, with Jesse's picked car as the parked showpiece. Place sensibly. Report what
went in, what did not, and why.

### The showpiece — Sanremo '70 detailed, parked at the Track Lot

- **File (committed in `models/swap_src/`):**
  `browser-download-20261208T221445.601495596Z-3-sanremo_70_-_low_poly_model.glb`
  — "Sanremo '70 - Low poly model" by Daniel Zhabotinsky, CC Attribution,
  7,157,500 bytes, 26 meshes, 81 nodes, 16 images, 13.6k tris, detailed version,
  four separate wheel stocks + steering wheel. Jesse picked this one Dec 8, 2026
  over the stock-cars pack and the Sanremo retro. It has NO `KHR_mesh_quantization`
  (extensions are `KHR_materials_specular`, `KHR_texture_transform`,
  `KHR_materials_clearcoat`) — it imports directly.
- **Placement:** parked showpiece at the Track Lot `(110, 0, 60)` — the
  representative track area in the free-roam town. Position it sensibly: clear of
  the track-entry prompt, the checkpoint arch, the grandstand, the pit garage, the
  control tower, and the tyre stacks / cones / flag posts already there. It is a
  **static parked prop** — no vehicle code, no driving physics, no car-selection,
  no interaction prompt to drive it. Driving stays locked until the car build.
- **Credit:** record the full credit line in your handoff report (author, licence,
  Sketchfab URL) — Playto adds it to the spec credits. Do not edit the spec
  yourself; it lives outside this repo.

### The rest of the pass — audit, then swap what fits

- **Audit first:** compare `models/swap_src/` (the committed source inventory)
  against `models/swap/_report.json` (142 entries — what is already normalised
  and placed) and the placements in `game.gd` / `town_real.gd`. Pick the models
  that fit **now** and are not yet in the game: static props, parked vehicles,
  and buildings not yet placed. Place each one sensibly where it belongs on the
  real La Jara map.
- **EXCLUDE — do not place these in this pass:**
  - Race kit / circuit / go-kart pieces (items 71–95) — they wait for their own
    builds; the track props already placed stay as they are.
  - Monster / Floor 5 lair decor — already placed in the tower.
  - Hospital hall by Katydid — a commenter alleged Silent Hill origin; that
    allegation is unverified, so the hall stays out.
  - MrOne Neighbourhood Police Station (CC BY-NC) — must be swapped before
    commercial sale; do not place it.
  - `hospital_props` and `subway_counter` (Sketchfab Standard, licence unverified
    for commercial use) — do not place them.
  - Anything whose licence you cannot verify as shippable from its source page
    or the spec credits — leave it out and say why in your report.
- **Report what did NOT go in and why** — every audited model that stays out gets
  one line in your handoff report with the reason (already placed, wrong build,
  licence, doesn't fit, or other). No silent omissions.

**Normalisation (read `tools/normalize_models.py` first — the Floor 3 / Floor 4 /
track normalisations are the reference):** real-world metres, feet on the ground,
common facing direction. Place normalised GLBs in `models/swap/` and update
`models/swap/_report.json` following the existing entries.
**Scale note (learned Dec 8, 2026):** check each source's real size in the report
before choosing a scale — the track go-kart props were wrongly set to 0.01 and came
out 1 cm tall; their sources were already in metres, so 1.0 was correct. Do not
assume a scale; measure.
**Import note (learned Dec 10, 2026):** new GLBs need a Godot import pass before
`load()` can instantiate them — run
`timeout 180 <godot> --headless --path <your checkout> --import` after adding
models, or the game will load nulls. The 10 original `KHR_mesh_quantization` GLBs
(items 56–59, 90–95) were removed from the repo Dec 10, 2026 because Godot 4.7.2
can never import them; their dequantized copies under `models/swap_src/` are the
real sources. Do not re-add the originals.

**Code touchpoints (mirror the track-props placement — read the files first):**

- `game.gd`: place the showpiece and the swapped models following the existing
  track-props / building-swap placement pattern. Do not add any vehicle, driving,
  or car-selection code paths. Do not touch tower floors, powers, dialogue, or
  anything outside this pass.
- `tests/`: extend `tests/swap_test.gd` following its existing patterns, and
  `tests/track_test.gd` for the showpiece. Cover: Sanremo showpiece present at
  the Track Lot, parked (no driving code paths touch it), each newly placed model
  present with its footprint fitting its lot, and no regressions. Run ALL 18
  suites headless with 0 failed.
- `export_presets.cfg`: bump to versionName **1.20.0**, versionCode **23**.

**Models:** every model this brief lists is committed in this repo under
`models/swap_src/` — clone the repo and you have them. Do NOT look in
`~/workspace/browser_downloads/`; those are Playto's local copies, not the
source of truth. Local-only files are how agents fall out of sync.

**What came before (read the old reports before you start):**
`docs/handoff/floor3-BLOCKED.md`, `docs/handoff/floor4-BLOCKED.md`,
`docs/handoff/track-BLOCKED.md`, `docs/handoff/floor5-report.md`,
`docs/handoff/roof-report.md` — the pattern for every build in this file.
Floors 1–4, the track, Floor 5, and the roof are the reference implementations;
read them first.

---

## 2. Rules that are not negotiable (Jesse's rules)

- **No removing features and no faking them.** No stubs, no placeholders, no
  invented models, no "TODO" left in shipped code. Completion is the only
  acceptable result. If a model does not exist on disk, say so in your report —
  never fake one.
- **Verify, don't guess.** Read the file before you change it. The track build
  is the reference implementation for placement in this brief — read the
  track sections of `game.gd`, `tools/normalize_models.py`, and
  `tests/track_test.gd` before writing a line.
- **Never local-only.** Every finished build is committed AND pushed to
  `origin/main` in the same session. If a push conflicts, pull, rebase, re-run
  the tests, and push again — never force-push.
- **Do not hand-edit `town_real.gd`.** It is generated from OSM
  (`town-map/lajara-osm.xml` via `town-map/gen_town.py`).
- **Do not renumber versions.** v1.10.0 was once renumbered from a briefly shipped
  v2.0.0 — never again. Version bumps are in `export_presets.cfg`
  (`version/code`, `version/name`).
- **Do not touch anything outside this build.** No drivable car (that is the
  NEXT build after this pass), no police-car driving, no balance changes to
  shipped floors, no tower changes, no dialogue changes. Police cars stay
  ambient/parked. The Sanremo is a parked prop in this build — nothing more.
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
  roof, shack_car, swap, tire, token, tower, track, zombie — plus your
  extended swap / track coverage.

**A build is done only when ALL of these are true:**

1. Code + normalised models are in the repo; `models/swap/_report.json` updated.
2. Its extended test suites exist and **every suite runs headless with 0 failed**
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

1. Write a report file in the repo at `docs/handoff/swap-report.md`.
   Commit and push it with the build.
2. The report must contain:
   - Build name, version + versionCode, **commit hash** (full, from `git rev-parse HEAD`).
   - What went in: every model placed, which source file each came from, where
     it was placed, and its measured size.
   - What did NOT go in and why — one line per audited model left out.
   - The Sanremo showpiece: exact position, and confirmation it is parked only
     (no driving code paths).
   - Test results: every suite name + check count, **0 failed**, and the exact
     commands you ran.
   - Full credit lines for every newly placed model (author, licence, URL) so
     Playto can add them to the spec credits.
   - What was NOT done / known gaps / deviations from this brief. No surprises.
   - Exact files changed (`git show --stat HEAD` output is fine).
3. Then tell Jesse, in one sentence: **"Build pushed — tell Playto to verify."**
   Do not tell him the build is done, working, or ready. Playto pulls
   `origin/main`, re-runs every test suite headless, re-verifies the APK with
   `aapt2`, and only then reports to Jesse. **Only Playto's verification counts
   as done.**

If you get stuck:

1. Write `docs/handoff/swap-BLOCKED.md` in the repo stating what blocked you,
   what you tried, and what you need (e.g. a missing file, a decision). Commit
   and push it.
2. Tell Jesse: **"Build blocked — the report is in the repo, tell Playto to look."**
3. Stop. Do not guess, do not fake, do not silently stall.
