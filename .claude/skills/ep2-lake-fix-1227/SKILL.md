---
name: ep2-lake-fix-1227
description: Router for the founder's "Lake fix" notes of 2026-12-27 (eleven items) in GM Game - pauses near Logan after the trail fight, the meeting starting over after the horse is patched, Logan walking to the boat while he talks, Hammer's men ignoring the pickaxe or appearing out of nowhere on the ridge, more men on rafts and in the wood, blood in the water, rope hands with the gun away, the skateboard, the world looking different on the way back to Dude, and the lake song playing away from the lake. TRIGGER when any of these comes back or a neighbour of it is reported.
---

# Lake fix (2026-12-27)

His words and two pictures: `docs/founder-feedback/2026-12-27_lake_fix/`. Status: built and tested, **not founder-verified** until he says so.

| # | His note | Where it lives | Skill | Gate |
|---|---|---|---|---|
| 1 | Pauses near Logan | `actors/ep2_dock_gait.gd`, `chamber/ep2_river_wood.gd`: one slice per frame | `ep2-prebuild-frame-budget` | `tools/ep2_perf/lake_arrival_frames.tscn` (numbers, not a gate) |
| 2 | As if he sees him for the first time | `logans_lake.gd` `THANKS_LINE`: hello once, thanks after the salve | `ep2-logan-performance` | `ep2_lake_fix_1227_test -- meeting` |
| 3 | Walk while saying his last words | `logans_lake.gd` `_logan_may_go`, skiff `advance(delta, may_depart, may_board)` | `ep2-logan-performance` | same, `ep2_lake_art_test` |
| 4 | The man ignores the axe | `river_cover.gd` `_pick_man`, `Ep2TownFolk.reel()` | `ep2-hammer-men-tactics` | `-- ridge` |
| 5 | Men appear on the ridge | `_man_the_ridge` in the build, `_has_line_on_him` | `ep2-hammer-men-tactics` | `-- ridge` |
| 6 | More on rafts and in the wood | `RAFT_CREWS`, `WOOD_POSTS` | `ep2-hammer-men-tactics` | `ep2_hammer_men_river_test -- raft`, `-- ridge` |
| 7 | Blood for bears and raft men | `fx/ep2_blood_fx.gd`, `_bleed_in_water`, `_bloody_raft` | `ep2-hit-reaction-logic` | `-- ridge` |
| 8 | The rope hands, the gun away | `actors/ep2_rope_hands.gd`, `Ep2Viewmodel.put_away` | `ep2-rope-hands` | `ep2_hammer_men_river_test -- haul` |
| 9 | The skateboard | `src/dashmode/blaze_board.gd` | `blaze-magic-board` | `blaze_board_test` |
| 10 | Not the same aesthetic back to Dude | `LogansLakeChamber.hold_light_path`, `_stand_trail_behind_lake` | `ep2-one-light-path` | `-- world`, picture tool below |
| 11 | Lake song away from the lake | `LakeTrailChamber.hold_music`, `Ep2DrawMusic.leave_lake` | `ep2-town-score-lake-arrival` | `-- world` |

## Order of work when one comes back
1. Read his line and look at his picture. 2. Capture the same moment (`tools/ep2_shots/lake_way_back_shot.tscn -- case=ride|resumed`,
`hammer_ridge_river_shot.tscn -- part=fight|haul|ridge|raft`). 3. Run the gate: if it passes while the picture is wrong, the gate is
missing the case; add that case first. 4. Fix, capture again, compare side by side.

## Not proven
Frame times were measured natively, not in a browser. The background build of the lake during the ride still has frames of 25-90 ms.
