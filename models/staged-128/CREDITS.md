# Staged models for 1.28 integration — Sketchfab sourcing (Playto, Dec 11, 2026)

All CC Attribution (CC BY). Converted glTF/GLB, 1K textures where offered,
never Original. Verified Dec 11, 2026: every model imports clean in
Godot 4.7.2 (`tools/check_staged.gd`). Scales are NOT normalized yet —
several are in centimetre units; normalize (metres, feet on ground,
common facing) at integration. Excluded from the APK export preset
until integrated; remove the exclude entry per model as it lands
(core or pack as appropriate — robot goes in the tower pack).

| Staged path | Brief item | Model | Author | License | Source | Animations verified |
|---|---|---|---|---|---|---|
| npc-granny/scene.gltf | A4 ambient people | Old Village Granny | Imagine (@Imagineis) | CC BY | https://sketchfab.com/3d-models/old-village-granny-0f2d99b04b1c4918a41c3834a0285891 | ArmatureAction_001 |
| npc-mechanic.glb | A4 ambient people | Mechanic Low Poly Character | 00amza (@00amza) | CC BY | https://sketchfab.com/3d-models/mechanic-low-poly-character-81b1d3d665f04345a4c47e5418b8e6ad | mixamo_com |
| npc-kim.glb | A4 ambient people | Kim. low poly character | ukrwebprom (@ukrwebprom) | CC BY | https://sketchfab.com/3d-models/kim-low-poly-character-54a65f4408314f26a442b0e0084a2375 | mixamo_com |
| gun-pistol-new.glb | A5 guns | Low poly pistol animated game ready | Vojin Zivkovic (@vojin-zivkovic) | CC BY | https://sketchfab.com/3d-models/low-poly-pistol-animated-game-ready-146c8df9e24a4afe9c38f17dc42e39d3 | pistol\|gun shoot (includes FPS hand) |
| gun-shotgun-new/scene.gltf | A5 guns | Low Poly Shotgun - Game ready | Koten (@koten) | CC BY | https://sketchfab.com/3d-models/low-poly-shotgun-game-ready-d932d5005daf48bd8ac0897915f02adf | none |
| gun-smg-uzi/scene.gltf | A5 guns | Low-Poly IMI Uzi | TastyTony (@TastyTony) | CC BY | https://sketchfab.com/3d-models/low-poly-imi-uzi-d9f0070b3c924caf8fe47e41881389f0 | none |
| gun-rifle-m4/scene.gltf | A5 guns | Low-poly M4 assault rifle | szaw (@szaw) | CC BY | https://sketchfab.com/3d-models/low-poly-m4-assault-rifle-fb85c455cf374675a1db7988def2d926 | none |
| player-survivor.glb | A7 character | Low Poly Survivor Model | 1Angelika_A (@Angelika_Aduna) | CC BY | https://sketchfab.com/3d-models/low-poly-survivor-model-38dd20dd26b94e318099282d4e7430ba | Idle |
| zombie-animated.glb | A12 early zombies | Low Poly Zombie (Game Animation) | Jerome Angeles (@jeromeangeles) | CC BY | https://sketchfab.com/3d-models/low-poly-zombie-game-animation-9f8f0885b2f94c6890c4debaceac9421 | Idle, Walk, Attack, Death |
| zombie-melee/scene.gltf | A12 early zombies | Zombie Melee - Animated & Game Ready | Tiago Barracha (@tbarracha) | CC BY | https://sketchfab.com/3d-models/zombie-melee-animated-game-ready-05bc4661b32f4497872944d7c8bb7e5d | idle, move, melee attack, lunge |
| shack-cabin.glb | A12 shack | Wooden Log Cabin | donnichols (@donnichols) | CC BY | https://sketchfab.com/3d-models/wooden-log-cabin-21bf3df011b147598cdb43fea839cef7 | none (door separate) |
| shack-furniture.glb | A12 shack interior | Furniture set | Peter Nox (@Peter.Nox) | CC BY | https://sketchfab.com/3d-models/furniture-set-09b8b458fbad4986b6fd44698f5bc6dc | none |
| openclaw-robot-new.glb | B1-animation | Robot | DJMaesen (@bumstrum) | CC BY | https://sketchfab.com/3d-models/robot-93c9ff1cac014cc382e8666c873cdd70 | Anims |

Notes for integration:
- A6 arms-grip alignment rides with the A5 gun swaps (per-weapon grip).
- Pistol model includes an FPS hand — check against the arms rig (A6).
- NPC mixamo clips: confirm which clip is walk vs idle at integration;
  if a clip is not a walk cycle, drive movement by code and use the
  clip as idle, or retarget — do not fake a walk.
- Credits must ship in-game (credits screen / licenses file) per CC BY.
