---
name: ep2-solid-people
description: Nobody in Episode 2 sits THROUGH a seat, runs THROUGH a floor or walks THROUGH another person. Use for any "sits through the bench / chair / bed", "sinks into the seat", "runs through the floor board", "walks through Utah / Rich / me / each other" report, and BEFORE adding or moving a seat, a sitting clip, a walker, a route or a new person in any Episode 2 room.
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Solid people

The founder reported these three faults more than once. The rule "never walk through each other" was already written in three skills, but
only `Ep2Actor` (Inferno, the bears) obeyed it and no test looked at Rich, Utah, the Sheriff or Mike Dean. **A rule without a check does
not hold.** Every new seat, walker or room goes into one of the two checks below in the same commit.

## 1. Sitting: on the seat, not in it

- A sitting clip fits one seat height. Never play a clip made for another chair and never place a person at the middle of the furniture.
- The error that keeps coming back: placing the **hips bone** on the board. The hip joints hang about 7 cm under that bone and the thigh is
  another 10 cm deep, so the body ends up inside the wood. The **hip joints** belong 7 to 16 cm over the board.
- Street benches: `Ep2TownPeople.sit_now` / `_step_bench` (turn, sit down, sit, get up). Clips: `Ep2SeatPose.install(folk, seat_top, over,
  prefix)`, made on the person's own rig; `BENCH_OVER` holds the depth of each body.
- Saloon chairs: `Ep2DrinkPose.HIPS_OVER`. Auction: `HIP_ABOVE` in `chamber/auction_hall/seated.gd`. Miner's crate: `_seat_crate` cuts the crate to him.
- A board higher than the knees (over about 0.46 m) makes the legs stick out: lower the seat, do not lift the person.
- Greeting, talking and being startled happen from the seat. Walking or fleeing starts with standing up.
- Measure: `Ep2SeatFit.measure(folk, seat_triangles, ahead)` gives the hip joints over the board and the back through the backrest, in cm.
  Skirts and coat tails hang through any seat, so read `hip_cm` first and then look at a side view.

## 2. Floors: on top of the boards

`use_height = true` without `ground_fn` walks a straight line between waypoint heights, through every porch and step on the way.
Set `ground_fn` on every such walker (`Ep2GoldTown.ground_y`; Mike Dean: `GoldTownChamber.minister_floor`). Background: `ep2-boots-on-the-boards`.

## 3. Walking: round people, or wait

- Every `Ep2TownFolk` that walks near others gets `bodies_fn` (who is there: position and radius) and `way_fn` (where he may be turned to,
  so going round a man never puts him in a wall). In the town: `_minds_the_others(folk)`. He goes round, or stands still while `held_s` rises.
- Two workers in one shop: give each brain the `other` (`Ep2ArmoryBrain`). They never choose the same place, and one steps aside.
- Lil Blunt blocking the only way: `_give_way` eases him aside after `GIVE_WAY_S`.
- Boarding, a doorway, a ladder: one at a time.
- Leave out only people a script moves as one party (the Sheriff leading Lil Blunt under arrest).

## Checks (GitHub runs both)

```bash
godot --headless --fixed-fps 60 res://tests/ep2_seat_fit_test.tscn        # seats and Mike Dean's run
godot --headless --fixed-fps 60 res://tests/ep2_right_of_way_test.tscn    # every pair of people, town and auction
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 640x480 \
  --path . res://tools/ep2_shots/touches_shot.tscn -- out=.farm/seats mode=bench     # or mode=seats, mode=minister (old=1: before)
```

Both contain a control that must fail (an elder at the middle of the board, two men with `bodies_fn` removed). Keep the controls. Always
use `--fixed-fps 60`: without it the timing checks fail at random on a busy machine.

## Not covered yet

The hotel's beds and chairs (`ep2_grand_hotel.gd`, `ep2_hotel_guest.gd`), the getaway wagon and `river_cover.gd`. Add a room to the checks when you work in it.
