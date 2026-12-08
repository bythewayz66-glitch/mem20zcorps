# v1.8.0 source extracts (NOT shipped, NOT in git)

Original Sketchfab downloads for the v1.8.0 guns + arms. The original zips
are kept in `~/workspace/browser_downloads/sess-1744255496/`. The shipped
GLBs built from these live in `models/` (gun-winchester, gun-sniper,
gun-ak47, arms-rafferty, arms-djmaesen) and ARE committed.

This directory is excluded from the APK (`export_presets.cfg`
exclude_filter) and from git (187 MB of source FBX/textures) — the repo
holds the shipped GLBs, this folder is the re-buildable source.

## Sources (all CC-BY, free download)

- Winchester rifle by mezuna — https://sketchfab.com/3d-models/winchester-the-rifle-free-lowpoly-717f82d0e20c4ee0ac299b58176e3fa0
  `winchester/source/Winchester.fbx` + 4 textures (downscaled 4096x2048 -> 2048x1024)
- M170 Sniper Rifle by Bl4ckGh0st — https://sketchfab.com/3d-models/m170-sniper-rifle-fcb26d1ed0384360bd42f3e584bdfaab
  `m170/source/M170RifleModel.fbx` + 18 textures (downscaled 4096x4096 -> 2048; maps embedded in the GLB at 1024)
- AK-47 by azoz@toji — https://sketchfab.com/3d-models/ak-47-assault-rifle-game-ready-asset-02bb700a21f6416bb1f011b9f171cc44
  `ak47/source/ComfyUI_00024.glb` (44 MB original, embedded 5328x5328 base texture resized to 2048 in `ak47-2k.glb`)
- Animated FPS Arms by Matt Rafferty — https://sketchfab.com/3d-models/animation-fps-arms-for-games-c29feda751284a32b575486f53c49180
  `arms-rafferty/source/TestArms Bake.fbx` (animations: deploy 0-5s, idle 5-11s, walk 23.5-25.5s, grab 26-28.33s of "Take 001")
- First Person Arms by DJMaesen — https://sketchfab.com/3d-models/first-person-arms-e3c42c05b22944e5839deb8e003f0987
  `arms-djmaesen/source/fpsarms.fbx` (rigged, effectively static: one 1s clip, 0 tracks)

## How the shipped GLBs were built

- Guns: kiln FBX import (rigid guns only — kiln's FBX path writes garbage
  node TRS and lists mesh nodes twice in parent children lists; both were
  fixed in post-processing), normalised to length along Z, muzzle at -Z,
  true-metre scale, textures wired by material name.
- Arms: Godot 4.7.2 native FBX import (kiln loses skinned-vertex data and
  animations) + GLTFDocument export to GLB, unreferenced texture bufferViews
  stripped, DJMaesen images downscaled to 1024.
- Sketchfab rule (Jesse, Dec 8 2026): for FUTURE downloads take the converted
  glTF copy at 1K/2K textures, not Original — Originals are FBX plus giant
  textures (the M170 zip was 510 MB).
