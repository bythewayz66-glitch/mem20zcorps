# ZCorpse 1.30.0 / code 37 — handoff (WIP pushed)

Date: 2026-12-13
Branch/commit: `main` / see git log (this handoff commit)
Status: **WIP, not fully complete.** APK not exported/verified in this session.

## Version
- Bumped to 1.30.0 / code 37 in `main.gd`, `export_presets.cfg`, `tests/v128_regression_test.gd`.
- `update_system_test`: 52 passed, 0 failed. v128 regression version check passes.

## 1) 1.29 visual fixes — self-verify
Headless-only verification (no phone/screenshot render):

- Gun scale (1.29 item 1): `player.gd` normalizes staged gun AABBs to target lengths (`_normalize_gun`) for pistol/shotgun/SMG/rifle. **Code-verified, not visually verified.**
- Zombie bodies (2): `zombie.gd` normalizes animated/melee models to 1.8m and grounds them; legacy eye spheres hidden. **Code-verified.**
- Fences/buildings/standalones (3/5/6/7/8): swapped buildings grounded/fitted to lot (`_fit_building_model`); standalones grounded and capped when >3x declared size. **Code-verified.**
- Track access (4): no route blocker code added; oversized-standalone cap reduces giant prop obstruction risk. **Not visually verified; needs phone route check.**
- NPC T-pose (9): NPC models normalized/grounded; animation player activated and clip played. **Code-verified.**
- Darkness/sky/clouds (10/12): night ambient/sun/fog brightened; clouds green-hued. **Code-verified.**
- HUD overlap (13): radio toggle moved to y=210; SET SKILL moved left of SKILL. **Code-verified.**
- CAR LOCKED banner (14): constant proximity prompt removed; shows on locked attempt only. **Code-verified.**
- Tower pack download (15): manifest retry on demand + download progress/error surfacing in `game.gd`. **Code path present; real-device network/download still needs Playto/Jesse verification.**
- Waypoint (sec 2): minimap tap sets/replaces waypoint, in-world marker, HUD direction/distance, clears on arrival. **Code-verified.**

## 2) A9 full carjacking (partial)
- Implemented: when car skill is unlocked, player can carjack nearest traffic vehicle (`car/truck/motorcycle/bike`) with prompt `CARJACK <KIND> [E]`.
- On carjack: traffic vehicle removed, drivable vehicle spawned at same transform with matching kind visual, `DRIVER FLEES!` banner shown, fleeing NPC spawned, Noise +35 (feeds existing cop hostile threshold >=50).
- Parked/static town car points remain drivable via existing path.
- Remaining/partial: not a full GTA-style occupancy system for every parked prop; no dedicated police escalation AI beyond existing Noise/cops behavior; rideable uses shared driving controller/handling.

## 3) OpenClaw machine-voice audio
- **Blocked by environment (no real voice generator available).** No fake TTS/silent placeholder shipped. Existing text taunts remain intact. Playto can generate/attach real voice assets if Jesse approves the voice.

## 4) A14 tutorial/touch audit (partial)
- Tutorial updated: town intro now mentions movement, fire, interact, minimap waypoint tap, and tower/track pack downloads.
- Existing touch controls remain labeled in HUD: move/look stick, FIRE, RELOAD, WEAPON, USE/INTERACT, SKILL (dynamic active skill), SET SKILL, GLIDE (when unlocked), RADIO toggle.
- Not fully audited on-device: touch reachability/overlap on real phone screen sizes still needs Playto/Jesse visual confirmation.

## 5) Batch 2 dialogue triggers
- Recounted from `radio_dialogue.gd`: **51 total `*-2-*` ids**.
- Wired in code (referenced by gameplay/main/shop): **33 ids**.
- Unwired: **18 ids** (`oc-2-03, oc-2-05, pl-2-01..pl-2-06, tr-2-04, tr-2-05, tw-2-07..tw-2-14`).
- Added this pass: wired `tr-2-03` on track entry and added `oc-2-02`,`tr-2-03` to once-radio id list. No invented dialogue.

## 6) Police station polish
- Exterior remains a single-mesh staged model (lawn/cars baked in source) scaled/fitted to lot. **Not mesh-split** in this session; cannot honestly strip sub-elements from single mesh without 3D mesh editing. Reported as limitation.
- Interior merge is runtime and now measurable by log line: `Police interior merge: merged source mesh instances=<n>` when entering interior. Offline bake not performed.
- CC BY 4.0 vinish.dev credit remains in MODEL CREDITS.

## 7) A10 remainder
- Store interior: **BLOCKED** (no staged CC0/CC BY store interior model provided in this clone).
- hospital_props/subway_counter license verification: **not completed** in this session (needs source/license audit). No unverified asset added/changed.

## Verification
- Headless script load smoke: `game.gd`, `player.gd`, `minimap.gd` load/compile.
- Tests run this pass: v128_regression_test PASS, update_system_test 52/0, swap_test 40/0, gun_test 57/0, shack_car_test 0 failures, zombie_test 30/0.
- Full 23-suite rerun not completed in this session (earlier 23/23 on previous 1.29 WIP commit before this 1.30 delta; this delta is small but full rerun still required for release gate).
- APK not exported. aapt2 unavailable on this aarch64 host; export preset has no release keystore configured.

## Honest status
This is real WIP progress for 1.30.0, not a final release. Do not report “Build pushed — tell Playto to verify” until APK is exported/verified and remaining brief items are closed or explicitly deferred by Jesse.
