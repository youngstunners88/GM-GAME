---
name: ep2-glass-in-hand
description: Townspeople (or any NPC) really holding a glass and drinking from it - fingers closed round it, standing on the table or bar at rest, rim on the lips, tipped toward the mouth. TRIGGER on "drink coherently", "hold their drinks", "the glass goes through the hand", "drinks with the forehead", or giving any character a cup, glass, mug or bottle.
---

# A glass in the hand

**Why it looked wrong:** the glass was parented to a hand bone nobody posed. The hand stayed flat, the glass went through the palm and the sip ended at the forehead.
**Rule: place the glass in the room, then solve the arm onto it.** Never the other way round.

- `src/episode2/actors/ep2_glass_hold.gd` (a SkeletonModifier3D per drinker): foot of the glass at `rest_at` on the table / bar / over the rail, rim on the drawn mouth
  (`LipTop` / `LipJaw`) in the swallow, lean if the arm is too short, fingers closed one by one until they touch.
- The sip's timing is the clip's own: `Ep2DrinkPose` sets meta `lift` = [leaves the wood, at the lips, leaves them, down].
- **Finger bones first:** `python3 tools/ep2_forge/add_finger_bones.py <body>.glb` (`--check` only looks). It needs a T-pose Meshy body with separate fingers; the file grows by
  about 9 KB. All nine grown drinkers have them. The children never go to the saloon.
- The glass is a child of the person, never of the skeleton or a bone: the bone would move it again after the solve, and `Ep2SpatialFit.sole_offset` counts every mesh under the
  skeleton as body (the balcony drinkers floated 20 cm up).
- Nothing in it may name `GoldTownChamber`: that pulls the whole town into the townspeople's loading step (`python3 tools/freeze_sweep/script_order.py --check`).

## Prove it
`drinkers_shot.tscn -- out=<dir> [close=1]` (rest, lift, mouth) and look at every hand. `ep2_bar_fixes_test`: glass upright and on the wood, rim within 12 mm of the lips, tipped,
never out of the hand, never jumps. A new grown townsperson needs finger bones or that gate fails.
