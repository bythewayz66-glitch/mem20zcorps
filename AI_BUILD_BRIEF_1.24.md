# AI BUILD BRIEF — ZCorpse v1.24.0: APK size fixes (VRAM import + unused audit + downscale)

## Goal
Shrink the APK for real, using the builder's own suggestions from
`docs/handoff/apk-size-report.md` (Dec 10, 2026). v1.23.0 proved the
preset flag alone does nothing; this build does the work the flag could
not: import textures as VRAM-compressed, cut confirmed-unused resources,
and downscale the largest textures. Measure after every phase — if a
phase does not shrink the APK, say so and stop that phase. Nothing else
changes. (Content packs — tower + track — are the next build, briefed in
`AI_BUILD_BRIEF_1.25.md`; do not start them here.)

## Starting point
- Start from latest `main` (v1.23.0 + size report, versionCode 26). Work on
  `main` directly, one build, then push.
- Bump `export_presets.cfg` to versionName **1.24.0**, versionCode **27**.
  (`version/code`, `version/name`. Version bumps live in `export_presets.cfg`
  only — never in `project.godot`.)

## The problem (verified, read it before you change it)
- APK baseline (Playto-verified 1.22.0): **509,452,602 bytes**.
  v1.23.0 after flipping `vram_texture_compression/for_mobile=true`:
  **509,448,506 bytes** (-4,096 — no material change).
- Why the flag did nothing (builder's report + Playto's check agree):
  textures import as Lossless (`compress/mode=0` in all 559 swap `.import`
  files). A preset flag cannot convert already-lossless imports — the
  textures must be IMPORTED as VRAM Compressed for ETC2/ASTC data to exist.
- Imported cache is 1.1 GB: **881 MB textures** (1318 `.ctex`) vs
  **161 MB meshes** (296 `.scn`). Textures are the APK.
- `models/swap/` holds 143 `.glb` files but only 42 distinct swap GLBs are
  referenced by name in `.gd`/`.tscn` — the rest may be dead weight, but
  some load dynamically by name (swap table in `town_swap.gd`), so
  "unreferenced in a grep" is NOT proof of unused. The audit must count
  dynamic loads as referenced.
- The export runs on a 512 MB tmpfs (`/tmp`); past ~500 MB the export
  itself fails. Check `/tmp` free space and delete stale
  `/tmp/tmpexport-*.apk` files before you export.

## What to build (in this order — measure after every phase)

### Phase 1 — Prove VRAM import on a sample (do this FIRST)
- Pick the 10 largest textures by `.ctex` size. For those 10 ONLY, set
  `compress/mode=2` (VRAM Compressed) in their `.import` files, re-import
  (`godot --headless --path . --import`), and export the APK.
- Record: the 10 textures' `.ctex` sizes before/after, the APK byte size
  after the sample, and `aapt2` output. Check the 10 textures still load
  headless with no import errors.
- **Gate:** if the sample does not shrink the APK materially, STOP the
  VRAM work, write the numbers in the report, and move to Phase 3 — do not
  roll out a change that does not work.

### Phase 2 — Roll out VRAM import (only if Phase 1 proves out)
- Apply `compress/mode=2` to the remaining textures with a script
  (e.g. `tools/set_vram_compression.py`, committed in the repo) — do NOT
  hand-edit hundreds of `.import` files blindly. Re-import all, export,
  record the APK size.
- Keep the preset flag `vram_texture_compression/for_mobile=true` as it is.
- Do not touch geometry, models, or gameplay. Visual check: textures must
  still load headless; Jesse playtests the visuals on his phone.

### Phase 3 — Unused-asset audit (safe, measurable)
- Build a referenced-vs-on-disk report for shipped folders
  (`models/swap/` first, then other shipped model/texture folders):
  every GLB/texture on disk vs every GLB/texture referenced by scenes,
  scripts, AND dynamic name loads (swap table, `load("res://models/...")`
  patterns, `_report.json` placements).
- Exclude/remove ONLY assets confirmed unused by that report. Record the
  full audit list (kept vs removed, with the reference that proves each
  kept one) in the report. Never remove a file on a guess.
- `models/swap_src/` and `models/new-guns/` are already excluded from the
  export — do not touch that.

### Phase 4 — Targeted texture downscale (largest first)
- From the Phase 3 data, take the largest remaining textures and
  downscale selectively (2K → 1K first; 512 only where the texture is
  distant/background). Record per-texture before/after sizes.
- Do NOT downscale hero/close-up textures (Sanremo, boss, player-facing
  props) without noting it in the report. Originals stay recoverable in
  git history — the downscale is a committed change, not a deletion.
- Headless load check after every downscaled texture; Jesse playtests
  visuals.

## Tests (must all pass, 0 failed)
- Run the FULL suite (19 suites at v1.23.0) with
  `timeout 180 <godot> --headless --path . --script res://tests/<name>_test.gd`
  for every suite, AFTER the final phase. All 0 failed. Record per-suite
  counts in the report.
- New checks: the 10 sample textures import as VRAM (record `.ctex`
  before/after); every downscaled texture loads headless; no removed
  asset is referenced anywhere (grep the audit list against the repo).

## Export + verify (you build AND export the APK yourself)
- Reassemble the export templates from the repo's `export-templates/`
  (split 50MB pieces — follow `export-templates/README.md`, then
  `sha256sum -c SHA256SUMS.txt`) into your Godot export-templates dir, run
  the export with `tools/run_zcorpse_export.py` (read it first for its env
  vars: `GODOT_BIN`, `JAVA_HOME`, `ANDROID_SDK_ROOT`, `ZCORPSE_OUT_APK`),
  and verify the APK yourself with `aapt2 dump badging` (versionCode 26→27,
  versionName 1.24.0, byte size).
- Export and record the APK size AFTER EACH PHASE (sample, rollout, audit,
  downscale) — the per-phase numbers are the point of this build. If any
  phase's export fails, write `docs/handoff/size-fixes-BLOCKED.md` with the
  exact failure and stop.
- Do NOT fake an APK. If the export fails, write BLOCKED, not a report.

## Done means
1. Phase 1 sample measured honestly; rollout only if it proves out.
2. Unused assets cut only where the audit proves them unused, with the
   audit list in the report.
3. Largest textures downscaled selectively, per-texture sizes recorded.
4. APK is smaller than the 509,452,602-byte baseline, with the per-phase
   sizes recorded; if it is not smaller, the report says so plainly.
5. All 19 suites pass, 0 failed.
6. Version bumped (`export_presets.cfg`); APK exported by you and
   `aapt2`-verified; Playto re-verifies after you push.
7. Committed and pushed to `origin/main`.
8. Handoff report at `docs/handoff/size-fixes-report.md`: per-phase APK
   sizes with exact `aapt2` output, the sample `.ctex` before/after, the
   audit list (kept vs removed), the downscale list, per-suite test
   counts, and anything not done. If stuck,
   `docs/handoff/size-fixes-BLOCKED.md`.

## Rules
- Read the code before you change it. Never guess a function name or a file path.
- No stubs, no fakes, no placeholders. No removing features.
- If a listed file is missing in your clone, stop and write BLOCKED. Never
  re-download, substitute, or fake a model.
- When done, tell Jesse only: "Build pushed — tell Playto to verify."
  If blocked: "Build blocked — the report is in the repo, tell Playto to look."
