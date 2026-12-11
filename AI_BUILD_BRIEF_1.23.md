# AI BUILD BRIEF — ZCorpse v1.23.0: VRAM texture compression for mobile

## Goal
Shrink the APK without touching a single polygon or changing any gameplay.
The game is 509 MB and only ~20 minutes in, with police-station, store, and
event levels still to build — and the build machine's scratch space is 512 MB,
so the export itself is about to become impossible. The size problem is
textures, not models: flip on VRAM texture compression for the Android export
and measure the result. Nothing else changes.

## Starting point
- Start from latest `main` (v1.22.0, versionCode 25). Work on `main` directly,
  one build, then push.
- Bump `export_presets.cfg` to versionName **1.23.0**, versionCode **26**.
  (`version/code`, `version/name`. Version bumps live in `export_presets.cfg`
  only — never in `project.godot`.)

## The problem (verified, read it before you change it)
- `export_presets.cfg` has `vram_texture_compression/for_mobile=false`
  (desktop is `true`). Every texture ships lossless: all 559 swap textures
  import with `compress/mode=0` (Lossless).
- The imported cache is 1.1 GB: **881 MB of textures** (1318 `.ctex` files)
  vs **161 MB of meshes** (296 `.scn` files). Textures are the APK.
- Playto's verified 1.22.0 export: **509,452,602 bytes**, 1731 entries,
  `aapt2` code 25 / 1.22.0. That is the baseline — beat it, and prove it.
- The export runs on a 512 MB tmpfs (`/tmp`); Godot writes the ~500 MB temp
  unaligned APK there and ignores `TMPDIR`. The 1.22 export nearly failed
  (446 MB free before scratch was cleared; needs ~480 MB). If the APK grows
  past ~500 MB, export fails outright. Check `/tmp` free space and delete
  stale `/tmp/tmpexport-*.apk` files before you export.

## What to build
- **Flip one setting:** in `export_presets.cfg`, set
  `vram_texture_compression/for_mobile=true`. The exporter recompresses
  textures for mobile (ETC2/ASTC) at export time. Do NOT hand-edit any of
  the 559 `.import` files — the preset flag is the whole change.
- **Measure, don't guess:** export the APK and record its exact byte size
  and `aapt2 dump badging` output next to the 1.22.0 baseline
  (509,452,602 bytes). If the size does not drop materially, report the
  numbers honestly and stop — do not go hand-editing import files to force
  it; that is a separate investigation.
- **Nothing else changes:** no geometry changes, no texture swaps, no model
  swaps, no gameplay, no prompts, no tests changed. Desktop behaviour
  unchanged.
- **Scope — do NOT:** remove any models (the unused-model audit is a
  separate job), build content packs, change any texture or model, touch
  dialogue/barks, car, tower, powers, or balance.

## Tests (must all pass, 0 failed)
- No new tests: there is no gameplay change. Run the FULL suite (19 suites
  at v1.22.0) with
  `timeout 180 <godot> --headless --path . --script res://tests/<name>_test.gd`
  for every suite. All 0 failed. Record per-suite counts in the report.
- If flipping the preset triggers a texture re-import that errors on any
  file, record the exact error in the report and stop — do not delete or
  substitute the texture.

## Export + verify (you build AND export the APK yourself)
- Reassemble the export templates from the repo's `export-templates/`
  (split 50MB pieces — follow `export-templates/README.md`, then
  `sha256sum -c SHA256SUMS.txt`) into your Godot export-templates dir, run
  the export with `tools/run_zcorpse_export.py` (read it first for its env
  vars: `GODOT_BIN`, `JAVA_HOME`, `ANDROID_SDK_ROOT`, `ZCORPSE_OUT_APK`),
  and verify the APK yourself with `aapt2 dump badging` (versionCode 25→26,
  versionName 1.23.0, byte size). Record the exact commands and their output
  in the report, including the before/after size comparison.
- Do NOT fake an APK. If the export fails, write
  `docs/handoff/texture-compression-BLOCKED.md` instead of the report, with
  the exact failure, and stop.

## Done means
1. `vram_texture_compression/for_mobile=true` in `export_presets.cfg`;
   nothing else in the game changed.
2. All 19 suites pass, 0 failed.
3. Version bumped (`export_presets.cfg`); APK exported by you and
   `aapt2`-verified (versionCode, versionName, byte size) with the size
   comparison against the 509,452,602-byte baseline; Playto re-verifies
   after you push.
4. Committed and pushed to `origin/main`.
5. Handoff report at `docs/handoff/texture-compression-report.md`: what
   changed, the before/after APK sizes with the exact `aapt2` output, the
   per-suite test counts, and anything not done. If stuck,
   `docs/handoff/texture-compression-BLOCKED.md`.

## Rules
- Read the code before you change it. Never guess a function name or a file path.
- No stubs, no fakes, no placeholders. No removing features.
- If a listed file is missing in your clone, stop and write BLOCKED. Never
  re-download, substitute, or fake a model.
- When done, tell Jesse only: "Build pushed — tell Playto to verify."
  If blocked: "Build blocked — the report is in the repo, tell Playto to look."
