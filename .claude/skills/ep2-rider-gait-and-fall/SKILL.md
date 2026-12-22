---
name: ep2-rider-gait-and-fall
description: Make a mounted character ride and fall believably in GM Game Episode 2 - a gallop built from the horse's own standing pose, horse speed by acceleration instead of being placed, a rider who moves with the saddle, and being thrown off when shot. TRIGGER on "riding spastically", "incoherent riding", "improve their stride", "gallop", "the way they fall off the horse", "horse slides", "sped-up walk".
---

# Riding and falling

## Why riding looks spastic
1. A walk clip played at gallop speed: the legs blur.
2. A rider placed at `player - lag` every frame: he inherits every change of the player's speed and yaw.
3. A rider on his own sway clip, out of step with the horse.

## The build
- **Gait:** `Ep2HorseGait` (`src/episode2/actors/ep2_horse_gait.gd`). `install(anim)` keys `horse_run` from the standing pose, `drive(anim, pace, walk_speed)`
  picks stand / walk / gallop with hysteresis and sets the clip's speed from real ground speed. The body keeps a gentle rise and fall. Solving its height from the lowest hoof at every key makes the back pump 15 cm out of step with the rider.
- **Pace:** the horse has a speed (`pace`) that changes by `RIDER_ACCEL` toward the speed that closes the gap. Position is integrated from it. Yaw turns
  at `HORSE_TURN_RATE`.
- **Rider:** `Ep2HorseGait.seat(phase)` gives the saddle's real rise and pitch, baked off the horse's back when the clip is built, plus his own lean.
  The horse's back is at 1.49 m, so his hip joints go at about 1.58 m (`RIDER_HIP_LIFT`); lower than that and he is inside the horse. His hips are pinned to the saddle, his gun is in his hand
  (`Ep2GunmanPose.RIDE_AIM`), and he turns only a little in the saddle.
- **Fall:** `_begin_rider_fall` moves him out of the horse's frame first, then gives his hips the horse's speed plus a throw to the outside. He tips back,
  hits, rolls about his own length, and settles flat through `Ep2TownFolk.fall_dead` so corpses and drops work as usual.
- **Loose horse:** it keeps its pace, eases off the trail, slows (`LOOSE_BRAKE`) and stands. It must stay takeable.

## Checks that catch bad motion
Per frame: position step minus `pace * dt` under 3 cm, yaw step under the turn rate, pace change under the acceleration. During the fall: no step of the
hips larger than speed allows. A still of the end pose proves none of this.

## Gate
`tests/ep2_hammer_men_river_test.tscn -- rider`, `ep2_hammer_pursuit`, `ep2_lake_trail`, `ep2_corpses_lie_down`. Look at the strip from
`tools/ep2_shots/hammer_ridge_river_shot.tscn -- out=<dir> part=rider`.
