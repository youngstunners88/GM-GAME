---
name: ep2-inferno-shoulder-paint
description: Marks on Inferno Bull's shoulders and front delts (a pink or leather crescent, white or brass flecks, a purple smudge) are texture landing on the wrong skin, not a joint or a real strap. How to find the triangles, move them onto his fur and prove it. TRIGGER on "Inferno's shoulder joint", "front delt", "side delt", "patch on his shoulder", or any new texture / UV / mesh for inferno_bull_rigged.glb.
---
**Read `ep2-fix-one-keep-the-rest` first.** His whole look comes from one tool, `tools/ep2_forge/inferno_paint.py`: the founder's picture on his
front, the same materials on his sides and back. Change that tool, never the picture he shares between parts.

# What it is
A mark on his bare shoulder is texture landing on the wrong skin. **If there is no strap geometry under it, it is not his strap.** Check the
mesh, not the picture.

# Gates (all read every surface of his body)
| Where | Command | Line |
|---|---|---|
| The whole of him | `inferno_look.py --check` | `EP2_INFERNO_LOOK` |
| Shoulder tops, lumps | `fix_inferno_shoulder_m2.py --check` | `EP2_M2_SHOULDER` |
| Bare shoulders and arms | `fix_inferno_front_delt.py --check` | `EP2_FRONT_DELT` |
| Bandana (its own red cloth, `inferno_bandana.py`) | `inferno_bandana.py --check` | `EP2_BANDANA` |
| Black skin that opens when he reaches; the back of his left arm | `inferno_hidden_fur.py --check` | `EP2_HIDDEN_FUR` |
| Stripes from behind | `inferno_back.py --check` | `EP2_BACK` |

# Recipe
1. `bash tools/ep2_forge/inferno_gates.sh before`, then reproduce the founder's view (`tools/ep2_shots/inferno_grip_shot.tscn -- scene=lift out=<dir>`).
2. Change `inferno_paint.py`, run it (it can run again on its own result), import, `bash tools/ep2_forge/inferno_gates.sh after`, and LOOK at the boards.
3. Order for a re-exported model: `inferno_finger_bones.py`, `inferno_bandana.py`, a new `tpose_uv.npz`, `inferno_paint.py`, `inferno_back_joints.py`,
   `inferno_hidden_fur.py`. After any repaint run `inferno_hidden_fur.py` again.
4. Look at him on the quad too (`inferno_saddle_shot.tscn`): that reach opens skin no standing picture shows.

A lumpy or folded shoulder with clean fur is the POSE: see `ep2-inferno-rifle-grip` (elbow direction).
