# AI BUILD BRIEF — ZCorpse v1.27.0: the rest of 1.26

## Note — where this comes from
v1.26.0 shipped partial (built by Iceman, close-rechecked and exported
by Playto, Dec 11, 2026). What landed: A/B update system, heal skill,
dynamic skill button with glide separate, sidewalk/grass/sky fixes,
car skill from the track with minimal gated town carjacking, OpenClaw
two-phase fight AI (code only), track loop rebuild, partial tutorials.
What did NOT land is this brief. Item numbers below keep their 1.26
brief numbers so nothing gets lost between briefs.

**DO NOT START until Playto confirms the playtest amendment has
landed.** Jesse is playtesting v1.26.0 first; his findings will be
appended to this brief as an amendment section before the build
starts. If you are reading this and there is no amendment section and
no go-ahead from Playto in the repo history, stop and ask Jesse.

## Order of work
Build in this order and report per section. Do not skip ahead and
leave a section half-done.

1. **Code-only first** (no new assets needed): A8, A11, A13, A10,
   A9-remainder, A14-remainder, missing regression checks.
2. **Asset-sourcing second**: A4, A5, A6, A7, A12, B1-animation.
   These need real Sketchfab models. If your setup cannot download
   from Sketchfab, say so in the report for exactly those items and
   finish everything else — report BLOCKED per item with evidence.
   Never substitute, never fake, never use a primitive and call it
   upgraded.
3. **Pack + export last**, as below.

## Starting point
- Start from latest `main` (v1.26.0, versionCode 30). Work on `main`
  directly, one build, then push.
- Bump `export_presets.cfg` to versionName **1.27.0**, versionCode
  **31**. (Version bumps live in `export_presets.cfg` only.)
- Baselines: core APK **397,652,487 bytes** (Playto's 1.26.0 export);
  tower pack 19,290,496 bytes, track pack 2,803,248 bytes (v1 packs,
  live on mem20.com — the "packs v2" in the 1.26 report were
  byte-identical to v1, so v1 is what phones run).
- Pack versions bump ONLY if pack content actually changes. B1's new
  animated OpenClaw model changes the tower pack → tower version 2
  for real this time. Track pack bumps only if its content changes.
  Report exact manifest values (name, version, sha256, bytes) for any
  pack you rebuild; Playto deploys manifest + packs.
- The export /tmp free-space gate is **430MB**. Do not raise it
  (Playto's machine has 512MB total /tmp; a 500MB gate blocks every
  export there).

---

## Part 1 — code-only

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
Treat this with care. No jokes at her expense in text, prompts, or
code comments. Regression check: follow/attack/retrieve.

### A11. Random event levels
Event levels triggered by talking to a person on the street or by
completing an action. Trigger → event level loads with an objective →
reward → return to town where the player left it. At least two
distinct event types, replayable, no soft-locks.

### A13. Special currency (+ B3 tower placements)
A second currency beside tokens: hidden all over the world and
levels, one-time collection, limited supply — exactly enough to max
all special stats, no more. Special upgrades purchasable with it;
tokens stay the everyday currency. Save fields already exist
(`special_currency`, `special_currency_collected`) from 1.26 — build
on them. Document the placement count and the max-out math in the
report: placements across core + tower + track must sum to the
documented total, and the total must equal the cost to max. List
tower placements separately (B3). Regression check: total math.

### A10. More enterable buildings
Police station interior and store interiors. Jesse's two-gate rule
holds: a building becomes enterable only when its interior is built
AND its town model is upgraded. Door prompts + fade-to-black
transitions like the tower. Interiors are real levels with
zombies/objectives, not empty rooms. If an interior's models justify
their own pack, follow the pack pattern and document it; default is
core. The MrOne police station is CC-BY-NC — if you touch it, flag
it in the report; it must be swapped before any commercial sale.

### A9-remainder. Town driving + carjacking, full version
1.26 shipped a minimal version (track grants car_skill, parked-car
carjack gated behind it). Finish it to the original spec:
- Every ambient and parked vehicle in town is rideable (enter/exit,
  drive with the existing car handling, touch + keyboard).
- Carjacking: run in front of a moving car to make it stop, then take
  it; the driver gets out and flees. Tie into the existing Noise
  system — stealing a car is loud, cops react at Noise >= 50.
- Before the skill: vehicles not rideable, prompts say why.
Regression check: car-skill grant + town-driving gate.

### A14-remainder. Tutorials, full flow
1.26 shipped level-start banners and power-unlock hooks. Finish:
- First 5 levels tutorial-ish: how to play, the 2 currencies,
  shooting, changing weapons, heal + setting the active skill.
- Touch wording matches the touch buttons (dynamic SKILL button,
  GLIDE hold) — no keyboard-only text on phone.
- Superpower tutorials fire exactly once on first unlock (verify;
  regression check).

### Missing regression checks from 1.26
Add the ones the 1.26 report lists as not added: street/sidewalk
alignment across the whole town (A1), track course continuity —
pieces connect position/rotation around the course (C1), boss phases
+ glide grant (B1). C3 finish: car and tutorial unmissable —
signage/prompts at the Track Lot and on the course naming both.

---

## Part 2 — asset-sourcing (Sketchfab)

Sketchfab rule for every model: converted glTF copy at 1K/2K
textures, never Original. Record author + license for every model in
the report credits. Nothing non-commercial-licensed without flagging
it. Normalize consistently: real-world metres, feet on the ground,
common facing direction. Watch the core APK size — every megabyte of
growth accounted for in the report; downscale textures before they
land, not after.

### A4. Ambient people models
The models used for ambient people suck (Jesse's words). Replace/
upgrade town NPC models with real, varied character models (walk
animation if the model has it). NPC behaviour (routes, flee, chatter,
cop logic) must keep working.

### A5. Guns low poly
Every gun the player holds must be a real, good-looking model — the
early/primitive guns are the problem (Winchester, M170, AK-47 are
already real). Upgrade the rest. Report viewmodel triangle counts.

### A6. Arms not holding the gun
First-person arms must actually grip the gun — per-weapon position
and rotation so hands are on the grip/forend, for every weapon.
Verify per weapon, not just the default.

### A7. Character model
The player character model sucks. Replace with a real character
model. Keep the survivor identity (blue star) readable.

### A12. Better early-content models
Stage-1 zombies, the shack, and the level-3 shack interior are still
primitive. Upgrade to real models. Gameplay and layout stay; only
the look changes. (The shack door/interior geometry is settled —
model swap only, do not redesign the shack.)

### B1-animation. OpenClaw real animation
1.26 gave OpenClaw a two-phase telegraphed-charge fight AI in code.
He still has no real animation. Source/build an animated OpenClaw
(move, attack, hit-react, death) driven by the existing AI. Fight
must stay winnable with gun + fireball and still grant glide on
kill. Do not regress roof gun fire. This changes tower pack content
→ tower pack version 2, rebuilt + load-verified, manifest values in
the report.

### A15. Later — NOT in 1.27
Planes, tanks, helicopters stay later. Do not build them.

---

## First live A/B core update
1.26 built the A/B update system; it has never carried a real update.
This release proves it: alongside the 1.27.0 APK, produce a **core
update pack** that takes a 1.26.0 install to 1.27.0 in-game.
- The pack MUST contain `res://core_update_manifest.json` listing
  every changed script/resource file — 1.26 proved script override
  only applies when changed resources are force-reloaded with
  CACHE_MODE_IGNORE from that list. A pack without the list is a
  broken update; do not ship one.
- Report the core manifest entry (name, version 1.27.0, sha256,
  bytes, min_apk_version) for Playto to deploy.
- Headless proof: mount the update pack over the 1.26.0 resource
  set, force-reload via the manifest list, observe new behaviour
  (e.g. a changed constant/function from this build). Report the
  evidence. If it does not work, report BLOCKED with evidence — the
  APK still ships; the update pack does not get faked.

## Tests (must all pass, 0 failed)
- FULL suite (21 suites at v1.26.0) with
  `timeout 300 <godot> --headless --path . --script res://tests/<name>_test.gd`
  for every suite. `pack_test.gd` needs `GODOT_BIN` set. Record
  per-suite counts in the report.
- New checks at minimum: companion follow/attack/retrieve (A8),
  special-currency total math (A13), car-skill grant + gate (A9),
  tutorial triggers fire once (A14), street/sidewalk alignment (A1),
  track continuity (C1), boss phases + glide grant (B1), core-update
  pack mount + force-reload proof.

## Export + verify (you build AND export everything yourself)
- Core APK **1.27.0 / versionCode 31**, exported with
  `tools/run_zcorpse_export.py` (read it first for env vars; clear
  /tmp scratch first; gate is 430MB — do not raise it). Verify with
  `aapt2 dump badging` if your host can run it; if it cannot (the
  1.26 builder's aarch64 host could not), say so plainly and verify
  with apksigner — Playto re-verifies with aapt2 either way.
- Rebuild any pack whose content changed with
  `tools/build_packs.py`, load-verify headless (load pack,
  instantiate a resource from its `res://` path). `.pck` files do
  NOT go in git. Report manifest entries exactly.
- Sizes vs baselines above; every megabyte accounted for.
- Do NOT fake an APK, a pack, or an update. Failures go in
  `docs/handoff/v127-BLOCKED.md` with the exact failure.

## Done means
1. Playtest amendment items addressed (once landed).
2. A8 companion follows, barks, attacks, retrieves, never dies.
3. A11 at least two random event types, no soft-locks.
4. A13 special currency placed, math documented and exact, B3 listed.
5. A10 police station + store interiors enterable, two-gate rule held.
6. A9 full carjacking incl. moving cars + driver flee + Noise.
7. A14 full tutorial flow, touch wording correct.
8. A4/A5/A6/A7/A12 models upgraded with credits — or per-item
   BLOCKED with evidence if sourcing is impossible in your setup.
9. B1 OpenClaw animated; tower pack v2 if content changed.
10. First A/B core update pack produced with file-list manifest and
    headless proof — or BLOCKED with evidence.
11. All 21 suites + new checks pass, 0 failed.
12. Version bumped; APK exported + verified; packs built +
    load-verified; manifest values in the report. Playto re-verifies
    after you push.
13. Committed and pushed to `origin/main`. Nothing local-only.
14. Handoff report at `docs/handoff/v127-report.md`: per-section
    changes, model credits + licenses, sizes vs baselines, manifest
    entries, per-suite counts, exact commands. If stuck,
    `docs/handoff/v127-BLOCKED.md`.

## Rules
- Read the code before you change it. Never guess a function name or
  a file path.
- No stubs, no fakes, no placeholders. No removing features.
- Sketchfab: converted glTF 1K/2K, never Original; author + license
  recorded; flag non-commercial licenses.
- If a listed file is missing in your clone, stop and write BLOCKED.
  Never re-download, substitute, or fake a model.
- When done, tell Jesse only: "Build pushed — tell Playto to verify."
  If blocked: "Build blocked — the report is in the repo, tell Playto
  to look."

---

## Playtest amendment (Jesse on v1.26.0, Dec 11, 2026)

Findings land here as Jesse plays. The build starts when Playto
confirms this section is complete.

### P1. First five stages: one wave each
Jesse: "the first 5 stages before free roam need to be 1 wave each,
it takes too long to get to the real game." Today levels 1–5 run
5/6/6/8/10 waves (35 total) before town free roam unlocks. Change
`target_waves` for the five wave levels in `levels.gd` to 1 each.
Keep each stage's identity (layout, zombie mix, tutorial beats from
A14) — the stage teaches its lesson in one wave and moves on.
Difficulty ramp across the five stages comes from the mix, not wave
count. Update any test that asserts the old wave counts; add a check
that the five pre-roam stages each have exactly 1 wave.

### P2. Heal rate is perfect — do not retune
Jesse on 1.26.0: "Heal rate is perfect." `HEAL_HP_PER_SEC = 8.0`
stays exactly as shipped. No tuning pass on heal in this build.

### Amendment complete — builder cleared to start (Dec 11, 2026)
Jesse: he can't test the rest until the wave fix goes through — free
roam takes too long to reach. So P1 shipped immediately as **v1.26.1**
(Playto's patch: five stages at 1 wave each, versionCode 31) and
Jesse tests everything else in 1.27. Consequences for this brief:
- P1 is DONE. Do not redo it; verify the five stages still read
  `target_waves: 1` and add the regression check from P1.
- **1.27.0 is versionCode 32** (31 went to the 1.26.1 patch).
- The A/B core update pack now takes **1.26.1 → 1.27.0**.
- Heal rate stays 8.0 (P2). Everything else in this brief stands.
