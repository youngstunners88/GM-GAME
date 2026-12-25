---
name: ep2-npc-hand-rebuild
description: Give an Episode 2 townsperson real hands - five separate fingers, a thumb, a palm, right size, right skin - when his Tripo hands are mittens, claws or stubs. First case is the saloon bartender, whose hands rest in plain sight on the bar. Use for "improve the hands of the bartender", "his hands look bad / like mittens", or any NPC whose hands are seen close up.
---

# Rebuild an NPC's hands

**Built 2026-12-23** for the barman: `tools/ep2_motion/graft_bartender_hands.py` (numpy, no Blender needed; donor = the stockpile weighmaster, whose bare forearm
and finger bones fit any townsman), finger poses `src/episode2/actors/ep2_hand_curl.gd`, gate `tests/ep2_barman_hands_test.tscn`, pictures
`touches_shot.tscn -- mode=barman view=founder|close|hands`. Run it on the GLB from before the graft (`git show 72afe57f:src/episode2/assets/town/bartender.glb`).
Facts it took a picture to find: his elbow and wrist joints lay 9 cm in front of his arms, and half of each forearm, sleeve and mitt was weighted to his hips.
Skin picked by weight misses half the hand; skin picked by colour does not.

## Is it shape, size, weights or pose? (decide by measuring)
- Shape: count triangles and look at a close render of the bare mesh. Under about 400 triangles a hand there are no separate fingers.
- Size: hand length is about 0.108 of body height (19 cm on 1.76 m); forearm width at the wrist about 0.6 of palm width.
- Weights: move the wrist; fingers that stay behind or stretch are a skin fault.
- Pose: the mesh is fine at rest and wrong only in the clip.

**The bartender** (`src/episode2/assets/town/bartender.glb`): 9,886 vertices, 14,000 triangles, 9 bones, about 185 triangles in each hand, no finger bones.
Thickening shipped and did not help: it is shape. Do not scale or thicken him again.

## Method
1. Export his arms-only area and render both hands close, palm and back, plus the player's view from the bar (`docs/founder-feedback/2026-12-23_touches/images/n3_bartender_hands.jpg` framing).
2. Take hand geometry from a licence-clean source already in the repo first (a townsperson in `src/episode2/extras/people` or `extras/folk_mpfb` whose hand
   has separate fingers; `ep2-polyhaven-assets` / `free-3d-tool-finder` only if none has). Never Lil Blunt's gloves: those are locked to him.
3. In headless Blender (`ep2-tripo-mesh-surgery`, `ep2-blender-props`): cut at the wrist crease, fit the new hand to the measured wrist loop, weld the loop
   (no gap, no overlap ring), match the skin colour to the forearm beside the seam. Budget: 700-1,000 triangles a hand.
4. Bones. `Ep2BarmanArms` finds `LeftHand` / `RightHand` by name and solves to the palm. Keep those bones, their rest frames and names.
   Fingers without bones may be modelled in one relaxed curl; that suits wipe and lean, but the glass and bottle need a closing hand. So add finger bones
   (`LeftHandIndex1` ... naming, which `Ep2NpcGesture._read_rig` already understands) and key three shapes in `_bake`: flat on the bar, round the glass, round the bottle.
5. `_calibrate_hands()` measures palm and skin offsets from the mesh, and `_cut_webs()` / `_smooth_arm_weights()` edit it at load. Re-check all three on the
   new mesh: they were written for a mitten and can cut a finger.
6. Run `python3 tools/ep2_forge/lossy_textures.py --check` and report the file size before and after (`bartender.glb` is in the main pack).

## Traps
- `tools/ep2_motion/thicken_bartender_arms.py` edits the same GLB in place. Work from the shipped file and do not re-run it.
- He is a protected character: hit him and he draws a Remington (`ep2_protected_retaliation.gd`). The new hand must hold that too.
- He slides glasses, pours, and hands over the box of darts. All use the same palm.

## Prove it
- Board: his picture beside the same moment, same framing; then wipe, lean, pour, slide, darts and the drawn Remington close up.
- Count five separate digits in the picture yourself. A triangle count is not proof.
- `ep2_spatial_fit_test` (skin stretch, hand-to-glass gap), `ep2_saloon_darts_test`, `ep2_protected_retaliation_test`.
