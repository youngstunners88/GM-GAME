# ADR: Hammer's men, mounted riders and the Shipment haul (2026-12-22)

## Status
Accepted

## Context
Hammer's men walked up to Lil Blunt without shooting, riders slid behind him on a sped-up walk, hip fire could not hit the ridge,
raft men aimed level, and bears tipped the Shipment where it floated. Skills: `ep2-hammer-men-tactics`, `ep2-rider-gait-and-fall`,
`ep2-bison-herd-impact`, `ep2-shipment-haul-rope`. Gate: `tests/ep2_hammer_men_river_test.tscn`.

## Decision
1. **The gun decides the role.** `LakeTrailChamber.is_rusher(i)` reads the loadout table; there is no second role table.
2. **Code-built clips.** `Ep2GunmanPose` and `Ep2HorseGait` solve their clips on the existing rigs at build time and share them per body, so
   the pack gains no animation files. The gallop also bakes the saddle's height and pitch, and the rider is pinned to that.
3. **Riders have a speed.** A horse accelerates toward the gap it wants; its position is integrated from its pace, never assigned.
4. **Hip fire goes where the reticle is.** A live target on the look line is hit. The gun's spread applies when nothing is there.
5. **The haul is a distance.** `_crate_board / BOARD_TIME` is how far the Shipment has been dragged to the far bank. In the water the current
   takes it back; on the bank only the rope does. `Ep2RiverRope` draws the rope, `river_cover.gd` owns the rules.
6. **More guns, spaced hits.** Pressure comes from more men and shorter gaps. `SHOT_MERCY` keeps landed rounds 4.5 s apart.

## Consequences
- `RIDGE` and `WATCH_POSTS` must stay the same length (14).
- The rifleman has no skeleton: aiming uphill bends his mesh in cached steps, warmed during the build.
- Lil Blunt's own horse still uses the walk clip.
