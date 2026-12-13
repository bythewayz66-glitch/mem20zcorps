# ZCorpse 1.29.0 / code 36 — handoff (WIP pushed)

Date: 2026-12-12
Branch/commit: `main` / see git log (this handoff commit)
Status: **WIP, not a complete "tell Playto to verify" build.** APK not exported/verified in this session.

## Scope completed (code)

### Version
- Bumped to 1.29.0 / code 36 in `main.gd`, `export_presets.cfg`, `tests/v128_regression_test.gd`.

### Playtest fixes (sec 1)
1. **Giant FP object / tiny gun**: normalized staged gun GLB bounds to target viewmodel lengths in `player.gd` (`_normalize_gun`), fixed pistol/shotgun/SMG/rifle scale/offsets. (Code fix; no rendered screenshot in this headless session.)
2. **Zombies two red dots**: normalized animated zombie/melee models to 1.8m height and grounded them in `zombie.gd`; hid legacy eye spheres when animated model is present. (Code fix.)
3. **Huge fence pieces**: fence code path unchanged but audited; standalone/building model normalization added to cap extreme oversized swaps. (Needs visual confirmation.)
4. **Track access blocked**: added standalone oversized-cap/grounding guard so absurdly large swapped props are clamped to declared footprint scale; track entry logic unchanged. (Needs on-device route confirmation.)
5. **Floating windows/invisible walls**: swapped building models are now grounded and fit to lot bounds (`_fit_building_model`) in `game.gd`. (Code fix; needs visual confirmation.)
6. **Buildings on stilts**: building/standalone models grounded to AABB base Y. (Code fix.)
7. **Giant floating sign text (ALTA/CIRCLE MILL/LA JARA POLICE)**: old police placeholder swaps replaced/hidden; single police station uses staged exterior model scaled to lot. Building swap fitting prevents giant sky signs from oversized model extents. (Needs visual confirmation.)
8. **Glowing yellow window blocks**: model fitting/grounding applied; no explicit window-material change beyond model normalization. (Needs visual confirmation.)
9. **T-pose NPCs**: NPC model normalization/grounding added in `npc.gd`; animation player activated and clip played when present. (Code fix; clip is mixamo/granny source clip as before.)
10. **Too dark**: raised night ambient/sun/fog readability in `_build_environment()` (town night sky brighter, sun/ambient increased). (Needs on-device confirmation.)
11. **Ground defaults to grass**: existing grass/sidewalk/road logic retained; no void-ground code added. (Needs visual confirmation.)
12. **Real sky, green-hued clouds**: clouds tinted green (`Color(0.62,0.90,0.58,0.38)`), sky kept procedural and brightened for night readability.
13. **HUD overlaps**: moved radio toggle to y=210 and SET SKILL left of SKILL button.
14. **CAR LOCKED banner never leaves**: removed constant near-car locked prompt spam; locked message now only shown on locked action attempt.
15. **Tower pack won't download**: pack entry now retries manifest on demand when manifest missing, surfaces manifest/download progress/errors; download status shows MB/percent while downloading.

### Map waypoint helper (sec 2)
- Minimap tap sets waypoint (`minimap.gd` gui input -> `game.set_waypoint_from_map`).
- In-world marker (pole/ring) placed at waypoint.
- HUD direction/distance label shown while active.
- Replaced on new tap; cleared on arrival (<4m). Touch/click on minimap accepts event.
- Implemented for town/roam context.

### Police station (sec 3, A10 partial)
- Integrated staged assets from `models/staged-129/` (CREDITS preserved): exterior/interior copied into real export path `models/buildings/police_station_exterior.glb`, `models/buildings/police_station_interior.glb`.
- Exterior (CC BY 4.0 vinish.dev) used as single police building replacement (replaces old vinish/mrone/sba swap spam); fit/scaled to lot.
- Interior (CC0 3DAssets.dev starter scene) is enterable via prompt at police building door; interior loaded on demand and static meshes merged by material at runtime (`_merge_static_meshes`) to reduce 877-source-instance draw calls. Merge count is printed at load.
- In-game MODEL CREDITS updated with 1.29 police credits and CC BY 4.0 attribution.
- MrOne CC BY-NC model not used as upgraded model.
- Remaining A10: store interior not sourced; hospital_props/subway_counter license verification still open (not faked).

### Carried remainder handled partially
- SPECIAL Power now boosts player bullet damage (`+12%` per level, max 3) in `game.gd` shot resolution.
- Stale core-pack guard already present from 1.28.1; version checks updated.

## Not done / blockers / remainder
- APK 1.29.0/code 36 not exported/signed/verified in this session. aapt2 known unavailable on this aarch64 host (`/opt/android-sdk/build-tools/34.0.0/aapt2`); apksigner available.
- Visual on-device confirmation not performed for playtest items 1-12 (headless only). Jesse's phone is the visual gate.
- A9 full carjacking/driver-flee/Noise/all town vehicles rideable: not fully implemented.
- OpenClaw machine-voice audio (real audio): not implemented (no real voice generator available); existing text taunts remain.
- A14 tutorial/touch audit remainder: not completed.
- Batch 2 remaining triggers: not fully wired.
- Manifest cleanup on mem20.com (core v33/min_apk 30 still offered): server-side, not changed from this repo session. Tower/track pack rebuild/refresh not performed.
- Police exterior is a single-mesh plot model (includes lawn/cars in source mesh); scaled to lot but submesh stripping not performed because source is one mesh. Interior merge is runtime best-effort.

## Tests
All 23 suites passed in this session (run in batches due runtime):

- ambient_test.gd: 40 passed, 0 failed
- boss_test.gd: 42 passed, 0 failed
- car_test.gd: 56 passed, 0 failed
- fence_test.gd: 0 failure(s)
- floor2_test.gd: 59 passed, 0 failed
- floor3_test.gd: 89 passed, 0 failed
- floor4_test.gd: 66 passed, 0 failed
- floor5_test.gd: 64 passed, 0 failed
- gun_test.gd: 57 passed, 0 failed
- pack_test.gd: 51 passed, 0 failed
- realmap_test.gd: 32 passed, 0 failed
- roam_test.gd: 46 passed, 0 failed
- roof_test.gd: 46 passed, 0 failed
- shack_car_test.gd: 0 failure(s)
- swap_test.gd: 40 passed, 0 failed
- tire_test.gd: 0 failure(s)
- token_test.gd: 4 passed, 0 failed
- tower_test.gd: 43 passed, 0 failed
- track_test.gd: 39 passed, 0 failed
- update_system_test.gd: 52 passed, 0 failed
- v127_regression_test.gd: 27 passed, 0 failed
- v128_regression_test.gd: all checks passed
- zombie_test.gd: 30 passed, 0 failed

## Files changed (main areas)
- `game.gd` (model normalization, waypoint, police interior/exterior integration, pack manifest retry/progress, HUD/prompt fixes, SPECIAL power damage)
- `player.gd`, `zombie.gd`, `npc.gd`, `boss.gd` (model scaling/grounding/normalization)
- `minimap.gd` (waypoint tap/draw)
- `main.gd` (version/credits)
- `export_presets.cfg` (version/code)
- `tests/v128_regression_test.gd` (version bump)
- `models/buildings/police_station_exterior.glb`, `models/buildings/police_station_interior.glb`, `models/buildings/police-exterior_*.jpg` (integrated staged assets)

## Honest status
This is real WIP progress pushed to main, not a final 1.29 release handoff. Do **not** treat as “Build pushed — tell Playto to verify” until APK is exported/verified and remaining brief items are closed or explicitly deferred by Jesse.
