# C4: the Stockpile, rebuilt as a working gold-rush yard (CAD)

Founder 2026-11-29 (image10): "The Stockpile needs serious work". Image10 showed the depot shed alone in open sand with a few props.

- Added round the depot, on its free north side (the wheelbarrow loop, shovel heap, scale and fire pit keep the south side and front):
  a 7.5 m timber HEADFRAME over a collared shaft with its sheave wheel, ladder and a hoist drum behind; an elevated ORE BIN whose CHUTE
  empties into an ORE CART on 10 m of narrow-gauge RAILS (a second cart down the line); a 7 m SLUICE on four trestles with its head box;
  a tin-roofed LEAN-TO with a bench and tools; three GRADED PILES (dark ore, crushed fines, pale tailings at the sluice's foot); a
  post-and-rail FENCE round the works. The platform scale, crates and carts of the founder's Tripo depot are unchanged.
- CAD: tools/ep2_cad/stockpile_works_cad.py (FreeCAD 1.1.4, 3,016 triangles) -> tools/ep2_blender/build_stockpile_works.py (piles,
  GLB) -> src/episode2/extras/stockpile/stockpile_works.glb. Repeated pieces (fence bays, carts) are instanced, not baked. Materials
  reuse textures already in the pack (town timber, planks, roof tin) - no new texture.
- Pack: +203,824 B in the streamed extras pack.
- Every piece is solid (the town's walls list); the fence stands 1.5 m short of the Reserve walk-round line. Gates: ep2_stockpile_test
  ALL PASS (+2 C4 checks: all kinds present, grounded; the barrow loop is checked against every wall incl. the new ones), C3 walk-round,
  ep2_quad_route 9/0, ep2_gold_town ALL PASS.

Board: c4_before_after.jpg (left before, right after): the street gap (image10's view), from the west, from the depot, from the south,
from above.
