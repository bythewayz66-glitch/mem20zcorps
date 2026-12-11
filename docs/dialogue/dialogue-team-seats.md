# ZCorpse dialogue team — all five seats (completed Dec 11, 2026)

Jesse: "Finish the dialog team" (Dec 11, 2026). Dialogue Writer
(Dec 9) and Radio Host (Dec 11) were already greenlit; this file
specs the remaining three seats and records their first
deliverables. Shared rules for every seat: Saints Row 2 tone, real
La Jara streets and places only, zombies never talk, **only Jesse
approves the lines**.

## Seat 1 — Narrative Director
**Owns:** story vision, tone, themes, the arc. Final say on story
questions (under Jesse).
**First deliverable: the story bible (v1, for Jesse's approval).**

- **Premise.** La Jara, Colorado — Jesse's real town, real streets
  (Main, Walnut, Broadway, 3rd) — after the dead got up. Jesse is
  not a chosen one; he's the guy who stayed. The town is small,
  everybody knows everybody, and that is the whole emotional
  engine: every zombie used to be somebody.
- **Tone.** Saints Row 2: grief and absurdity in the same breath.
  People joke because the alternative is screaming. The humor is
  never at the town's expense — La Jara is loved, even by the
  people fleeing down Main Street.
- **Arc.** Five short stages teach survival (the shack, the first
  streets) → free-roam town (the real game: neighbors, cops,
  noise discipline, the track, events) → the Opencode tower (the company
  that ran things, floor by floor: employees, execs, guards,
  board, monsters) → the roof: OpenClaw, the machine left in
  charge. Beating it doesn't cure the world; it gives the town
  its sky back (glide = freedom earned, literally).
- **Factions.** Survivors (neighbors — scared, funny, loyal);
  Police (friendly under Noise 50, hostile over it — order that
  still works if you respect it); the Tower (corporate dead,
  worse the higher you climb); KZED (the voice that never
  stopped broadcasting).
- **Playto.** The companion dog. She follows, barks, fights,
  fetches. She is never killed, never a joke at her expense, and
  nobody explains her — she's just there, the way she always was.
  NPCs may greet her by name.
- **Rules.** Zombies never talk. Real places only. Jesse is
  addressed by name — the town knows him. No line mocks Jesse's
  family, his pets, or the town itself. Commercials are Jesse's
  projects and proud of it.

## Seat 2 — Narrative Designer
**Owns:** where story and dialogue live in the game — triggers,
placement, pacing. Works with the builder briefs; designs, does
not write final lines.
**First deliverable: dialogue placement map (v1).**

| Surface | Content | Trigger | Status |
|---|---|---|---|
| Town NPCs | Ambient/scared/fleeing barks | Proximity + Noise + zombie distance | Batch 1 approved (50) |
| Cops | Friendly / turning hostile / hostile barks | Noise <50 / crossing 50 / ≥50 | Batch 1 approved |
| Car radio | KZED host segments + 12 commercials | Driving (town + track), rotation | Approved; wiring in 1.28 |
| Event levels | Supply Run / Lost Cache briefings + completion lines | Town triggers (TALK TO LOCAL / INSPECT CACHE) | **Batch 2 needed** |
| Tower floors | Floor-entry lines, hider survivors, captain/board taunts | Floor entry, hider discovery | **Batch 2 needed** |
| OpenClaw | Boss taunts by phase (telegraph/charge/enrage/death) | Boss AI phase changes | **Batch 2 needed** |
| Playto | NPC greetings to Playto; Jesse's call/retrieve lines | Companion proximity, token retrieve | **Batch 2 needed** |
| Tutorials | First-5-level teaching lines | Level start, first unlocks | In 1.28 scope (A14) |
| Shop | Shopkeeper lines for currency shop | Shop UI open/purchase | **Batch 2 needed** (with A13 UI) |
| Track | Track Lot signage/host lines | Track entry, race events | **Batch 2 needed** |

Pacing rules: barks never interrupt combat-critical audio; radio
never interrupts barks; no line repeats within 60 seconds; story
lines (tower, boss) fire once per save unless Jesse says otherwise.

## Seat 3 — Story Editor
**Owns:** continuity against the bible. Audits every batch before
it reaches Jesse; flags contradictions, wrong street names,
tone breaks, rule violations.
**First deliverable: continuity audit of approved material.**

- Barks Batch 1 (50 lines): **pass.** Real streets/places only
  (Main, Walnut, Broadway, 3rd, Conoco, Subway, Circle K, Police
  Department, water tower, church). Cop lines respect the Noise-50
  rule. Zombies don't talk. Jesse addressed by name. No rule
  violations found.
- Radio Batch 1 (12 spots + 6 segments): **pass.** All spots are
  Jesse's projects; station identity consistent (KZED 104.7);
  ad-12 Playto spot respects the Playto rule (warm, never mocked).
- Continuity questions — RULED by Jesse Dec 11, 2026: (1) NPCs
  know Playto by name: yes. (2) Tower company name: **Opencode**
  (matches bark-1-15, "It used to work at Opencode"). (3) OpenClaw
  voice: **machine voice, yes** — taunts ship with real generated
  machine-voice audio, text shown alongside.

## Seat 4 — Dialogue Writer (existing)
Owns the actual lines. Batch 1 barks approved Dec 9, 2026.
**Next: Batch 2** per the placement map (events, tower, boss,
Playto greetings, shop, track) — drafted only after Jesse
approves the bible + map above.

## Seat 5 — Radio Host (existing)
Owns KZED 104.7. Batch 1 approved Dec 11, 2026 as written;
wiring in the 1.28 brief. New spots only on Jesse's say-so.
