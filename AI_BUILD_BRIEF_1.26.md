# AI BUILD BRIEF — ZCorpse v1.26.0: playtest fixes + quality pass

## Note — why this brief is split a / b / c
Jesse playtested v1.23.0 on Dec 10, 2026 and reported what he found, then
approved the full open design list as this brief (Dec 11, 2026). Because
this build changes older, already-shipped work, the brief is split by
pack, per Jesse's format:

- **1.26.a — main game** (core APK: town roam, wave levels, player,
  NPCs, guns, companion)
- **1.26.b — tower pack** (Opencode Inc floors 1–5 + roof)
- **1.26.c — track pack** (race track level)

One release: **v1.26.0**. The export includes the main game AND updates
to both packs. Build in order a → b → c and report per section; do not
skip ahead and leave a section half-done.

## Goal
Fix everything Jesse found in the playtest, build the remaining design
list he approved, and ship it as one verified release: core APK 1.26.0
plus tower pack v2 and track pack v2.

Jesse's playtest words (Dec 10, 2026, on v1.23.0), verbatim where it
matters: "No grass in free roam mode." "Tracks are scattered all over
the place." "No sky or sun." "The models used for ambiant people suck."
"The guns are all still low poly." "The arms arent even holding the
gun." "And the character model sycks." "Streets and sidewalks look good
in the places where they line up and look right howver most places just
have the street and sidewalk scattered everywhere." "race track is in
pieces all over the place and says no car build done yet." "where is
playto — Playto should be following him around, barking and attacking
zombies, retrieving tokens."

Already fixed in v1.25.1 (do not redo): gun fires on the rooftop,
FIREBALL/GLIDE touch buttons, tower next-floor door unlocks on clear.

Also in this build, per Jesse (Dec 11, 2026): an **in-game update
system using A/B slots, so no game restart is required** — see its own
section below. It is built first; the a/b/c content updates ride on it.

## Starting point
- Start from latest `main` (v1.25.1, versionCode 29). Work on `main`
  directly, one build, then push.
- Bump `export_presets.cfg` to versionName **1.26.0**, versionCode **30**.
  (Version bumps live in `export_presets.cfg` only — never in
  `project.godot`.)
- Pack versions bump because pack content changes: **tower pack
  version 2, track pack version 2** in the manifest values you report.
  Phones with v1 packs must re-download; the version check already
  handles that.
- Pack hosting reality (corrects the 1.25 brief): mem20.com is GitHub
  Pages (mem20 repo, `main`, `/docs`), not jnet1. The manifest lives at
  `https://mem20.com/zcorpse/packs/manifest.json`; the `.pck` files are
  GitHub release assets on this repo. Deploying the manifest + packs is
  Playto's step, not yours — you build, verify, and report the exact
  manifest values (name, version, sha256, bytes) for both packs.

---

## In-game update system (A/B slots, no restart) — build first

Jesse's order (Dec 11, 2026): "we need to implement an in game update
system use a/b so no game restart required."

Today the tower/track packs update in-game, but the main game only
updates by downloading and installing a whole new APK. Extend updating
to the main game itself, A/B style:

- **A/B slots.** Two update slots on the device
  (`user://updates/slot_a.pck`, `user://updates/slot_b.pck`) plus an
  active-slot pointer. An update downloads into the *inactive* slot,
  is sha256-verified there, and only then does the pointer flip. The
  previously working slot is never touched by a download and is kept
  until the new slot has loaded successfully once (boot-ok marker).
  If the new slot fails to load, the game rolls back to the old slot
  automatically and tells the player what happened. No update can
  brick the game.
- **Manifest.** Extend the existing manifest schema with a `core`
  entry (same fields: `name`, `version`, `url`, `sha256`, `bytes`)
  beside `tower` and `track`. Core version is the game version the
  update brings (e.g. 1.26.1). Add `min_apk_version`: if an update
  needs a newer APK shell than the installed one, the game says so
  plainly ("This update needs the new app install") instead of
  half-applying.
- **What can and cannot update in-game — state this honestly in the
  report.** Everything in resource packs can: scenes, scripts, models,
  textures, data (loaded with `load_resource_pack(..., replace_files)`
  so update resources override core ones). The Godot engine binary,
  Android manifest/permissions, and native libraries cannot — those
  still need an APK install, and `min_apk_version` is how the game
  knows. Prove script override actually works: headless check that
  loads an update pack containing a changed script, instantiates it,
  and observes the new behaviour. If script override does not work in
  Godot 4.7.2, report that piece BLOCKED with evidence — do not fake
  it with a restart in disguise.
- **No restart.** Check for updates on launch (non-blocking) and from
  a "Check for updates" button on the title/pause screen. Download in
  the background with progress + cancel; gameplay continues. Apply at
  a safe point only — title screen, or pause menu "Apply update" with
  player confirmation, never mid-combat: fade to black (the door
  transition), flip slot, load the pack, reload the scene, fade in.
  No app relaunch, no reinstall, save data untouched. Title screen
  shows the running version and slot (e.g. "1.26.1 · slot B").
- **Tests.** Slot flip only after verify; tampered hash rejected and
  old slot untouched; rollback on unloadable pack; manifest with core
  entry parses (valid + malformed); `min_apk_version` gate blocks with
  the clear message; apply-reload preserves save data.

---

## 1.26.a — Main game (core APK)

### A1. Streets and sidewalks scattered
Where they line up they look right; in most places the street and
sidewalk pieces are scattered everywhere. Find the placement bug
(generator `town-map/gen_town.py` → `town_real.gd`, and/or the runtime
builder in `game.gd`) and fix it so street and sidewalk pieces follow
the real street lines everywhere in town, correctly positioned and
rotated. `town_real.gd` is generated — fix the generator and regenerate,
never hand-edit the generated file. Add a regression check that asserts
street/sidewalk placement aligns with the street polylines across the
town (not just the places that already look right).

### A2. No grass in free roam
Town roam has no grass. Add ground cover so lots and open ground read
as grass, not bare plane. Reuse an existing texture or one small tiling
texture — this must not grow the core APK materially. Record the size
delta.

### A3. No sky or sun
Day/night + clouds shipped in v1.12.0, but Jesse sees no sky and no
sun. Verify what actually renders in town roam in daytime (sky
material, sun directional light, visible sun), find why it doesn't
read, and fix it so sky and sun are plainly visible. Report what was
actually wrong — do not just add a second sky on top of a broken one.

### A4. Ambient people models
The models used for ambient people suck. Replace/upgrade the town NPC
models with real, varied character models (walk animation if the model
has it). Sketchfab rule: converted glTF copy at 1K/2K textures, never
Original. Record author + license for every model in the spec credits.
NPC behaviour (routes, flee, chatter, cop logic) must keep working.

### A5. Guns low poly
Every gun the player holds must be a real, good-looking model — the
early/primitive guns are the problem (Winchester, M170, AK-47 are
already real). Upgrade the rest. Sketchfab rule + credits as A4. Watch
viewmodel triangle counts; report them.

### A6. Arms not holding the gun
The first-person arms must actually grip the gun — per-weapon position
and rotation so hands are on the grip/forend, for every weapon. Verify
per weapon, not just the default.

### A7. Character model
The player character model sucks. Replace it with a real character
model. Keep the survivor identity (blue star) readable.

### A8. Playto companion
Playto is Jesse's dog — she had 22 years with him, birth to death; the
recoloured dachshund model by the shack at 407 Walnut is her memorial.
She now becomes his companion: she follows the player around, barks,
attacks zombies, and retrieves tokens. Build:
- Follow AI: stays near the player, catches up when left behind, does
  not block doors or get stuck on collision (use the existing slide
  collision).
- Bark: audible bark + visible cue when zombies are near / when she
  engages.
- Attack: engages zombies in range, deals real damage, can be driven
  off but never killed — she is a memorial, she does not die.
- Retrieve: fetches dropped tokens and brings them to the player
  (tokens credit on delivery).
- Present in every on-foot state (town roam, wave levels, tower,
  track). Not in the car.
Treat this with care. No jokes at her expense in text, prompts, or code
comments.

### A9. Town driving + carjacking
Unlocked by the car skill, which is obtained at the track tutorial
(1.26.c). Once the player has the skill:
- Every ambient and parked vehicle in town is rideable (enter/exit,
  drive with the existing car handling, touch + keyboard).
- Carjacking: run in front of a moving car to make it stop, then take
  it; the driver gets out and flees. Tie it into the existing Noise
  system — stealing a car is loud, and cops react at Noise >= 50 as
  they already do.
- Before the skill: vehicles are not rideable and prompts say why
  (car skill comes from the track tutorial).

### A10. More enterable buildings
Police station interior and store interiors. Jesse's two-gate rule
holds: a building becomes enterable only when its interior is built AND
its town model is upgraded. Door prompts + fade-to-black transitions
like the tower. Interiors are real levels with zombies/objectives, not
empty rooms. If an interior's models justify their own pack, follow the
pack pattern and document it; default is core.

### A11. Random event levels
Event levels triggered by talking to a person on the street or by
completing an action. Trigger → event level loads with an objective →
reward → return to town where the player left it. At least two distinct
event types, replayable, no soft-locks.

### A12. Better early-content models
Stage-1 zombies, the shack, and the level-3 shack interior are still
primitive. Upgrade them to real models (Sketchfab rule + credits).
Gameplay and layout stay; only the look changes.

### A13. Special currency
A second currency beside tokens: hidden all over the world and levels,
one-time collection, limited supply — exactly enough to max all special
stats, no more. Special upgrades purchasable with it; tokens stay the
everyday currency. Document the placement count and the max-out math in
the report (placements across core + tower + track must sum to the
documented total).

### A14. Tutorials
- First 5 levels are tutorial-ish: how to play, the 2 currencies,
  shooting, changing weapons.
- Each superpower gets a tutorial as it activates: fireball on Floor 5
  clear, glide on the OpenClaw kill. Tutorial UI lives in core; the
  triggers are in the tower pack (1.26.b). Touch wording must match the
  touch buttons (FIREBALL tap, GLIDE hold) — no keyboard-only text on
  phone.

### A15. Later — NOT in 1.26
Planes, tanks, helicopters are on Jesse's list as "later". Do not build
them in this release. Listed here so they are not lost.

### A16. One dynamic skill button (active skill only) + glide separate
Jesse's design rule (Dec 11, 2026): **only one skill is active at a
time**, and the touch button must match whichever skill is set active.
**Glide is the exception: it gets its own separate button** — it is a
falling/traversal power needed instantly mid-fall, not a skill you set
active. v1.25.1 shipped separate FIREBALL and GLIDE buttons — change to:
- ONE dynamic skill button for the active skill (heal A17, fireball,
  future powers). The player sets the active skill (selection UI in
  the HUD — tap to cycle or pick; locked skills show locked and cannot
  be set active).
- The dynamic button's label and behaviour match the active skill:
  FIREBALL = tap to cast; HEAL = hold to heal. Future powers join the
  same slot and the same rule.
- **GLIDE keeps its own dedicated hold button** (as shipped in
  1.25.1), always present in touch mode once unlocked, outside the
  active-skill system.
- Keyboard F/G/H still trigger their powers directly on desktop.
- The A14 superpower tutorials teach setting the active skill, with
  touch wording matching the dynamic button.

### A17. Heal skill — built in from the very beginning
Jesse (Dec 11, 2026): a built-in skill available from the very start
of the game — **heal: holding it slowly heals the player.**
- Unlocked from a new game; no tower/roof gate. It is the first skill
  the player owns, so the A16 dynamic button is useful from level 1,
  before fireball and glide exist.
- Hold to heal: HP regenerates slowly while the button (or key) is
  held, stops on release. Tune the rate so it does not trivialize
  combat and document the HP/sec in the report.
- Joins the A16 slot: label HEAL, hold behaviour, settable as the
  active skill like the others. Desktop gets a direct hold key too
  (H is the natural pick; document whatever you choose).
- The A14 early tutorial teaches heal + setting the active skill.

---

## 1.26.b — Tower pack (pack version 2)

### B1. OpenClaw animation + intelligence
The stage-5/roof boss looks good but has no animation and no
intelligence. Give OpenClaw real animation (move, attack, hit-react,
death) and actual fight AI: targeting, movement around the roof arena,
telegraphed attacks, at least two phases. The fight must be winnable
with the gun + fireball and must still grant glide on kill. Roof gun
fire was fixed in 1.25.1 — do not regress it.

### B2. Superpower tutorial triggers
Floor 5 clear fires the fireball tutorial; OpenClaw kill fires the
glide tutorial (UI in core, A14). Verify both trigger exactly once, on
first unlock.

### B3. Special-currency placements
Any special-currency pickups placed on tower floors count toward the
global total in A13. List them in the report.

### B4. Pack rebuild
Rebuild `tower.pck` with `tools/build_packs.py`. Report size, sha256,
and the manifest entry (version 2). Load-verify headless: load the pack,
instantiate a tower resource from its `res://` path.

---

## 1.26.c — Track pack (pack version 2)

### C1. Track in pieces
The race track is in pieces scattered everywhere. Find the course
assembly/placement bug and fix it so the track pieces form one coherent,
drivable course. Add a regression check asserting course pieces connect
(position/rotation continuity around the course).

### C2. Track tutorial grants the car skill
Jesse's design: **the track tutorial is how you obtain the car skill.**
Build the tutorial at the track: teaches driving (and stealing
vehicles), and completing it grants the car skill permanently (saved),
unlocking town driving + carjacking (A9). Before completion, town
vehicles stay locked with a prompt pointing at the track tutorial.
Touch + keyboard wording both correct.

### C3. Car discoverability
On v1.23.0 Jesse's impression was "no car build done yet" even though
the drivable Sanremo shipped in 1.21.0 — the scattered track hid it.
With C1 fixed, make the car and the tutorial unmissable: signage/prompts
at the Track Lot and on the course naming the tutorial and the car.

### C4. Pack rebuild
Rebuild `track.pck` with `tools/build_packs.py`. Report size, sha256,
and the manifest entry (version 2). Load-verify headless as B4.

---

## Tests (must all pass, 0 failed)
- Run the FULL suite (20 suites at v1.25.1) with
  `timeout 300 <godot> --headless --path . --script res://tests/<name>_test.gd`
  for every suite. `pack_test.gd` needs `GODOT_BIN` set to your Godot
  binary or its pack-build check fails on path. All 0 failed; record
  per-suite counts in the report.
- New regression checks, at minimum: street/sidewalk alignment (A1),
  track course continuity (C1), companion follow/attack/retrieve (A8),
  car-skill grant + town-driving gate (C2/A9), boss phases + glide grant
  (B1), tutorial triggers fire once (B2), special-currency total math
  (A13), and the update-system checks (slot flip after verify, tampered
  hash rejected, rollback, `min_apk_version` gate, script-override
  proof).

## Export + verify (you build AND export everything yourself)
- The export includes the main game AND updates to the packs: core APK
  **1.26.0 / versionCode 30**, `tower.pck` v2, `track.pck` v2.
- Reassemble the export templates from the repo's `export-templates/`
  (follow `export-templates/README.md`, then `sha256sum -c
  SHA256SUMS.txt`), export with `tools/run_zcorpse_export.py` (read it
  first for its env vars: `GODOT_BIN`, `JAVA_HOME`, `ANDROID_SDK_ROOT`,
  `ZCORPSE_OUT_APK`; note the /tmp free-space gate and clear scratch
  first), and verify the APK yourself with `aapt2 dump badging`.
- Record sizes against the v1.25.1 core baseline (**397,607,264 bytes**)
  and the v1 pack sizes (tower 19,290,496; track 2,803,248). New models
  will grow things — every megabyte must be accounted for in the report.
  If the core APK grows materially, say why and what you did about it.
- Build both packs with `tools/build_packs.py` and load-verify each.
  `.pck` files do NOT go in git. Report both manifest entries exactly
  (name, version 2, sha256, bytes) — Playto deploys them and updates
  the manifest on mem20.com.
- Do NOT fake an APK or a pack. If the export or a pack build fails,
  write `docs/handoff/v126-BLOCKED.md` instead of the report, with the
  exact failure, and stop.

## Done means
0. In-game A/B update system works: update downloads to the inactive
   slot, verifies, flips, applies with a fade-reload and no app restart;
   bad update rolls back; `min_apk_version` gate is honest; script
   override proven or that piece reported BLOCKED with evidence.
1. 1.26.a: streets/sidewalks line up everywhere; grass in free roam;
   sky and sun visible; ambient people, guns, arms-on-gun, and
   character model upgraded; Playto companion follows, barks, attacks,
   retrieves; town driving + carjacking behind the car skill; police
   station + store interiors enterable; random event levels work;
   early content remodelled; special currency placed with documented
   math; tutorials in; one dynamic skill button matching the active
   skill (only one skill active at a time, glide on its own separate
   button); heal skill built in from the start (hold to slowly heal).
2. 1.26.b: OpenClaw animated with real fight AI; tutorial triggers fire
   once; tower pack rebuilt as v2 and load-verified.
3. 1.26.c: track course coherent and drivable; track tutorial grants
   the car skill; car/tutorial unmissable; track pack rebuilt as v2 and
   load-verified.
4. All 20 suites + new checks pass, 0 failed.
5. Version bumped (`export_presets.cfg` 1.26.0 / code 30); core APK
   exported by you and `aapt2`-verified; both packs built and
   load-verified by you; manifest values in the report for Playto to
   deploy. Playto re-verifies after you push.
6. Committed and pushed to `origin/main`. Nothing local-only.
7. Handoff report at `docs/handoff/v126-report.md`, structured a / b / c
   like this brief: what changed per section, model credits + licenses,
   sizes vs baselines, manifest entries, per-suite test counts, exact
   commands. If stuck, `docs/handoff/v126-BLOCKED.md`.

## Rules
- Read the code before you change it. Never guess a function name or a
  file path.
- No stubs, no fakes, no placeholders. No removing features.
- Sketchfab downloads: converted glTF copy at 1K/2K textures, never
  Original. Record author + license for every model. Nothing
  non-commercial-licensed without flagging it in the report (the MrOne
  police station is already CC-BY-NC and must be swapped before any
  commercial sale — if A10 touches it, flag it).
- If a listed file is missing in your clone, stop and write BLOCKED.
  Never re-download, substitute, or fake a model.
- When done, tell Jesse only: "Build pushed — tell Playto to verify."
  If blocked: "Build blocked — the report is in the repo, tell Playto to
  look."
