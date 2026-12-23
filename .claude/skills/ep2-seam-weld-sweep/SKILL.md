---
name: ep2-seam-weld-sweep
description: Sweep EVERY Episode 2 horse, donkey and person GLB for see-through spots with the fix that made Rich & Utah's guns solid (commit 7b57448b, 12-15) and the ridden horse whole (L10 1a4e3c62, 12-18) - weld UV seams before any decimate, double-sided material copies where a shell is open, an open-edge audit and a ray audit as gates. TRIGGER on "transparent spots", "see-through horse / people", "holes in the model", "torn head / shards", "the same skill you used on the guns", any decimate/collapse step in tools/ep2_blender, any new Tripo/Meshy character GLB. FIX THE SHIT 7 M5.
---

# Seam-weld sweep (the guns' fix, applied to every body)

## Why things go see-through here (measured twice)
1. Tripo/Meshy GLBs arrive split along their UV seams (same vertex position, separate vertices).
2. Our build scripts decimate with COLLAPSE. With the seams unwelded, collapse pulls the two sides of each seam apart: the Winchester
   went 12 open edges -> 5,374; `horse.glb` shipped with 7,668 open edges in 361 pieces.
3. The materials cull back faces, so through every tear you see the far side's inside culled away: grass shows through the neck.

## The fix (the order matters)
1. Source of truth is the UNDECIMATED source (`horse_rigged.glb`, the founder's/Tripo's original). Never "repair" the decimated output.
2. In headless Blender (`blender-headless-render-safety`): import -> `remove_doubles` / weld by distance (1e-5..1e-4 m) WITHOUT
   splitting UVs (keep the UV seams as UV-only seams) -> THEN decimate -> export with the same skin, clips and texture.
   The model: `tools/ep2_blender/build_rack_guns.py` (12-15) and `tools/ep2_blender/horse_game.py` (L10).
3. Where a shell is open by design (thin cloth, hair cards, a shirt hem), draw both faces: a shared double-sided duplicate of the
   surface's own material (`ep2_armory_racks.gd` pattern). Never alpha. Never a second mesh.

## Inventory (run first; record numbers in fix7_state.json M5.notes)
`git ls-files '*.glb' | grep -iE 'horse|donkey|people|folk|hammer|cowboy|sheriff|utah|rich|logan|dude|clerk|guard|rifleman|townsman|townswoman'`
For each: open edges, pieces, triangle count, file size (an open-edge counter like `tools/ep2_cad/gun_shell_audit.py`, or trimesh
`is_watertight` + `edges_unique` counts). Rank by open edges x how close the camera gets (ridden horse > door guards > street extras).

## Gates
- Closed-mesh check per swept GLB (open edges below a small, per-model, measured ceiling: the source's own count, not 0 by decree when
  the source itself is open, e.g. eye sockets).
- Ray audit from the player's real eye positions (the `tests/ep2_armory_solid_test` pattern): 0 sight lines through a body.
- `ep2_one_horse_one_world_test` keeps its L10 closed-mesh check.
- Pack: every rebuilt GLB still streams (`scripts/check-ep2-extras-pack.sh`) and the pack stays < 190 MiB (`ep2-3d-tools`).
- Clips still play (rebuilt files must keep the same animation names) and textures look the same (`ship-visual-proof` before/after).

## Do not
- Do not touch `horse.glb` before L10's deploy is live and a LIVE capture still shows holes.
- Do not re-texture, re-rig or resize anything in this sweep.

## Implemented (2026-12-18, FIX THE SHIT 7 M5) - what was actually measured
- `horse.glb`: 3 open edges (L10 weld holds). His M5 image is the pre-L10 horse.
- Every other body GLB: the editable/provider sources are torn too (donkey.blend 20,460, farmer-meshy-rig 16,756 open edges after a
  positional weld; a weld at 0.3% of the body's size still leaves 50-90%), so re-welding cannot close them. Most already import
  double-sided (glTF `doubleSided` -> cull disabled) and render solid. 16 torn ones imported SINGLE-sided and showed specks of the
  world through them: cowboy, cowboy_duel, rich_armory2, sheriff_walk, hammer_rifleman, 11 auction_* people.
- Fix: `tools/ep2_forge/glb_double_sided.py` sets `doubleSided` in the GLB's JSON chunk (no geometry/texture change).
- Gate `tests/ep2_m5_solid_bodies_test` (62: every body with >= 50 open edges imports double-sided). Renderer probe:
  `tools/ep2_shots/m5_holes_shot.tscn` (enclosed magenta pixels; arm/strap/leg loops count too, so compare before/after).
- Board `docs/captures/fix-the-shit-7/m5/m5_board.jpg`.

## Held weapons (first person)
Held models are seen from 30 cm, so a torn seam reads as a hole. Weld the UNDECIMATED source, then decimate, then fresh normals, double-sided, and
`meshes/generate_lods=false` in the `.import` (an automatic LOD tears the seams again). `tools/ep2_blender/seam_weld.py`; pin-holes are counted
from magenta captures (`tools/ep2_shots/held_weapons_shot.tscn` + `tools/ep2_forge/held_hole_pixels.py`). Gate: `tests/ep2_held_solid_test.tscn`.
Closing cracks on the finished game GLB instead of the source made the shotgun, MP18 and Thompson look worse; do not repeat that.
