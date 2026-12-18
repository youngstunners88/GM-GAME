---
name: ep2-vehicles-move-real
description: Carts, wagons, ridden horses and their drivers move like the real thing - forward along their own heading, wheels turning, the animal walking, turning in an arc - never sliding sideways, never gliding with frozen legs, never through a standing person. Also a vehicle's signage is readable from the approach. TRIGGER on "gliding", "just slides", "moves through the man standing", "the cart drives off wrong", "make this sign clearer", any edit that animates a vehicle with a position lerp (auction_road _wagon_shift, road carts, donkey carts). FIX THE SHIT 7 M6.
---

# Vehicles move for real

## The defect (lead, 2026-12-18, auction_road.gd)
After the papers: `_wagon_shift += delta * 0.5`; `_wagon.position = at(CLAIM_S, WAGON_D + WAGON_ROLL * _wagon_shift)`.
The donkey cart, its donkey and its driver SLIDE 7.5 m sideways (d 0.4 -> 7.9) with no turn, no wheel spin, no donkey gait. The
certificate officer stands at `at(CLAIM_S + 0.5, 3.4)`: inside the sweep, so the cart passes THROUGH him.

## The state machine (one enum, owned by the room)
```
enum CartMove { BLOCKING, CLEARING_WAIT, PULLING_OUT, PARKED }
BLOCKING      the cart across the road; solid footprint (WAGON_HALF) stops the horse
CLEARING_WAIT papers done: the driver gestures, a short beat; any person in the planned path steps aside first (walks, not slides)
PULLING_OUT   the cart follows a planned arc (forward heading, max turn rate, slow): donkey walk clip at stride speed, wheels spin
              by distance / wheel radius, the driver sways with the seat; the arc keeps >= 0.8 m from every standing person
PARKED        off the road, still, animal idling; saved for revisits (never re-blocks)
```
- Plan the arc before moving: sample it, check clearance to every `Ep2TownFolk` and solid, choose the side that clears.
- Footprint (collision for the horse) moves WITH the cart each frame (l.~1266 uses `_wagon_shift`: switch it to the cart's pose).
- If the donkey cart GLB has no walk clip, add one (Blender headless) or drive the legs with a simple cycle: frozen legs fail the gate.

## "Make this clearer" (the CLAIM OFFICE board)
Readable from 15 m on the approach at dusk: bigger letters, high contrast (light lettering on dark board or the reverse), lit by the
scene or a lantern, facing the rider's approach, glyphs covered (`ep2-ui-glyph-coverage`). Measure the text's on-screen height
(>= ~18 px at 1280x720 from 15 m) in the gate. Keep L7's placement on the cart body.

## Gate
Track the cart for the whole pull-out: heading change follows velocity direction (angle between them < 15 deg while moving, so no
sideways slide), wheel rotation matches distance, donkey clip = walk while moving, min distance to every standing person >= 0.8 m.
Mutation: restore the sideways lerp -> fail.

## Implemented (2026-12-18, FIX THE SHIT 7 M6)
- `auction_road.gd`: the claim cart is `Ep2RoadCart` (walking donkey, rolling wheels, seated driver), node name kept `ClaimWagon`.
  `enum CartMove {BLOCKING, CLEARING_WAIT, PULLING_OUT, PARKED}` owned by the room; `cart_pose(m)` is the planned path (a quarter arc
  R 6 m from across the road round to up the road, away from Lil Blunt, then 3 m on to the verge at d -5.6); the heading is always the
  path's tangent; `advance_motion(delta, travelled)` drives the walk clip and the wheels by distance. `_cart_way_blocked` makes it wait
  for a horse or a person standing in its way. `cart_push` is the oriented footprint `_collide` uses, from the cart's own pose.
- The certificate officer stands at `OFFICER_D` 4.6 (behind the tailboard; closest approach over the whole drive 1.65 m).
- The board: `sign_CLAIMOFFICE.png` is a two-line 1024x480 placard (`paint_town_signs.py PLACARDS`), 2.45 m wide, standing on each side
  rail, with a lantern on a bracket above it. CLAIM OFFICE capitals ~10.9 px at 10 m, ~0.2 m tall.
- Gate `tests/ep2_m6_cart_move_test` (18, `EP2_M6_CART_MOVE`); mutation: the old sideways lerp fails 6 (heading 180 deg, officer 0.00 m).
  Shot `tools/ep2_shots/m6_cart_move_shot.tscn`; board `docs/captures/fix-the-shit-7/m6/m6_board.jpg`.
- Headless dummy renderer prints `Parameter "m" is null` from the road cart's reins mesh: noise, also in the woods.
