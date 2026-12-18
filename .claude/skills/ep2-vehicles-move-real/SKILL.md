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
