---
name: ep2-held-prop-hand
description: Lil Blunt holding ANYTHING that is not a gun in first person (certificate, licence, map, letter, ticket, coin, cup, key, dart) - it must be the exact hand he holds his weapons with - same glove mesh, bracer, medallion, leafy forearm, size and light. TRIGGER on "fake hand", "his hand when he shows", "holds up his certificate", "same hand as the weapons", any new first-person held prop, any edit to ep2_certificate_show.gd, or any new use of Ep2ViewHands._arm.
---

# His hand on a held prop

Founder, 2026-12-23: the certificate's hand was "a fake hand that is not conventional in the game ... use the exact same texture from the
hand holding the weapons." Locks in `ep2-lil-blunt-hands-arms` still apply (one pair of gloves, no sleeves, no re-tint).

## Recipe (working example: `src/episode2/chamber/ep2_certificate_show.gd`)

1. `Ep2LilBluntArms.glove(left)`. Never `Ep2ViewHands._arm`: that is the grey stand-in made of primitives he rejected.
2. Size: `Ep2Viewmodel.VM_SCALE`, his hands on his guns. Do not resize the hand to fit a prop; resize the prop.
3. Pose: `Ep2ArmoryGunView._regrip(hand, GRIP, FOREARM, AROUND, left)`. Start from the pistol hold: in camera space the forearm runs
   `(-0.3, -0.25, 0.93)` for the left hand (x positive for the right) and the fingers close round `Vector3.UP`. That shows the back of
   the glove, the bracer and its medallion, as on the guns.
4. **The palm side is ragged** (the pistol grip was cut out of the model). Any pose that turns the palm or fingertips to the eye shows
   holes and dark scraps. Put the prop where the grip was, and keep the back of the hand toward the camera.
5. Arm: `Ep2LilBluntArms.grow_forearm(hand, left, toward_his_eye)`, his muscled forearm; its end never on screen.
6. Light: set every mesh's `layers = 1 | Ep2Viewmodel.VM_LIGHT_LAYER`, or outdoors the hand is darker than the same hand on a gun.
7. The glove is in the streamed pack: if it was missing at build, build it when the prop is shown.

## Proof

- `tools/ep2_shots/certificate_hand_shot.tscn` draws the prop's hand and the hands on two guns in one light. Put them side by side.
  Then capture it in the real room.
- `tests/ep2_road_prestige_test.tscn` `_weapon_hand`: same mesh, same material, same size, same light layer, no other hand parts.
  Copy that check for each new prop.
