---
name: ep2-inferno-shoulder-paint
description: Marks on Inferno Bull's shoulders and front delts (a pink or leather crescent, white or brass flecks, a purple smudge) are texture landing on the wrong skin, not a joint or a real strap. How to find the triangles, move them onto his fur and prove it. TRIGGER on "Inferno's shoulder joint", "front delt", "side delt", "patch on his shoulder", or any new texture / UV / mesh for inferno_bull_rigged.glb.
---
# What it is
Inferno is painted by a FRONT projection of his T-pose sheet. A triangle on the bare deltoid can therefore sample a strap or buckle from the
sheet although no strap exists there in 3D. On screen it reads as a broken shoulder joint.

**Rule: if there is no strap geometry under it, it is not his strap.** An earlier note called the right-shoulder patch "his real strap" and
told everyone to leave it; the founder then reported it again (2026-12-23). Check the mesh, not the sheet.

# Three separate places, three tools (all in `tools/ep2_forge/`)
| Where | Tool | Gate |
|---|---|---|
| Upper arm, side delts | `inferno_arm_uv_snap_k1.py` | `tests/ep2_inferno_delts_test.tscn` |
| Shoulder tops | `fix_inferno_shoulder_m2.py` | `--check` -> `EP2_M2_SHOULDER` |
| Front delts | `fix_inferno_front_delt.py` | `--check` -> `EP2_FRONT_DELT` |

# His bandana
It is a separate shell in the mesh, so it has its own surface and tiling red weave: `inferno_bandana.py` (`--check` -> `EP2_BANDANA`). The hide
shader multiplies by vertex colour, which carries the fold shading. Never paint it from the T-pose sheet: his sides and back have no red there.

# His helmet, sides and back
`inferno_back.py` (`--check` -> `EP2_BACK`) gives every face that does not look at the sheet its own surface: neutral grain times a colour per
vertex taken from the front of the same part. The harness is told from skin by its sculpted edges (38 degrees). The Compatibility renderer
reads vertex colour as sRGB: store it that way, or it comes out far too dark.

# Recipe
1. Run all three gates on the shipped GLB. A green gate only covers its own region.
2. Reproduce the founder's view: `tools/ep2_shots/inferno_grip_shot.tscn -- scene=lift out=<dir>`.
3. Fix UVs only: move the triangles AND their ring onto the fur patch, on their own vertices, so no triangle spans two charts. Never blur or
   repaint the shared texture: other parts of him sample the same texels.
4. Order for a re-exported model: arm, shoulder tops, front delts, `inferno_finger_bones.py`, `inferno_bandana.py`, then `inferno_back.py`, then `inferno_back_joints.py`.
5. Re-run all three gates, reimport, capture again and LOOK.

A lumpy or folded shoulder with clean fur is the POSE: see `ep2-inferno-rifle-grip` (elbow direction).

# A hollow or fold behind his shoulder when he bends
`Spine` carries his arms, but the skin of his back hangs on `Hips`, `Spine02` and `Spine01`. Anything that turns only `Spine` leaves that skin
behind and the arm slides under it: it looks like a hole, the mesh is closed. `inferno_back_joints.py` (`--check` -> `EP2_BACK_JOINTS`) gave
it follower joints (`Back*`); call `Ep2BullBar.bend_back` after turning `Spine`. Do not move the weight to `Spine` itself: that changes his walk.
Number: `ep2_bar_drink_test`, "the back of his right shoulder".
