# APK size reduction suggestions (read-only report for Playto)

## Context / baseline
- v1.22.0 baseline (Playto-verified, per brief): **509,452,602 bytes** (versionCode 25, v1.22.0).
- v1.23.0 export after flipping `vram_texture_compression/for_mobile=true` in `export_presets.cfg`: **509,448,506 bytes** (versionCode 26, v1.23.0) — **no material change** (-4,096 bytes vs baseline).
- `aapt2 dump badging` (v1.23.0): `package: name='com.zcorpse.app' versionCode='26' versionName='1.23.0' ... sdkVersion:'24' targetSdkVersion:'36'`
- From v1.23 brief context: imported cache ~1.1 GB = ~881 MB textures (1318 `.ctex`) vs ~161 MB meshes (296 `.scn`); 559 swap textures import with `compress/mode=0` (Lossless).
- Export preset: `export_filter="all_resources"`, but `exclude_filter` already excludes `models/new-guns/*` and `models/swap_src/*`.

## Suggestions (highest impact first)

### 1) Make VRAM compression actually apply (likely biggest win)
- The preset toggle was flipped (`vram_texture_compression/for_mobile=true`) and ETC2/ASTC formats are enabled in `export_presets.cfg`, but APK size did not move.
- Likely cause: textures are imported as Lossless (`compress/mode=0` in `.import` files). In Godot 4, mobile VRAM compression is typically applied to textures imported as VRAM Compressed (export converts them to ETC2/ASTC). A preset flag alone may not convert already-lossless imports.
- Suggested next step (measured, safe): run a controlled reimport for mobile VRAM-compressed textures (small subset first), export, compare APK size/visuals. Do not hand-edit hundreds of `.import` files blindly.

### 2) Audit and exclude unused shipped resources
- `export_filter="all_resources"` can pack resources that are not actually used at runtime.
- `models/swap_src/*` and `models/new-guns/*` are already excluded (good). Remaining risk: unused GLBs/textures inside shipped folders like `models/swap/`.
- Suggested next step: build a referenced-vs-on-disk asset report (GLBs/textures referenced by scenes/scripts vs present in repo), then exclude/remove only confirmed-unused assets with a test/export check.

### 3) Downscale large textures for mobile
- Textures dominate size (~881 MB in import cache per brief). Many 2K textures can become 1K/512 for mobile with major savings.
- Suggested next step: prioritize largest textures first, downscale selectively, verify in-game visuals on target devices.

### 4) Packaging/delivery changes (bigger pipeline change)
- Android App Bundle (AAB) / split delivery can reduce delivered size, but requires Play/release pipeline changes (not just an export preset tweak).

## Recommended order
1. Prove VRAM-compressed import path on a small sample and measure APK delta.
2. Unused-asset audit/prune (safe, measurable).
3. Targeted texture downscale.
4. Consider AAB/split delivery if packaging pipeline allows.

## Notes
- No code/assets changed by this report; this is a read-only analysis/suggestion document.
- The v1.23.0 build itself only flipped `vram_texture_compression/for_mobile` and bumped version (per brief).
