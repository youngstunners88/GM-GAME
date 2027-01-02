---
name: ep2-lil-blunt-hands-arms
description: Lil Blunt's first-person hands and arms, LOCKED by the founder 2026-12-13 - one pair of gloves that never changes (the gun hand's olive glove + brass-medallion bracer), NO sleeves ever, bare thick leafy vascular forearms grown from his own texture at his own thickness, arms that bend at the elbow (never a pole). TRIGGER on "his arms", "his hands", "gloves", "sleeves", "poles on his arms", "forearm", "the bow arms", "the push arms", any viewmodel hand/arm, any edit to ep2_bow_view.gd hands, Ep2ArmoryGunView._add_sleeve / left_hand, logans_lake _build_cargo_hands, ep2_view_hands.gd, bake_forearm_skin.gd.
---

# Lil Blunt's hands and arms (ep2-lil-blunt-hands-arms)

Read `design/ep2/lil_blunt/HANDS_AND_ARMS_design.md` first. It is the founder's lock, with his words and his three reference images.

## Never re-litigate

- **The gloves never change.** `Ep2Extras.GUN_HAND` (`lil_blunt_gun_hand.glb`) is THE glove + bracer; the left is `Ep2ArmoryGunView.left_hand`.
  A weapon model's own gloves (the medieval bow's `RightHand` / `BowArm`) are someone else's hands: never show them. He called that "fraudulent".
- **Bare arms until Renegade gives him the gold coat** (after the heist film); from then on `Ep2GoldCoat`
  (`src/episode2/actors/ep2_gold_coat.gd`) lays a gold sleeve and a shirt edge over the same arm, in every view, and nothing else changes.
  Any new arm goes through `grow_forearm`, `grow_on_scan` or `bend_arm`, which dress it; a hand with its own short arm calls `Ep2GoldCoat.on_hand`.
- **Before the coat he has no sleeves.** No cloth past the bracer. `sleeve_mesh`, `ForearmCloth`, `FOREARM_CLOTH`, `SleeveCloth` are legacy and must not
  be put on a new pose.
- **"Extend the texture he already has."** The forearm is his own skin (`lil_blunt_forearm_skin_*.png`, baked from the gun hand atlas by
  `tools/ep2_forge/bake_forearm_skin.gd`), at the thickness MEASURED at the glove's cut. Do not change texture, thickness or complexion.
  Per-vertex UV sampling of the Tripo atlas makes a mosaic (tried 2026-12-13): use the baked tile with continuous UVs.
- **Arms bend.** A straight tube from glove to frame corner is the "pole" he rejected. Forearm, elbow, upper arm out of frame; the arm's end
  never visible.

## The arm to use (2026-12-23: "i dont like that you have made his arms poles. He is strong with slightly vascular forearms")

`Ep2LilBluntArms.grow_forearm(hand, left, front, length, along)`: straight muscled arm (guns, bow). `bend_arm(hand, left, elbow, shoulder, front)`: the
same arm bent at the elbow on a moving hand (the Shipment push). `front` is toward his eye. The old even tube (`grow_arm`) is gone. Where a line below says "radius measured at the cut" or "no taper", this replaces it.

## How to do it

1. Measure before changing: `tests/ep2_arm_elbow_test.tscn` prints each arm's radius vs his forearm's and the elbow bend.
2. Build with `Ep2LilBluntArms` (`src/episode2/chamber/ep2_lil_blunt_arms.gd`): `glove(left)` gives his glove (marked `his_own`, so no
   pose's tone pass touches it), `Ep2ArmoryGunView._regrip` places it, then `grow_forearm` or `bend_arm` grows his arm out
   of the bracer in his own skin.
   Founder 2026-12-13 after the first good board: **"if you need to expose more of the arm ... it remains consistent with the forearm already
   produced"** - more arm on screen = a longer `grow_forearm`, never a new material or colour.
2a. Aim the upper arm so it passes WELL beside the eye (bottom corners): aimed near the lens it smears across the frame (bow 2/3 draw,
   2026-12-13); ended at a shoulder in front of the eye it shows two open rings (push, 2026-12-13). Shoulders sit behind and below the eye.
3. Capture every pose you touched on the real renderer (`tools/ep2_shots/bow_vm_shot.tscn`, `fts3_capture.tscn mode=h11push`) and put the
   frames next to `design/ep2/lil_blunt/refs/founder_borchardt_glove_forearm.jpg`. If it does not look like that image, it is not done.
3a. Gate: `tests/ep2_arm_elbow_test.tscn` checks his two gloves are the gun hand's mesh and material untouched, no ForearmCloth /
   ForearmCuff / SleeveCloth anywhere visible, every grown arm is ForearmSkin at exactly the cut radius, the elbow within 0.45 of the glove.
4. Ship under the founder's 12-14 "never ask to ship" rule, with the board in STATUS (he has rejected three attempts: the bow arm is STRAIGHT and braced, the draw arm out of frame - his 12-13 video).

## Judging a hold

`founder-eye`: the grip per weapon, the questions, the board (`founder_eye.py board held_grip`).

## Related

`ep2-held-prop-hand` (anything he holds that is not a gun), `ep2-founder-bow` (the bow itself), `ep2-armory-guns`, `ep2-rifle-always-visible`, `ep2-spatial-fit-proof`, `see-it-yourself`.
