# Floor 3 (Security) — BLOCKED

## Build
- Build: Floor 3 (Security) → v1.14.0, versionCode 17 (NOT built)
- Repo: `https://github.com/bythewayz66-glitch/mem20zcorps`
- Local checkout: `/home/userland/mem20zcorps`
- Branch: `main`
- HEAD at time of block: `16b5c2670a4e4d80886c8a32f4e792caa02543de` (clean working tree before this report)

## What blocked me
Per AI_BUILD_BRIEF.md Section 2: "If a model file listed in this brief does not exist on your machine, STOP. Do not re-download it, do not substitute a different model, do not guess. Write a `BLOCKED` report (Section 4) listing the missing files and stop."

The Floor 3 decor model files listed in the brief do not exist on this machine. The source directories referenced by the brief are also missing.

## Missing source directories (checked)
- `$HOME/workspace/browser_downloads/node-session-57ac0406-bb64-4a54-8844-78726073db07/` — MISSING (`/root/workspace/browser_downloads/` does not exist)
- `$HOME/workspace/browser_downloads/sess-3930678424/` — MISSING (same parent missing)

## Missing Floor 3 model files (all listed in brief, none found)
All expected under `~/workspace/browser_downloads/node-session-57ac0406-bb64-4a54-8844-78726073db07/`:
1. `browser-download-20261208T192122.139691998Z-54-cartoon_security_camera_animated.glb` (cartoon security camera, Jungle Jim)
2. `browser-download-20261208T192318.602151642Z-56-model.glb` (monitor bank — identity by sequence, verify contents before use)
3. `browser-download-20261208T192342.667311774Z-57-model.glb` (CCTV camera — identity by sequence, verify contents before use)
4. `browser-download-20261208T192406.848160423Z-58-model.glb` (body scanner / walk-through arch — identity by sequence, verify contents before use)
5. `browser-download-20261208T192425.715042357Z-59-model.glb` (security turnstile — identity by sequence, verify contents before use)
6. `browser-download-20261208T192447.232198566Z-60-locker.glb` (lockers)
7. `browser-download-20261208T193117.681223072Z-70-security-light.glb` (security light)

Also not present anywhere under `/home/userland` (checked). A broader filesystem search for the security camera / security-light filenames was attempted but timed out on this host; the exact expected paths and the parent `browser_downloads` directory are confirmed absent.

## Toolchain / environment differences observed (context, not the blocker)
- Godot: brief expects `/home/hatch/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64`; actual on this machine is `/usr/local/bin/godot4` (version `4.7.2.stable.official.ed1daf0bf`, matches 4.7.2 stable).
- APK export tool: brief expects `~/workspace/tools/run_zcorpse_export.py`; not found at `/root/workspace/tools/run_zcorpse_export.py`.
- aapt2: brief expects `~/workspace/tools/android-sdk/build-tools/36.1.0/aapt2`; not found at `/root/workspace/tools/android-sdk/build-tools/36.1.0/aapt2`.
- Repo location: brief references `~/workspace/zcorpse`; actual checkout is `/home/userland/mem20zcorps`.

## What I tried
1. Cloned `https://github.com/bythewayz66-glitch/mem20zcorps.git` to `/home/userland/mem20zcorps` (commit `16b5c2670a4e4d80886c8a32f4e792caa02543de`).
2. Read `AI_BUILD_BRIEF.md` in full (308 lines) before touching anything, as required.
3. Verified the brief's reference files exist in the repo (`game.gd`, `tower_consts.gd`, `levels.gd`, `tests/floor2_test.gd`, `tools/normalize_models.py`, `models/swap/_report.json`).
4. Checked for the exact brief-listed model source paths under `$HOME/workspace/browser_downloads/...` — both parent directories missing.
5. Checked `/home/userland` for the named security model files — not found.
6. Confirmed Godot 4.7.2 is installed at `/usr/local/bin/godot4`; confirmed export/aapt2 paths from the brief are not present on this host.

## What is needed to unblock
- The 7 Floor 3 source GLB files listed above, placed at the exact paths the brief specifies (or the files made available on this machine at a known path that Playto/Jesse authorizes). Per the brief: do not re-download, do not substitute, do not guess.
- Confirmation of the correct tool paths for this environment if/when the build proceeds (godot binary path, `run_zcorpse_export.py` location, `aapt2` location), or confirmation that the `/usr/local/bin/godot4` binary is acceptable.

## What was NOT done
- No code, models, tests, version bumps, exports, or commits to game content were made. Only this BLOCKED report was created.
