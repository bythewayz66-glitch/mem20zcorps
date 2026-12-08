# GORETHAX — the Chainbound Devourer (Level 1 boss)

- **Source:** https://sketchfab.com/3d-models/gorethax-the-chainbound-devourer-eb3b33890c1a49e48518ff5728de2c39
- **Author:** Atahan3D (Sketchfab @Atahan3D)
- **License:** CC Attribution (CC-BY). Credited on the title screen:
  "Gorethax boss model by Atahan3D (CC-BY)".
- **File:** `gorethax.glb` (25,377,996 bytes), valid glTF 2.0, generator
  Khronos glTF Blender I/O v4.3.47.
- **Contents:** 1 node (`output_unwrapped`), 1 mesh, 310,507 triangles
  (931,521 indices), 1 material (`BakedMaterial`, double-sided) with two
  EMBEDDED PNG textures (base color + metallic-roughness) — no external
  files needed. NO animations, NO skin, NO cameras/lights. Not a Kilnz
  model; nothing is stripped from it.
- **Model space:** AABB x [-0.95, 0.95], y [-0.89, 0.88], z [-0.48, 0.48]
  — ~1.77 m tall, centered at origin. The boss lifts the instance by
  0.89 so its feet sit on the ground, and scales it 2.5x (~4.4 m tall).
- **Original download (backup):**
  `~/workspace/browser_downloads/sess-458387021/browser-download-20261208T042858.498509559Z-0-gorethax-the-chainbound-devourer.zip`
  (also contains the source texture PNGs).

## Boss rules (boss.gd, wired in game.gd)

- Level 1 only — WaterShack Yard (`layout == "yard"`).
- Spawns at the start of wave 5, then every 5th wave (10, 15, ...).
  One boss at a time.
- HP: 2000 on first appearance (~40x a wave-1 zombie's 50 HP),
  +50% per later appearance (wave 10: 3000, wave 15: 4000).
- Speed 1.0 (slower than a zombie's 1.7). Player damage 35 per swing
  (reach 2.4 m), fence damage 40 per chew (zombie: 12).
- Headshots deal double damage; head height scales with boss scale
  (0.78 * scale).
- No baked animation: walk bob/sway and attack lunge are procedural.
- Death: 50-token shower, +1000 score plus a 100 x wave bonus,
  "GORETHAX SLAIN! +50 TOKENS" banner. Boss health bar shows at the
  top of the screen while he is alive; spawn banner "GORETHAX HAS RISEN".
- Turrets target the boss when he is the nearer threat. Spike traps hurt
  him; mines do not (zombie-only).

## Performance note

310,507 triangles is ~1000x the game's Kilnz props. Import took ~23 s
for the whole project reimport with no errors or warnings; the imported
scene is 13.7 MB plus two compressed textures (~6.0 MB + ~5.4 MB).
No decimation was applied. Watch frame rate on low-end Android if the
boss is on screen with a full wave — that is an open observation, not a
verified problem.
