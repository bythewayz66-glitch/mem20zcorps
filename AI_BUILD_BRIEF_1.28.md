# AI BUILD BRIEF — ZCorpse v1.28.0: real models, real radio

## Note — where this comes from
v1.27.0 shipped Dec 11, 2026 (built by Iceman, verified + exported +
A/B update pack deployed by Playto): Playto companion, two event
levels, 9 special-currency placements, town car spawn/enter/exit,
first live A/B core update. What did NOT land: the asset items
(A4/A5/A6/A7/A12/B1-animation — no Sketchfab path in the builder's
setup), A10 interiors, A9 full carjack, A13 shop UI, A14 full
touch-wording audit.

**The sourcing is done.** Playto sourced 13 CC BY models from
Sketchfab on Dec 11, 2026 and staged them in `models/staged-128/`
with `models/staged-128/CREDITS.md` (author, license, source URL,
verified animation clips per model). Every model imports clean in
Godot 4.7.2 — Playto verified with `tools/check_staged.gd`. Your job
is integration, not sourcing. If a staged file is missing in your
clone, stop and write BLOCKED — never re-download, substitute, or
fake a model.

**DO NOT START until Jesse says go.** He is playtesting v1.27.0;
his findings will be appended as a playtest amendment before the
build starts. If there is no amendment section and no go-ahead,
stop and ask Jesse.

## Order of work
Build in this order and report per section. Do not skip ahead and
leave a section half-done.

1. **Model integration** (staged assets): A4, A5+A6, A7, A12,
   B1-animation.
2. **Code remainders**: A10 interiors, A9-remainder, A13 shop UI,
   A14-remainder.
3. **Radio Host wiring** (KZED 104.7).
4. **Packs + export last**, as below.

## Starting point
- Start from latest `main` (v1.27.0, versionCode 32, plus Playto's
  staged-assets commit). Work on `main` directly, one build, push.
- Bump `export_presets.cfg` to versionName **1.28.0**, versionCode
  **34** (33 went to the 1.27.1 menu-fix patch), AND
  `_installed_apk_version_code()` in `main.gd` to 34.
  That constant was left at 30 through 1.26.1/1.27.0 and silently
  blocked the first real A/B update on Jesse's phone (Dec 11,
  2026). `update_system_test` now asserts they match — keep it
  green.
- Baselines: core APK **397,669,193 bytes** (Playto's 1.27.0
  export); tower pack 19,290,496 bytes, track pack 2,803,248 bytes
  (v1 packs live on mem20.com); core update pack 1.27.0 live
  (213,184 bytes, sha256 in the manifest).
- Staged models are excluded from the APK export preset
  (`models/staged-128/*` in preset.0 exclude_filter). As each model
  is integrated, move it to its real home (`models/` core or the
  tower pack set) and make sure the export/pack actually contains
  it. Nothing integrated may stay behind the exclude filter.
- Normalize every model consistently: real-world metres, feet on
  the ground, common facing direction. Several staged models are
  in centimetre units — check bounds with `tools/check_staged.gd`
  before and after. Downscale textures before they land, not
  after; every megabyte of APK growth accounted for in the report.
- CC BY credits must ship in-game (credits screen or licenses
  file reachable in-game). Use `models/staged-128/CREDITS.md`
  verbatim for author/license/source.

## Part 1 — model integration

### A4. Ambient people models
Replace the BoxMesh town NPCs with the three staged townsfolk:
`npc-granny/scene.gltf`, `npc-mechanic.glb`, `npc-kim.glb`. Varied
assignment across NPCs (not one model for everyone). NPC behaviour
(routes, flee, chatter, cop logic, Noise rule) must keep working.
Animation: the mechanic and Kim carry a `mixamo_com` clip, granny
carries `ArmatureAction_001` — confirm at integration whether each
clip is a walk cycle. If a clip is not a walk, drive movement by
code and use the clip as idle, or retarget a real walk — do not
fake a walk cycle, and report per model what the clip actually is.
Cop model stays as-is unless it breaks.

### A5+A6. Guns + arms grip (together, per weapon)
Swap the primitive guns for the staged models: pistol
(`gun-pistol-new.glb`, animated, includes an FPS hand), shotgun
(`gun-shotgun-new/scene.gltf`), SMG (`gun-smg-uzi/scene.gltf`),
rifle (`gun-rifle-m4/scene.gltf`). Winchester, M170, AK-47,
sniper are already real — do not touch them. Report viewmodel
triangle counts per gun.
A6 rides with it: first-person arms must actually grip each gun —
per-weapon position/rotation so hands are on grip/forend, verified
per weapon, not just the default. The pistol's built-in hand vs
the existing arms rig: pick one, no doubled hands; report which.

### A7. Character model
Replace the player character with `player-survivor.glb` (Idle clip
verified). Keep the survivor identity (blue star) readable. If the
model has no walk/run clip, same rule as A4: code-driven movement,
honest report, no faked cycle.

### A12. Better early-content models
- Stage-1 zombies: `zombie-animated.glb` (Idle/Walk/Attack/Death
  verified) and `zombie-melee/scene.gltf` (idle/move/melee
  attack/lunge verified). Early stages use real animated zombies;
  later-stage zombie variety must not regress.
- Shack: `shack-cabin.glb` (log cabin, door separate). Model swap
  only — gameplay, layout, and the settled shack door/interior
  geometry do not change; do not redesign the shack.
- Shack interior (level 3): `shack-furniture.glb` rustic set.
  Place real furniture; layout/gameplay stay.

### B1-animation. OpenClaw real animation
Replace the static OpenClaw model with `openclaw-robot-new.glb`
(`Anims` clip verified; scale up for boss use), driven by the
existing two-phase telegraphed-charge AI from 1.26. Move/attack/
hit-react/death from the model's real clips; if the clip set does
not cover all four, report exactly which states are real and which
are code-driven — no faked animation. Fight stays winnable with
gun + fireball, still grants glide on kill, roof gun fire must
not regress. This changes tower pack content → **tower pack
version 2**, rebuilt + load-verified, manifest values in the
report. The robot model belongs in the tower pack set, not core.

## Part 2 — code remainders

### A10. More enterable buildings
Police station interior and store interiors. Jesse's two-gate rule
holds: a building becomes enterable only when its interior is built
AND its town model is upgraded. Door prompts + fade-to-black
transitions like the tower. Interiors are real levels with
zombies/objectives, not empty rooms. Default is core; if an
interior's models justify their own pack, follow the pack pattern
and document it. The MrOne police station is CC-BY-NC — do not
ship it as the upgraded model; if no CC0/CC-BY replacement is
staged, report that piece BLOCKED for Playto to source (sourcing
is Playto's job, not yours) and finish the rest. Same for
hospital_props / subway_counter: verify and report their licenses;
flag anything non-commercial, swap nothing without a staged
replacement.

### A9-remainder. Town driving + carjacking, full version
1.27 shipped town car spawn/enter/exit + driving tick. Finish it:
- Every ambient and parked vehicle in town is rideable (enter/exit,
  drive with the existing car handling, touch + keyboard).
- Carjacking: run in front of a moving car to make it stop, then
  take it; the driver gets out and flees. Tie into the existing
  Noise system — stealing a car is loud, cops react at Noise >= 50.
- Before the car skill: vehicles not rideable, prompts say why.
Regression check: car-skill grant + town-driving gate + carjack
stop/flee/Noise.

### A13-remainder. Special currency shop UI
1.27 placed exactly 9 special-currency tokens (armor 3 / power 3 /
luck 3 math). Build the purchase UI: spend tokens on the three
tracks, max math enforced, save/load persists, prompts touch-first.
Regression check: purchase math + cap enforcement.

### A14-remainder. Tutorials, full flow
Finish the tutorial flow: first 5 levels teach how to play, the 2
currencies, shooting, changing weapons, heal + setting the active
skill. Touch wording matches the touch buttons (dynamic SKILL
button, GLIDE hold) — no keyboard-only text on phone. Superpower
tutorials fire exactly once on first unlock. Full touch-wording
audit across the game, not just tutorials. Regression check:
tutorial triggers fire once.

## Part 3 — Radio Host: KZED 104.7
Jesse greenlit the Radio Host seat Dec 11, 2026 and approved
Commercials Batch 1 as written (12 spots + 6 host segments,
including ad-12). The approved lines are in the repo at
`docs/dialogue/radio-host-batch-1.md` — wire them **verbatim**.
Only Jesse approves lines: invent no new spots or segments, edit
none. If a line cannot ship as written, report it, don't rewrite
it.
- Station: **KZED 104.7 — La Jara's Last Station**. Howard Stern
  energy, rock vibe, Saints Row 2 tone (see spec in the batch
  file).
- Plays on the car radio while driving (town + track). Host
  segments rotate with commercials; never interrupts combat.
  On-screen station ID + current spot title at minimum; voice
  audio only if it can be real (no fake TTS placeholders — text
  presentation done well beats bad audio; report which shipped).
- Radio on/off control, touch + keyboard. Volume sane under
  engine/combat audio.
- OpenClaw taunts (Batch 2, oc-2-01..07) ship with a real
  machine voice — Jesse ruled yes Dec 11, 2026. Generate the
  audio files, ship them in the tower pack, text shown alongside.
  No placeholder beeps passed off as voice; if generation fails,
  report BLOCKED for the audio and ship text.
- The tower company is **Opencode** (Jesse, Dec 11, 2026). Name
  it in-game where the bible/placement map call for it (signage,
  PA recordings may name it); do not rename approved lines.
Regression check: rotation covers all 12 spots + 6 segments,
lines match the approved file.

### Dialogue Batch 2 wiring
Jesse approved Dialogue Batch 2 as written Dec 11, 2026 (52 lines
at `docs/dialogue/batch-2.md`: event briefings, tower floor entry,
hiders, PA recordings, OpenClaw taunts, Playto greetings,
shopkeeper, track host). Wire them **verbatim** at their stated
triggers, under the placement-map pacing rules in
`docs/dialogue/dialogue-team-seats.md` (barks never interrupt
combat audio; radio never interrupts barks; no repeat within 60 s;
story lines fire once per save). Only Jesse approves lines —
invent none, edit none; a line that cannot ship as written gets
reported, not rewritten. Regression check: every Batch 2 id has a
live trigger; lines match the approved file.

### Update UX fix (Jesse's phone, Dec 11, 2026)
The A/B updater reports only via a small status label under the
CHECK FOR UPDATES button — Jesse got no visible notification and
reasonably concluded no update was offered. Fix: a clear banner
on the title screen when an update is available/downloading/ready
to apply (not just the small label), and bump `BASE_VERSION` in
`main.gd` with every release (it still read "1.26.0" in 1.27.0).
Regression check: BASE_VERSION matches export_presets versionName.

### A15. Later — NOT in 1.28
Planes, tanks, helicopters stay later. Do not build them.

## A/B core update pack
Alongside the 1.28.0 APK, produce a **core update pack** taking a
1.27.0 install to 1.28.0 in-game, using `tools/build_core_update.gd`
(Playto's builder from the 1.27 deploy):
- The pack MUST contain `res://core_update_manifest.json` listing
  every changed script/resource file (force-reload with
  CACHE_MODE_IGNORE — proven mechanism, do not reinvent it).
- New model files are resources too: if integrated models live in
  core, the update pack must carry them or the update is broken —
  account for pack size honestly. If the update pack would be
  nearly APK-sized, say so in the report with numbers; Playto
  decides whether it deploys.
- Report the core manifest entry (name core, version 34, sha256,
  bytes, min_apk_version 33) for Playto to deploy.
- Headless proof: mount the pack over the 1.27.0 resource set,
  force-reload via the manifest list, observe new behaviour.
  Report the evidence; if it does not work, BLOCKED with
  evidence — never faked.

## Tests (must all pass, 0 failed)
- FULL suite (22 suites at v1.27.0) with
  `timeout 300 <godot> --headless --path . --script res://tests/<name>_test.gd`
  for every suite. `pack_test.gd` needs `GODOT_BIN` set. Record
  per-suite counts in the report.
- New checks at minimum: NPC models load + behaviour intact (A4),
  per-weapon grip offsets present (A6), zombie animation states
  (A12), OpenClaw animation states + glide grant (B1), carjack
  stop/flee/Noise (A9), shop purchase math + caps (A13), tutorial
  triggers fire once (A14), radio rotation + verbatim lines
  (KZED), credits present in-game, core-update pack mount +
  force-reload proof.

## Export + verify (you build AND export everything yourself)
- Core APK **1.28.0 / versionCode 34**, exported with
  `tools/run_zcorpse_export.py` (read it first for env vars; clear
  /tmp scratch first; gate is 430MB — do not raise it). Verify
  with `aapt2 dump badging` if your host can run it; if it cannot,
  say so plainly and verify with apksigner — Playto re-verifies
  with aapt2 either way.
- Tower pack **v2** (robot) rebuilt with `tools/build_packs.py`,
  load-verified headless. Track pack only if its content changed.
  `.pck` files do NOT go in git. Report manifest entries exactly
  (name, version, sha256, bytes, url path) for Playto to deploy.
- Sizes vs baselines above; every megabyte accounted for.
- Do NOT fake an APK, a pack, or an update. Failures go in
  `docs/handoff/v128-BLOCKED.md` with the exact failure.

## Done means
1. Playtest amendment items addressed (once landed).
2. A4 townsfolk are real models, behaviour intact, clips reported
   honestly per model.
3. A5 four guns swapped, triangle counts reported; A6 arms grip
   every weapon, verified per weapon.
4. A7 survivor character in, blue star readable.
5. A12 animated early zombies, cabin shack, furnished interior —
   layout/gameplay unchanged.
6. B1 OpenClaw animated from real clips, fight winnable, glide
   granted; tower pack v2 built + load-verified.
7. A10 interiors enterable under the two-gate rule, or per-piece
   BLOCKED for sourcing with licenses reported.
8. A9 full carjacking incl. moving cars + driver flee + Noise.
9. A13 shop UI spends tokens, caps enforced, persists.
10. A14 full tutorial flow, touch wording correct everywhere.
11. KZED 104.7 plays in cars, approved lines verbatim, rotation
    complete, on/off control.
12. CC BY credits reachable in-game.
13. Core update pack 1.27.0 → 1.28.0 with file-list manifest and
    headless proof — or BLOCKED with evidence.
14. All 22 suites + new checks pass, 0 failed.
15. Version bumped; APK exported + verified; packs built +
    load-verified; manifest values in the report. Playto
    re-verifies after you push.
16. Committed and pushed to `origin/main`. Nothing local-only.
17. Handoff report at `docs/handoff/v128-report.md`: per-section
    changes, model credits + licenses, sizes vs baselines,
    manifest entries, per-suite counts, exact commands. If stuck,
    `docs/handoff/v128-BLOCKED.md`.

## Rules
- Read the code before you change it. Never guess a function name
  or a file path.
- No stubs, no fakes, no placeholders. No removing features.
- Heal rate stays 8.0 HP/sec (Jesse: "perfect" — do not retune).
  First five stages stay 1 wave each.
- Staged models are the only new assets. Missing staged file =
  BLOCKED, never re-download/substitute/fake. Sourcing is
  Playto's job.
- Radio lines verbatim from `docs/dialogue/radio-host-batch-1.md`;
  only Jesse approves lines.
- When done, tell Jesse only: "Build pushed — tell Playto to
  verify." If blocked: "Build blocked — the report is in the
  repo, tell Playto to look."

---

## Playtest amendment (Jesse on v1.27.x, Dec 11, 2026)

Findings land here as Jesse plays. The build starts when Jesse
says go.

### P1. Railroad tracks scattered across Main Street
Jesse's screenshot (free roam, Main Street): rail segments lie
broken across the road at inconsistent angles, overlapping the
street and sidewalks, some appearing to float — not a continuous
rail line. The `rail` placements in `town_swap.gd` (rail_pbr_straight
segments) need rework: continuous line along the real rail
alignment, correct rotation/scale/grounding per segment, no
segments strewn across drivable streets except at a proper grade
crossing. Regression check: rail segments form a continuous,
grounded line (position/rotation continuity like the C1 track
check).

### P2. Options panel layout broken
Jesse's screenshot: the options panel covers most of the screen,
"OPTIONS" renders as vertical letters down the left edge, the
BACK button is enormous, sliders are misaligned. Rebuild
`options_panel.gd` layout for phone landscape: centered panel,
title horizontal, sane button sizes, aligned label+slider rows,
scrollable if needed. Verify at phone aspect, not just desktop.

### P3. Building with invisible walls (floating window grid)
Two screenshots (Walnut/Main): a large building renders as a
checkerboard grid of floating window panes with no walls — the
wall material/mesh is missing or fully transparent while windows
draw. Find the building model/material and fix; audit every town
building for the same failure (walls present, not just windows).
Regression check: town building models load with opaque wall
materials.

### P4. Floating discs in the sky + magenta sky tint
Walnut screenshot: two pale discs float in the sky (detached
streetlight heads or similar props at wrong height), and the
whole scene is tinted pink/purple. Find the floating props,
ground or remove them; check the sky/fog color grade — the
magenta wash must not be the normal daytime look (if it is a
damage flash, it must clear).

### P5. Empty lots, void horizon, oversized tree
2nd/Poplar screenshots: huge empty dark lots where the town
should be, ground plane ending at a visible void horizon, and a
giant low-poly tree standing alone in a lot. Fill/ground the
lots (grass, props, fences — real La Jara feel), extend or fade
the ground so the world doesn't visibly end, and fix tree
scale/placement. Audit town prop placement generally.

### P6. Banner text clipped off-screen
Fence screenshot: "THE FENCE IS…" banner runs off the right edge
of the phone screen. All banner/tutorial text must fit phone
landscape width (wrap or scale). Audit every banner string.

### P7. Zombie clips through fence; arms detached from gun
Fence screenshot: zombie halfway through the fence rails.
Night wave screenshot: first-person arm floats detached, fist in
the air, gun not gripped (A6 evidence — per-weapon grip must fix
this). Zombie collision must respect fences/barriers.

### P8. Grass (Jesse, Dec 11, 2026)
Add grass. Real grass coverage on lots, yards, and ground that
isn't road/sidewalk — not flat green paint: instanced grass
blades/tufts (MultiMesh or equivalent, phone-performance-safe)
with wind sway if it stays cheap. The empty dark lots in P5
become grassy ground. Verify frame cost on phone-class hardware
assumptions and report the instance count.
