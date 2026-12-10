---
name: blender-install
description: Headless Blender is ALWAYS available in GM-GAME sessions - never download it by hand again. Use when `blender` is missing ("command not found"), before any bpy / build_*.py / GLB rebuild (tools/ep2_blender/*, build_armory2.py, build_town_kit.py ...), when someone says "install blender", or when changing the pinned Blender version.
---

# Blender is installed for every session

Founder, 2026-12-10: "Make sure we never need to reinstall blender".

## How it is guaranteed

1. **`scripts/install-blender.sh`** (in the repo) installs the pinned **Blender 5.2.5 LTS, Linux x64** to
   `/opt/blender-5.2.5-linux-x64` and links `blender` into `/usr/local/bin` and `~/.local/bin`.
   - The archive's SHA-256 is pinned in the script and checked before unpacking. A mismatch aborts.
   - Idempotent: if the pinned version is already there it only re-links (under a second).
   - It also installs the X/GL runtime libraries the official build loads, even headless.
2. **The cloud environment "GM Game" setup script** runs it on every fresh container, before the session starts:
   `if [ -d GM-GAME ]; then bash GM-GAME/scripts/install-blender.sh || true; fi`
   So a new session already has `blender` on PATH.
3. **The binary is NOT in git.** It is ~400 MB unpacked. Never commit it, and never put it in the itch pack.

## If `blender` is missing anyway

This happens in an environment without that setup line, or if the download failed at boot. Run:

```bash
bash scripts/install-blender.sh
```

It takes about 1 minute (a ~300 MB download), then `blender -b --factory-startup --version` must print `Blender 5.2.5 LTS`.

## Using it

- **Headless only:** `blender -b --factory-startup -P <script.py> -- <args>`. The GUI MCP froze and crashed Blender before; see `blender-headless-render-safety`.
- **Before changing a built asset, prove the build script still reproduces it.** Rebuild to the scratchpad and compare the GLB with the committed one (same nodes, same buffer lengths). `build_armory2.py` reproduced `armory2.glb` exactly on 2026-12-10, which is what made editing it safe.
- **After a GLB changes,** run `Godot --headless --import --path .` (incremental, ~15 s) before tests. Then revert the `.import` churn under `src/episode2/extras/auction/`.
- Version-specific API notes: `blender-core` and the other `blender-*` skills (written for 5.2).

## Changing the pinned version

1. Edit `VER`, `SERIES` and `SHA256` in `scripts/install-blender.sh`. Take the hash from `https://download.blender.org/release/Blender<series>/blender-<ver>.sha256`, the `linux-x64.tar.xz` line.
2. Run the script twice: the first run installs, the second must say "already installed".
3. Rebuild one asset (`build_armory2.py`) and diff it against the committed GLB.
