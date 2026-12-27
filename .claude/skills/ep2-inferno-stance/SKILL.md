---
name: ep2-inferno-stance
description: Inferno Bull's original stance from the founder's picture (Drive "Inferno Bull with rifle") - upright, rifle standing in his LEFT fist round the wrist of the stock, barrel leaning a little away from his head, right arm hanging free - his default everywhere, standing, walking and running. TRIGGER on "original Inferno stance", "awkward with his rifle", "how he carries / holds the rifle while he speaks", or any scene where Inferno stands and talks.
---

# Inferno's stance

- His picture: `docs/captures/bar-fixes/inferno_stance_vs_picture.jpg` (left: his; right: the game). The model never changed; the pose had.
- **It is the default** (`Ep2BullHero.at_ease` is true), standing, walking and running. It gives way by itself to aiming, riding and a busy left hand. A chamber sets
  `at_ease = false` only just before both hands must be on the rifle: laying it on the bar, climbing onto the quad.
- **Tight room:** `hip.close = true` (the lift cage) brings the rifle nearer his chest. `ep2_lift_view_test` holds how much of the view he may cover.
- **The pose:** `stance_hand`, `stance_axis`, `stance_turn`, `stance_cant`, `stance_pole` in `ep2_bull_hip_fire.gd`. The left hand slides from the fore-end to `WRIST_GRIP`; the right
  hand lets go and is free for `Ep2BullSpeak`'s gestures.
- The two-handed upright carry (the moment before the bar and the quad) and the quad mount are other poses with their own skill, `ep2-inferno-rifle-grip`.

## At the bar
Waits in the stance -> squares up, both hands on the rifle, lays it down -> drinks -> takes it up -> turns to Lil Blunt and talks in the stance. The long talk never happens
bent over the bar with the rifle lying down. `lay()` needs `hip.easy` at 0 first, or his right hand jumps to the rifle.

## Tune and prove
1. `inferno_grip_probe.tscn` prints "at ease" rows: least wrist bend first. The lowest score is a start.
2. `inferno_stance_shot.tscn -- out=<dir> [turn= cant= pole=]`: front, left, hand, right. Put the front beside his picture and look.
3. `touches_shot.tscn -- mode=drink eye=player` for the scene, then `ep2_bar_fixes_test`, `ep2_bar_drink_test`, `ep2_inferno_grip_test`.
