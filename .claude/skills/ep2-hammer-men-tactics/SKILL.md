---
name: ep2-hammer-men-tactics
description: How Hammer's men fight Lil Blunt on the lake trail, the day-88 ridge and the river rafts in GM Game Episode 2 - who charges, who holds a rock, how many guns are up at once, ridge posts, uphill aim from rafts, and why hip fire must hit. TRIGGER on "Hammer's men are dumb", "they walk up and don't shoot", "not aggressive", "more men on the ridge", "aim upwards", "can only hit them when I shoulder the rifle", "Borchardt men", "Winchester men behind the rocks".
---

# Hammer's men: tactics

## The rules
1. **The gun decides the man.** A Borchardt man charges; an 1886 man stays behind his rock and shoots from range. `LakeTrailChamber.is_rusher(i)`
   reads `Ep2HammerLoadout.LAKE_TRAIL`, so changing a gun changes the behaviour. Never add a second role table.
2. **Nobody near Lil Blunt is idle.** A man gives up only when he has been ridden past AND is more than `GIVE_UP_RANGE` away. Switching a man off
   by the route distance of his rock leaves chargers standing beside the player with their guns down.
3. **A charger keeps coming while he aims** (`RUSH_AIM_SPEED`), and comes on again if Lil Blunt moves off (`RUSH_AGAIN`).
4. **Every shot has a tell** (glint, gun up) and misses a man who moved. More pressure comes from more guns and shorter gaps, never from
   removing the tell.
5. **The cap on guns up at once never silences a man at point-blank** (`POINT_BLANK`).
6. **His bullets go where the reticle is.** `RiverCoverChamber._hip_line`: a live target on the look line is hit from the hip as from the
   shoulder. The gun's spread only applies when nothing is there.

7. **Landed rounds are spaced** (`SHOT_MERCY`): he can be shot at by many guns, but not hit three times in a breath.
8. **A rigged man never hides his gun** (`_show_gun`), and no fir stands on a man's rock (`_on_a_bandit`).
9. **Nobody appears.** Ridge men (`_man_the_ridge`) and wood men (`_man_the_wood`) are built with the room and stand at their posts while he walks up.
   They fire once they have a clear line to him (`_has_line_on_him`), not when a gate starts.
10. **Everyone feels the pickaxe.** `_pick_man`: the first blow shoves him back and staggers him (`Ep2TownFolk.reel()`, he cannot fire for `PICK_STAGGER_S`),
   the second kills. A man within `POINT_BLANK` never waits his turn to shoot.
11. **Raft crews come in ranks** (`RAFT_CREWS`): the first two rafts hook the crate, the rest hang back and shoot. Wood men step out of the brush, fire, step back.

## Where things live
| What | File |
|---|---|
| Trail men, charge, aim cap | `src/episode2/chamber/lake_trail.gd` (`_tick_bandits`, `_tick_rush`, `_run_at_player`) |
| Which man has which gun | `src/episode2/actors/ep2_hammer_loadout.gd` (`LAKE_TRAIL`, `RIDGE`) |
| Ridge posts and pressure | `src/episode2/chamber/river_cover.gd` (`WATCH_POSTS`, `SHOOTERS_BY_GATE`, `WATCH_GAP`, `WIN_SPOT`) |
| Raft crews | same file (`_spawn_raft`, `_step_raider`, `_raider_aim`) |
| Run, run-and-aim, aim, uphill aim, saddle aim clips | `src/episode2/actors/ep2_gunman_pose.gd` |
| Bending the baked rifleman uphill | `Ep2HammerLoadout.aim_up` / `bent_mesh` |

## Traps
- `RIDGE` and `WATCH_POSTS` must be the same length. A new post is snapped to the ridge by `ridge_nearest`; keep posts over 5 m apart.
- The rifleman GLB has no skeleton, only an "Idle" and a "Draw" mesh. He stands bladed, so his barrel points about 20 degrees off his facing:
  add `aim_yaw_offset()` whenever he aims, or he visibly aims past the player.
- `bent_mesh` costs a full vertex loop. It is warmed in `_build_steps`; do not call a new step size in play.
- Clips are shared per body and size through `Ep2GunmanPose._solved`. A new clip needs adding to that cache too.

## Gate
`tests/ep2_hammer_men_river_test.tscn -- trail ridge raft`, plus `ep2_hammer_pursuit`, `ep2_ridge_winchesters`, `ep2_day88_range`, `ep2_shot_truth`.
Look at it: `tools/ep2_shots/hammer_ridge_river_shot.tscn -- out=<dir> part=charge|ridge|raft`.
