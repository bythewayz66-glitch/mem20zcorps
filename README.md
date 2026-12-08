# ZCorpse — 3D zombie survival game

A playable **3D first-person zombie survival game** set at Gabe's
WaterShack in La Jara, Colorado. Built with **Godot 4.7.2** (standard,
non-C#), **landscape 1280×720**, dark zombie-green on black. TV-MA.

You are Jesse, a survivor at the shack. Zombies shamble in from the dark
past the fence. Survive the waves, collect tokens, spend them on upgrades
between waves, and clear each level to unlock the next one on the map.

## Opening splash (Jesse's direction, exact)

1. Screen fades in from black.
2. Glowing red blood runs down from the center of the screen, about halfway
   down — animated drip streaks with a growing pool and falling drops.
3. The blood spells out **"Z-Corps"** — the letters reveal top-to-bottom
   through a wobbly wet edge (canvas-item shader) as if written by the blood.
4. Once the full "Z-Corps" is there, it **burns** — ember flicker, charring,
   rising ember particles — and fades to soft green **"mem20"**, which holds
   and pulses gently.
5. Then into the title screen. Tap anywhere to skip.

Implemented in `splash.gd` / `splash.tscn` (scripted timeline, no video,
no static image). Runs as the project's main scene and hands off to
`main.tscn` when the sequence ends. Adapted for landscape.

## Title screen (`main.gd` / `main.tscn`)

ZCORPSE logo + a short story blurb, then exactly three big buttons:

- **NEW GAME** — fresh run from wave 1, score 0, clears the previous run save.
- **CONTINUE** — resumes the latest autosave (level, wave, score, kills,
  health, ammo). Greyed out with "NO SAVE YET" when no run save exists.
- **WORLD MAP** — the level map (see below).
- **OPTIONS** — the options screen (see below).

## How to play

### Controls

- **Desktop:** WASD move, mouse look, left-click fire, R reload, Shift
  sprint, Space jump, 1/2 switch weapon, V cycle view, Esc pause.
- **Android touch:** left virtual joystick to move, drag on the right side
  of the screen to look/aim, FIRE / RELOAD / JUMP on-screen buttons.

### Views (VIEW button in the HUD, cycles 1 → 2 → 3 → 1)

1. **3D FIRST PERSON** (default) — FPS with a viewmodel gun and arms.
2. **3D THIRD PERSON** — camera behind/above Jesse; his full model (body,
   head, gun, hat) is visible and animated (walk swing + aim pose).
3. **2D** — top-down orthographic view, twin-stick style: move with the
   stick/WASD, aim with the right side / mouse, shoot toward the aim
   direction.

Switching views never resets the wave, health, ammo, score, or tokens.

### Waves, zombies, tokens

- Wave N spawns more, faster, tougher zombies than the last; they shamble
  in from the dark edges of the arena and attack the fence first, then you.
  Headshots deal double damage. Zombies groan (distance-based volume),
  flash red when hit, and fall and fade when killed.
- A short breather between waves shows a "WAVE N" banner, a SHOP button,
  and START NOW. Clearing a wave pays a bonus (100 × wave).
- Killed zombies drop **tokens** (gold, spinning). They magnet-pull to you
  within 4 m and pop with a sound + HUD counter tick. Tokens persist in
  the save across runs — one wallet, one Jesse.

### Weapons

- **Pistol** (start): 34 damage, 12-round mag, fast reload.
- **Shotgun** (unlock in the shop for 150 tokens): 6 pellets, big spread,
  6-round mag, slow reload.
- **SMG** (unlock in the shop for 200 tokens, 1.3.0): very fast fire,
  30-round mag, short range. Switch with 3 or the WPN button.
- **Hunting Rifle** (unlock in the shop for 300 tokens, 1.3.0): 120
  damage, 90 m range, slow fire, 5-round mag. Switch with 4 or the
  WPN button. The gun in Jesse's hands changes shape per weapon.
  Switch with 1/2/3/4 or the HUD WPN button (touch) — the old "weapon
  button" is now a real WPN button that cycles your weapons.

### Upgrade shop (between waves + pause screen)

Every upgrade costs tokens, has levels with rising costs, and really
changes gameplay. All purchases persist in the save.

- **CHARACTER STATS** — max health (+25/level), move speed (+8%/level),
  health regen (0.6 HP/s/level).
- **WEAPONS** — pistol/shotgun/SMG/rifle damage, fire rate, magazine
  size, reload speed; shotgun, SMG and rifle unlocks.
- **DEFENSE (1.3.0)** — Auto-Turret (shoots zombies on its own, second
  turret at Lv 3), Electric Fence (8 damage/s per level to zombies
  chewing the fence, blue crackling wire), Land Mines (+3 per level,
  refilled every wave, they explode under zombies and hurt everything
  nearby), Fence Repair (instantly repairs every fence segment to full
  HP — even broken ones stand back up — and +20 max HP).
- **AVATAR** — outfit colors/skins and hats (Cap, Beanie, Helmet) that
  visibly change Jesse: viewmodel arms + shirt/pants in first person,
  full body + hat in third person and top-down.
- **HOME (the shack)** — fence HP (+60/level per segment, visible damage
  darkening), barbed wire (damages fence-chewing zombies), spike traps
  (visible strips inside the fence that hurt crossing zombies), brighter
  porch lights (bigger light radius, fog pushed back).

### World map (`world_map.gd` / `world_map.tscn`)

A dark stylized map of La Jara and the WaterShack area with 5 connected
level nodes, a road, and a "YOU ARE HERE" marker. Tapping an unlocked
node starts that level. Levels unlock in order; locked ones show a lock
and can't start. Each node shows best wave / best score / stars (1–3,
by health remaining at level completion).

1. **The WaterShack Yard** — the starting arena, always unlocked (5 waves).
2. **The Front Yard & The Fence** (6 waves).
3. **The Shack Interior** (6 waves, tight indoor arena).
4. **Main Street, La Jara** (8 waves, street with buildings and cars).
5. **The Road** (10 waves, open ground, derby car wreck).

Each level has its own look, lighting/mood, zombie mix, speed/count/HP
tuning, and layout built from the shared prop kit. Finishing a level
(surviving its final wave) unlocks the next. New Game starts at Level 1;
Continue resumes your latest save (level + wave).

### Options (`options_panel.gd`)

All controls work immediately in-game and persist to disk
(`user://zcorpse_options.json`):

- **VOLUME** — master volume (real master bus).
- **MUSIC** — music volume (own Music bus; ambient drone).
- **SFX** — sound-effects volume (own SFX bus; gunshots, groans, pickups,
  UI clicks).
- **LOOK** — look sensitivity slider + vibration toggle (Android vibrate
  on damage).
- **GFX** — shadows on/off, glow/bloom on/off, anti-aliasing Off/2x/4x/8x,
  **Brightness slider (0.5–2.0, default 1.0)** — scales sky ambient, red
  moon, tonemap exposure, fog and every porch/yard light live. The 1.2.0
  defaults are much brighter than 1.1.0 even before touching the slider
  (ambient 0.45→1.0, moon 0.6→1.2, fog ~40% thinner, porch lights
  1.2→2.2 base energy with longer range).
- **QUALITY** — Low / Medium / High / Ultra presets that apply a real
  bundle (viewport resolution scale, MSAA, shadows, glow, particle
  counts). Changing a GFX toggle sets the preset to "Custom".
- **Reset Save Data** — two-tap confirm, wipes save + options.

### Saves

- `user://zcorpse_save.json` — tokens, upgrades, avatar, unlocked level,
  best wave/score/stars per level, and the run autosave (written at the
  start of every wave; cleared on death or level completion).
- `user://zcorpse_options.json` — all options above.

## Project layout

```
~/workspace/zcorpse/
  project.godot       app name ZCorpse, landscape 1280x720, GL Compatibility
  splash.gd/tscn      opening blood → Z-Corps → burn → mem20 sequence
  main.gd/tscn        title screen (New Game / Continue / World Map / Options)
  world_map.gd/tscn   La Jara level map, 5 nodes, unlock progression
  game.gd/tscn        the game: arena, waves, fence, HUD, shop, pause, game over
  player.gd           FPS/TPS/top-down player, weapons, avatar, movement
  zombie.gd           box-built zombie AI (walk / attack fence / attack / die)
  token.gd            magnet token pickup
  levels.gd           the 5 level definitions (tuning, mood, layout)
  shop_panel.gd       upgrade shop (stats / weapons / avatar / home)
  options_panel.gd    options screen (volume / music / sfx / gfx / quality)
  game_options.gd     options persistence + real audio buses + quality presets
  save_data.gd        save/load, run autosave, reset
  audio_gen.gd        all sound generated procedurally (no audio files)
  input_setup.gd      keyboard actions registered in code
  pause_keys.gd       Esc pause that works while the tree is paused
  icon.svg            zombie-green Z mark (project icon)
  export_presets.cfg  Android preset: com.zcorpse.app, 1.4.0 (code 5)
  android/            installed Android build template (generated by Godot)
```

## Android build

- Package `com.zcorpse.app`, version 1.4.0 (code 5), target/compile SDK 36,
  min SDK 24, arm64-v8a, landscape, debug-signed.
- Kilnz props (1.4.0) — the shack, fence, tire pile and cars are Kilnz GLB
  models now (built with the Kilnz DSL + DeepInfra English briefs), wired
  in with the original collision kept invisible underneath. Headless
  checks: tire 11/11, fence 21/21, shack+car 26/26. The fence-break
  collision toggle was fixed in the same pass: Godot 4.7 removed
  CollisionObject3D.disabled, so break/repair now zeroes/restores the
  body's collision layer + mask.
- Debug APK: `/home/hatch/workspace/zcorpse-debug.apk` (~28 MB, signed,
  verified v2+v3). Install with `adb install zcorpse-debug.apk`.
- Toolchain (all under `~/workspace/tools/`): Godot 4.7.2
  (`tools/godot/Godot_v4.7.2-stable_linux.x86_64`), export templates
  4.7.2, Temurin JDK 17 (`tools/jdk`), Android SDK (`tools/android-sdk`:
  platforms android-35/36, build-tools 35.0.0/36.1.0, platform-tools,
  cmdline-tools), Gradle 8.11.1 (staged in `~/.gradle`).
- Rebuild: `python3 ~/workspace/tools/run_zcorpse_export.py`
  (runs Godot headless with `--install-android-build-template --export-debug`).
  It reads the VM's egress proxy from the environment at runtime for Gradle;
  no credential is written to any file.
- Editor settings point at the SDK/JDK above
  (`~/.config/godot/editor_settings-4.7.tres`).
- Headless smoke test (34 checks: save round-trip, quality presets, player
  spawn, zombie spawn + movement, shooting damage, token pickup, wave
  advance, shop purchase, view cycle, autosave, game over, title Continue
  state, world map load): `/tmp/zcorpse_test.gd`, run with
  `godot --headless --path ~/workspace/zcorpse --script /tmp/zcorpse_test.gd`.
  Last run Dec 7, 2026: **34 passed, 0 failed**.

## Known notes

- The export uses the prebuilt-template path (`gradle_build/use_gradle_build=false`).
  The Gradle path does not work on this VM: the sandbox intercepts TCP
  connections from Java processes, so the Gradle daemon's loopback handshake
  fails ("Could not receive a message from the daemon", client reads the
  sandbox policy text instead of the daemon greeting). The non-Gradle export
  produces a byte-identical-quality debug APK without Gradle.
- All sounds are procedurally generated (sine/noise math in `audio_gen.gd`) —
  functional, but placeholder-quality; no real recordings yet.
- Release build still needs: a release keystore (generate with `keytool`,
  keep it safe — the debug keystore at
  `~/.local/share/godot/keystores/debug.keystore` is NOT for release) and
  a Play Store listing. The Episode 1 video file is not bundled; there is
  no video playback in the game build.
- Not a git repo — nothing committed. `git init` + first commit whenever
  Jesse wants it tracked.
