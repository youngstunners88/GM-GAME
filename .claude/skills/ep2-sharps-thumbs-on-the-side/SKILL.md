---
name: ep2-sharps-thumbs-on-the-side
description: How Lil Blunt holds the Sharps 1874 in first person - both thumbs along the SIDE of the gun, the support hand under the fore-end, nothing of the glove over the barrel. TRIGGER on "illogical way to grip the rifle", "thumb over the barrel", "hold it like this", any change to HELD[BUFF] in ep2_armory_gun_view.gd or to the gloves in ep2_lil_blunt_arms.gd, or when another long gun needs the same hold.
---

# Both thumbs on the side of the gun

Reference picture (locked): `design/ep2/lil_blunt/refs/founder_sharps_hold_behind.jpg`. Open it next to every render.

- **Left hand:** the palm carries the fore-end from below, the fingers close on the far side, the thumb lies along the near side of the wood,
  pointing to the muzzle. The bracer with the leaf shows below the gun.
- **Right hand:** round the wrist of the stock, its thumb along the side too, never hooked over the top.
- **Nothing of the glove crosses the top of the barrel.** He aims along it.

## Where
| What | Code |
|---|---|
| Place and turn of each hand | `src/episode2/chamber/ep2_armory_gun_view.gd`, `HELD`, the Sharps row |
| The thumb's own turn, and the faces that turn would tear | `src/episode2/chamber/ep2_lil_blunt_arms.gd`: `sharps_thumb`, `THUMB_TURN`, `_untorn` |

## How to tune it
1. Render first: `tools/ep2_shots/held_grip_studio.tscn -- out=<dir> guns=sharps_buffalo`, from his eye and from the side.
2. Move the hand (`grip`), then the forearm, then the thumb. A thumb turned to hide a badly placed hand tears the glove.
3. A flap of glove over the barrel after a thumb turn is stretched skin: raise the hand or lower the turn before cutting faces.
4. Change one gun only. Each weapon has its own hold and its own reference.

## Prove it
`tests/ep2_sharps_grip_test.tscn`: thumbs alongside, nothing over the top, fist on the wood, trigger finger, arm lines. It fails on a thumb
laid over the barrel. Then `ep2_long_gun_arms_test`, `ep2_weapon_details_test`, `ep2_weapon_consistency_test`.
