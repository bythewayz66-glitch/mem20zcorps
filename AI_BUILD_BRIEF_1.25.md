# AI BUILD BRIEF — ZCorpse v1.25.0: content packs (tower + track downloadable)

## Note
Deferred from 1.24: Jesse ordered the APK size fixes first (Dec 10, 2026),
so this packs build follows after v1.24.0 lands. Start from latest `main`
then; the version numbers below already assume 1.24.0 is in.

## Goal
Stop the APK from growing with every level. Split the two biggest
self-contained chunks — the tower and the race track — into downloadable
content packs, so the core APK shrinks and future levels (police station,
stores, event levels) follow the same pattern instead of bloating the
install. Jesse approved packs and chose the split: the tower gets its own
pack, the track gets its own pack.

## Starting point
- Start from latest `main` (v1.24.0, versionCode 27). Work on `main`
  directly, one build, then push.
- Bump `export_presets.cfg` to versionName **1.25.0**, versionCode **28**.
  (`version/code`, `version/name`. Version bumps live in `export_presets.cfg`
  only — never in `project.godot`.)

## The problem (verified, read it before you change it)
- The APK is 509 MB at ~20 minutes of game. v1.23.0 proved the one-setting
  fix does not work: flipping `vram_texture_compression/for_mobile=true`
  changed the APK by -4,096 bytes (byte-identical to the builder's 1.22
  export). The flag alone does not re-import textures, so it cannot shrink
  anything. v1.24.0 applied the real fixes (VRAM import, unused audit,
  downscale) — packs are the delivery half of the same size plan.
- The export runs on a 512 MB tmpfs (`/tmp`); past ~500 MB the export
  itself fails. The core APK must get smaller, not just stop growing.
- The game builds its arenas in code, not in per-level scenes. Levels live
  in `levels.gd` (TOWN_INDEX 5, TOWER_F1–F4 6–9, TRACK_INDEX 10,
  TOWER_F5_INDEX 11, ROOF_INDEX 12). Entry points in `game.gd` set
  `GameSave.launch_level` (tower door ~2499, roof ~2515, track lot ~2541).
  Models load at runtime by `res://` path (`load("res://models/...")`,
  swap table in `town_swap.gd`, `models/swap/_report.json` with 143
  entries). That is what makes packs possible: a resource that lives in a
  loaded `.pck` resolves through the same `res://` path as one in the APK.
- Code is small; models/textures are the size. Only the model/texture
  files move into packs — all `.gd` code stays in the core.

## What to build

### 1. Pack split (derive it, do not guess it)
- **tower pack** — everything ONLY the tower uses: tower floors 1–5 and
  roof (levels 6–9, 11, 12), OpenClaw boss models/textures, floor decor
  (leather chairs, boardroom table, paintings, monster models), tower-only
  textures.
- **track pack** — everything ONLY the track uses: level 10, the Sanremo
  (`sanremo_70`, including the parked showpiece at Track Lot 108,0,62),
  track props and track-only textures.
- **core keeps** — levels 0–5 (waves, shack interior, Main Street, town
  roam), player, guns, zombies, NPCs/cops, town models and textures, and
  anything BOTH packs use (shared files stay in the core, never duplicated
  into a pack).
- Derive the file lists from `town_swap.gd` (swap table + placements),
  `models/swap/_report.json`, `tower_consts.gd`, the track code, and the
  level builders in `game.gd`. Record the final per-pack file lists in the
  report. If a file's owner is ambiguous, keep it in the core.

### 2. Pack building (reproducible, in the repo)
- Add export presets + a build script (e.g. `tools/build_packs.py`) that
  build `tower.pck` and `track.pck` from the repo with pinned commands
  (Godot 4.7.2, exact CLI flags recorded in the report). Anyone must be
  able to rebuild byte-identical packs from a clean checkout.
- `.pck` files do NOT go in git — they are build outputs, like the APK.

### 3. Core APK shrink
- The Android preset's `exclude_filter` excludes the tower-only and
  track-only resource files, so the core APK ships without them. Record
  the core APK byte size against the 1.22.0 baseline (509,452,602 bytes)
  and the 1.24.0 size.

### 4. Pack manager + update system (new `pack_manager.gd`)
- **Manifest:** the game fetches a pack manifest (JSON) from
  `https://mem20.com/zcorpse/packs/manifest.json` (const in code; the
  server deploy is Playto's step, not yours — see §5). Manifest schema:
  per pack — `name`, `version`, `url`, `sha256`, `bytes`.
- **Local state:** installed pack versions + hashes, stored in the save
  data (`save_data.gd` / `GameSave`) or a `packs.json` under `user://`.
- **Gating:** tower door, roof, and track-lot entry check the pack first.
  Pack present + current → `load_resource_pack` and enter. Pack missing
  or stale → download it (progress UI, cancellable), verify sha256,
  install atomically, then enter.
- **Offline:** pack missing and no network → entry is blocked with a
  clear message ("Tower pack not downloaded — connect to download it").
  The core game (levels 0–5, town roam) keeps working with no pack.
- **Updates:** on launch, fetch the manifest; a pack whose manifest
  version is newer than the installed version re-downloads. Never
  silently delete a working pack.
- **Server split:** you do NOT deploy to jnet1 and do NOT touch the
  server. You verify locally (local HTTP server or file manifest) and
  document the exact deploy layout (files + manifest) so Playto can put
  it on mem20.com and verify it live.

### 5. Server (what it is, for the record)
- Yes, packs need a server and an update system — that is this build.
  The server is mem20.com on Jesse's jnet1 (already running, no new
  service or cost): static `.pck` files + `manifest.json` behind the
  existing web server. The in-game updater is the manifest check above.
  Core APK updates still come the way they do now (sideload link).

## Tests (must all pass, 0 failed)
- New `tests/pack_test.gd` covering: manifest parsing (valid + malformed),
  version comparison (newer / same / older), sha256 verification (good +
  tampered), entry gating (tower/track entry blocked without the pack,
  allowed once the pack is loaded), and pack loading (build both packs,
  load them headless, instantiate a tower resource and a track resource
  from their `res://` paths).
- Run the FULL suite (19 suites at v1.24.0, plus the new pack checks) with
  `timeout 180 <godot> --headless --path . --script res://tests/<name>_test.gd`
  for every suite. All 0 failed. Record per-suite counts in the report.

## Export + verify (you build AND export the APK yourself)
- Reassemble the export templates from the repo's `export-templates/`
  (split 50MB pieces — follow `export-templates/README.md`, then
  `sha256sum -c SHA256SUMS.txt`) into your Godot export-templates dir, run
  the export with `tools/run_zcorpse_export.py` (read it first for its env
  vars: `GODOT_BIN`, `JAVA_HOME`, `ANDROID_SDK_ROOT`, `ZCORPSE_OUT_APK`),
  and verify the APK yourself with `aapt2 dump badging` (versionCode 27→28,
  versionName 1.25.0, byte size). Record the exact commands and their output
  in the report, including the core APK size vs the 509,452,602-byte baseline
  and both `.pck` sizes.
- Build both packs with your new script and verify they load: headless run
  that loads each pack and instantiates one resource from it. Record the
  commands and output.
- Do NOT fake an APK or a pack. If the export or pack build fails, write
  `docs/handoff/packs-BLOCKED.md` instead of the report, with the exact
  failure, and stop.

## Done means
1. Tower and track each have their own pack; core APK is smaller than the
   509,452,602-byte baseline; shared files are not duplicated.
2. Entering the tower or track downloads (or loads) the right pack, verifies
   it, and plays; missing pack + offline blocks entry cleanly; core game
   plays with no packs.
3. Manifest check on launch updates stale packs.
4. All 19 suites + new pack checks pass, 0 failed.
5. Version bumped (`export_presets.cfg`); core APK exported by you and
   `aapt2`-verified; both packs built and load-verified by you; Playto
   re-verifies after you push.
6. Committed and pushed to `origin/main`.
7. Handoff report at `docs/handoff/packs-report.md`: the per-pack file
   lists, core APK size, both pack sizes, the manifest schema + deploy
   layout, the pack-manager behaviour, per-suite test counts, and the exact
   commands. If stuck, `docs/handoff/packs-BLOCKED.md`.

## Rules
- Read the code before you change it. Never guess a function name or a file path.
- No stubs, no fakes, no placeholders. No removing features.
- If a listed file is missing in your clone, stop and write BLOCKED. Never
  re-download, substitute, or fake a model.
- When done, tell Jesse only: "Build pushed — tell Playto to verify."
  If blocked: "Build blocked — the report is in the repo, tell Playto to look."
