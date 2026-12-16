# ZCorpse 1.30.0 / code 37 — handoff (finished + exported)

Date: 2026-12-15 (Playto, at Jesse's order "Finish and export 1.30")
Base: 9ad9efd (Iceman WIP) + this finish pass. Jesse's playtest gate.

## 1) 1.29 visual fixes — self-verify
Code-verified per Iceman's WIP report (gun/zombie/building normalization,
NPC anim, darkness/clouds, HUD, CAR LOCKED, waypoint, pack retry).
Not visually verified headless — Jesse's phone is the visual gate.
One real bug found+fixed this pass: _event_complete checked layout
names "event_supply_run"/"event_lost_cache" that don't exist (actual:
event_supply/event_cache), so event-complete dialogue never fired.

## 2) A9 carjacking
As WIP: traffic vehicles carjackable when car skill unlocked, driver
flees, Noise +35. Partial named: no occupancy system for parked props,
no dedicated police escalation beyond Noise/cops, shared driving model.

## 3) OpenClaw machine voice — DONE
Real generated audio for oc-2-01..07 (audio/openclaw/*.ogg, deep male
voice, pitch/echo machine processing), wired in _say_dialogue with text
banner intact. oc-2-08 is Jesse's line, text only.

## 4) A14 tutorial/touch
Tutorial covers movement/fire/interact/waypoint/packs (WIP). Touch
reachability on real phone sizes: Jesse playtest item, not claimed.

## 5) Batch 2 dialogue — 46/51 wired
Recount correction: WIP report's "33 wired" was wrong; actual wired
before this pass was 18. This pass wired: ev-2-01..04,07..11 (+05/06/12
fixed), tw-2-12/13/14 PA, oc-2-02..08, pl-2-01..06, tr-2-02/04/05,
plus a dialogue queue so sequential lines don't overwrite each other,
and fireball can now hit OpenClaw (was zombies-only).
Still unwired, honestly: tw-2-07..11 (hider lines). Tower "hiders" are
dormant zombies, not living NPCs — no truthful hook exists; wiring
"Don't shoot, I'm alive" to a waking zombie would be wrong. Needs a
living-hider NPC system (design call for Jesse) or line retirement.

## 6) Police station polish
Exterior GLB parsed: 1 mesh/1 node but 30 material primitives; plot
elements (grass/asphalt/cars/trees) own dedicated materials, so
offline plot-stripping with pygltflib IS feasible — deferred, not
impossible: blind mesh surgery the night of Jesse's playtest gate,
with no visual verification, risks a broken station. Recommend as
1.31 item with phone screenshot check.
Interior runtime merge + log line present (game.gd _merge_static_meshes).
Credit crack fixed: docs/MODEL_CREDITS_1.28.md lacked the vinish.dev
CC BY 4.0 police entry that main.gd's fallback had — if the .md packs,
in-game credit was missing. Now in both.

## 7) A10 remainder
Store interior: BLOCKED (not staged anywhere in repo; not substituted).
hospital_props/subway_counter licenses: VERIFIED from Sketchfab
license.txt in original downloads — both Sketchfab Standard, commercial
use allowed (theskig / cjpcpc). Recorded in MODEL_CREDITS_1.28.md.
Neither is placed; both now excluded from APK preset (were shipping as
~5.9MB unused payload). Subway trade-dress warning recorded.

## Verification (Dec 15, 2026)
- All 23 test suites green. Counts: ambient 40, boss 42, car 56,
  fence 0-fail (exit 0), floor2 59, floor3 89, floor4 66, floor5 64,
  gun 0-fail, pack 51, realmap 32, roam 0-fail, roof 46, shack_car
  0-fail, swap 40, tire 0-fail, token 4, tower 43, track 39,
  update_system 52 (incl. version match 1.30.0/code 37),
  v127_regression 27, v128_regression all-pass, zombie 0-fail.
  Three first-run failures were harness/stale-test, not game code:
  pack_test + update_system_test need GODOT_BIN set (default path
  doesn't exist on this machine); swap_test night checks predated the
  A3 readable-night palette and only failed when run at night MST —
  test updated to the shipped palette.
- Headless boot to title clean (exit 0, no script errors).
- APK: zcorpse-v1.30.0.apk, 437,913,984 bytes (1.29.0: 440,248,743;
  -2,334,759 despite +voice audio, from excluding unused
  hospital_props/subway_counter). aapt2: com.zcorpse.app,
  versionCode 37, versionName 1.30.0. apksigner verify: v2+v3 true,
  1 signer. Installs over 1.29.0. APK contents checked: OpenClaw
  voice streams present, hospital_props/subway_counter absent,
  MODEL_CREDITS .md not packed (in-game fallback credits display,
  incl. vinish.dev CC BY 4.0).
- Dropbox: uploaded as /zcorpse-v1.30.0.apk (1.29.0 APK left in place).

## Untracked files surfaced, not deleted
models/buildings/police_station_exterior_*.jpg (+ .import files) are
Godot-extracted duplicates of textures already embedded in the GLB
(tracked copies exist as police-exterior_*.jpg). Left untracked and
untouched; ~130 KB packs into the APK, as it did in 1.29.

## Jesse playtest checklist (phone settles these)
1. 1.29 visual fixes: gun scale, zombie bodies, fences/buildings
   grounding, track access, NPC animation, night darkness, green
   clouds, HUD overlaps, CAR LOCKED banner.
2. Waypoint: tap minimap, marker + distance, clears on arrival.
3. Tower/track pack download on real network.
4. Carjacking: traffic car/truck/motorcycle/bike, driver flees,
   Noise jump, cops turn at Noise >= 50.
5. OpenClaw voice on roof (oc-2-01..07) + fireball hitting OpenClaw.
6. Dialogue: event briefings, tower PA lines F3-F5, Playto barks,
   track crash/lap lines.
