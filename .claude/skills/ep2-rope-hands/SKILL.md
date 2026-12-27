---
name: ep2-rope-hands
description: Lil Blunt's own two hands working the rope at the ridge barracks in GM Game Episode 2 - swing, cast, reel in, haul hand over hand - with his gun put away while he does it. TRIGGER on "Lil Blunt's hands controlling the rope", "throwing the rope needs more detail", "put his weapon away for the rope", a rope that leaves no hand, a gun showing during the haul, or any new two-handed tool that must replace the gun for a while.
---

# Rope hands

## The rules
1. **One thing in his hands.** While `RiverCoverChamber.holding_rope()` is true the viewmodel is told `put_away = true`: the gun goes down and then
   is hidden. Aiming draws it again and drops the rope. Never draw a gun and the rope together.
2. **The rope always starts in a hand.** `ep2_river_rope.gd` takes its near end from the hands (`ep2_rope_hands.gd`), never from a fixed point.
3. **The throw is a sequence the player drives:** coil and swing while he holds, cast on the press, the line flies, a miss is reeled in, a hit goes
   taut; each press after that is one pull, hand over hand, and the crate moves with the pull.
4. **He throws where he looks.** Within `THROW_ASSIST_DEG` the hook finds the Shipment; wider than that it lands where he looked and misses.
5. **Same gloves** as the rest of the first person (see `ep2-lil-blunt-hands-arms`); fingers closed round the line, thumb over it.

## Traps
- `_tick_viewmodel` is overridden in the chamber; a room that skips the override shows the gun again after a checkpoint.
- Leaving the barrack, dying and `_retry_gate` must all coil the rope and give the gun back.
- The prompt says both ways on: look and throw, or aim to draw the gun.

## Gate and pictures
`tests/ep2_hammer_men_river_test.tscn -- haul`; `tools/ep2_shots/hammer_ridge_river_shot.tscn -- out=<dir> part=haul`. Look at swing, cast, taut
and two pulls: hands on the line in every picture, no gun. The rules of the haul itself: `ep2-shipment-haul-rope`.
