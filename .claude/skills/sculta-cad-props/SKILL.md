---
name: sculta-cad-props
description: Sculta (headless parametric 3D modeling, CLI + MCP) for fast, watertight hard-surface props - wheels, pans, crates, gears, brackets, pipes, rails, signs with 3D text, simple architecture blocks - straight to a Godot-ready GLB with PBR colours, plus measured facts (bbox, wall thickness, clearance, sections) and an SVG blueprint. Use when a task needs a quick mechanical/period prop or a dimension check, before reaching for FreeCAD or a paid image-to-3D call. Not for characters, organic shapes or editing textured GLBs.
---

# Sculta - quick parametric props (installed + rated 2026-12-13)

**Install (idempotent, pinned 0.4.6):** `bash scripts/install-sculta.sh` (npm WASM: `sculta`, `sculta-mcp`).
Add `--native` to also build the Rust binaries `sculta-native` / `sculta-native-mcp` (25 s with cargo).
MCP server: `sculta` in `.mcp.json` (pinned `npx -y -p sculta-3d@0.4.6 sculta-mcp`; tools `eval`, `inspect`, `tx`, `export`).
Language reference: `sculta spec` (~500 tokens), topics `sculta spec --topic uv|remesh|curves|deform|scene`.
Worked example: `tools/ep2_sculta/mine_props.sculta` (mine-cart wheel, gold pan, nugget).

## Rating

| Use | Score | Why (measured here) |
|---|---|---|
| Quick hard-surface prop -> Godot GLB | **8/10** | 3 parts in 80-240 ms, all `WT=ok NM=0`; Godot 4.3 import correct (Z-up -> Y-up, metres, named PBR materials) |
| Dimension / fit facts (`features`, `section`, `clearance`, lint) | **8/10** | wall thickness, bores, symmetry and part interpenetration reported as text - cheap evidence for `ep2-spatial-fit-proof` |
| Previews / blueprints for founder review | 7/10 | 4-view PNG + dimensioned SVG in the same call; flat studio look, not a beauty render |
| `.blend` hand-off to our Blender pipeline | 7/10 | works via local `blender` (`BLENDER_BIN`); then the usual `blender-*` skills |
| Optimising/LOD of existing textured GLBs | **3/10** | npm build cannot `load()` at all; native `load()` needs `remesh()` on any multi-shell model, which voxelises it and DROPS materials/UVs. Use `ep2-3d-tools` (gltfpack) instead |
| Characters, animals, organic, hero art | 1/10 | wrong tool: Tripo/Meshy (`ep2-meshy-studio`) + Blender |
| **Overall for GM-GAME** | **7/10** | ADOPT as the fast first stop for simple period props; FreeCAD (`tools/ep2_cad/`) stays for fillet-heavy hero hardware like the Gatling |

## Workflow

1. Write the whole prop in one script (scalars, `def` macros, `_helpers`), Z-up, metres, game scale.
2. `sculta eval --strict --critique --scene --out X.glb --render X.png --view iso < X.sculta`
   - check every part says `WT=ok NM=0`, sizes match the brief, and no `lint[WARN|PART_INTERSECTION]`.
3. **Look at the PNG yourself** (`see-it-yourself`), then import in Godot and capture it in place before calling it done.
4. Keep the `.sculta` source next to its GLB (under `tools/ep2_sculta/`) so the prop can be re-generated with new numbers.

## Traps (each cost a retry on 2026-12-13)

- **`--scene` / `scene: true`** is required for multi-part output; without it only the last-modified part is exported.
- **No UVs unless you add `| unwrap()`.** A prop without UVs cannot take a texture in Blender or Godot.
- **`load()` fails in the npm build** ("filesystem import disabled in sandboxed mode") - use `sculta-native`.
- **`remesh()` is lossy** (voxel heal): materials and UVs are gone. Never run it on a founder model.
- `subsurf` multiplies faces fast (a 4 cm nugget came out at ~2k triangles): use `decimate(ratio=...)` or skip it for small props.
- Materials are colour/PBR factors only - no image textures. Texture in Blender if the look needs it.
- The native binaries are named `forma` / `forma-mcp` upstream; the install script copies them as `sculta-native*`.
- Licence GPL-3.0: a dev tool only. Never copy its wasm or binaries into `src/` or the export; the GLBs it writes are ours.
