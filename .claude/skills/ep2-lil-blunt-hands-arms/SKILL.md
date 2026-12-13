---
name: ep2-lil-blunt-hands-arms
description: Lil Blunt's first-person hands and arms, LOCKED by the founder 2026-12-13 - one pair of gloves that never changes (the gun hand's olive glove + brass-medallion bracer), NO sleeves ever, bare thick leafy vascular forearms grown from his own texture at his own thickness, arms that bend at the elbow (never a pole). TRIGGER on "his arms", "his hands", "gloves", "sleeves", "poles on his arms", "forearm", "the bow arms", "the push arms", any viewmodel hand/arm, any edit to ep2_bow_view.gd hands, Ep2ArmoryGunView._add_sleeve / left_hand, logans_lake _build_cargo_hands, ep2_view_hands.gd, bake_forearm_skin.gd.
---

# Lil Blunt's hands and arms (ep2-lil-blunt-hands-arms)

Read `design/ep2/lil_blunt/HANDS_AND_ARMS_design.md` first. It is the founder's lock, with his words and his three reference images.

## Never re-litigate

- **The gloves never change.** `Ep2Extras.GUN_HAND` (`lil_blunt_gun_hand.glb`) is THE glove + bracer; the left is `Ep2ArmoryGunView.left_hand`.
  A weapon model's own gloves (the medieval bow's `RightHand` / `BowArm`) are someone else's hands: never show them. He called that "fraudulent".
- **He has never had sleeves.** No cloth past the bracer. `sleeve_mesh`, `ForearmCloth`, `FOREARM_CLOTH`, `SleeveCloth` are legacy and must not
  be put on a new pose.
- **"Extend the texture he already has."** The forearm is his own skin (`lil_blunt_forearm_skin_*.png`, baked from the gun hand atlas by
  `tools/ep2_forge/bake_forearm_skin.gd`), at the thickness MEASURED at the glove's cut. Do not change texture, thickness or complexion.
  Per-vertex UV sampling of the Tripo atlas makes a mosaic (tried 2026-12-13): use the baked tile with continuous UVs.
- **Arms bend.** A straight tube from glove to frame corner is the "pole" he rejected. Forearm, elbow, upper arm out of frame; the arm's end
  never visible.

## How to do it

1. Measure before changing: `tests/ep2_arm_elbow_test.tscn` prints each arm's radius vs his forearm's and the elbow bend.
2. Build with `Ep2BowView.skin_arm` (his skin, measured radius, `bend` from `_elbow`), attach to the gun-hand glove placed by
   `Ep2ArmoryGunView._regrip` where the pose needs the hand.
3. Capture every pose you touched on the real renderer (`tools/ep2_shots/bow_vm_shot.tscn`, `fts3_capture.tscn mode=h11push`) and put the
   frames next to `design/ep2/lil_blunt/refs/founder_borchardt_glove_forearm.jpg`. If it does not look like that image, it is not done.
4. Ship only after the founder has seen the board when the change is to the bow or the push (he has rejected three attempts).

## Related

`ep2-founder-bow` (the bow itself), `ep2-armory-guns`, `ep2-rifle-always-visible`, `ep2-spatial-fit-proof`, `see-it-yourself`.
