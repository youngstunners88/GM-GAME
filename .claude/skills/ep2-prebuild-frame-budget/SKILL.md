---
name: ep2-prebuild-frame-budget
description: Find and remove frame stalls in Episode 2 transitions ("jams", "glitch delay", "freezes for a second" at the quad, the elevator door, the lake ride). Measures every background prebuild step of the next room, because one step always runs inside one frame. TRIGGER on any stall/hitch/jam/delay report at a room hand-over, before touching transition code.
---

# Prebuild frame budget

**Why stalls happen.** `Ep2SessionRoot._drive_prebuild` advances the next room's `prebuild_step(7 ms)` every frame. A step can stop
only at its `Ep2Slice` pause points (`if Ep2Slice.due(): await Ep2Slice.next()`, skill `gm-game-freeze`); the work between two of
them is **one frame**. A 0.3 s stretch is a visible jam; a 9 s stretch is a freeze. Rooms are requested at
story moments (the woods at the lift doorway, the town at the quad's REVEAL, the trail at GEARED), so a heavy step lands right
where the founder is looking.

## Measure first (never guess)

```bash
GM_PREBUILD_IDS=gold_town,woods_quad,mine_lift GM_PREBUILD_WARM=1 XDG_DATA_HOME=$(mktemp -d) \
  timeout 300 flock /tmp/gm-godot.lock .godot-cache/Godot_v4.3-stable_linux.x86_64 --headless --path . tools/ep2_perf/prebuild_steps.tscn \
  2>&1 | grep -E "PREBUILD|ms  step"
```
It prints each room's total and its heaviest steps (headless desktop CPU; the browser is slower, so treat >100 ms as a stall).
Warm rows (second build) separate disk loading from build work. To look inside one step, time its sub-calls the same way.

## Measured 2026-11-01 (founder residuals)
| Room | Before | After | Cause |
|---|---|---|---|
| gold_town (requested at the quad) | 17.4 s, one 14.7 s step | ~3 s, max ~0.8 s | crowd street graph: `Ep2TownNavigation.configure` tested 130k points against every wall (8.8 s) |
| woods_quad (requested at the lift doorway) | 14.6 s, one 12.7 s step | 3.3 s | same graph inside `_build_town` |
| lake_trail | 13.5 s | 2.5 s | same graph inside `_step_departure_yard` |

## Rules
1. **Fix the cost, keep the answer.** The nav fix buckets walls/props in 4 m cells; the graph is identical (points, edges) and
   `tests/ep2_founder_residuals_1101_test` proves equivalence on random points. Never "speed up" by changing what is built.
2. **Add pause points to heavy steps** (`gm-game-freeze` section 3), or split them into several entries of `_build_steps()` (each must be callable on its own frame). Keep the old one-shot
   function as a wrapper that calls the parts, for any direct caller.
3. **Don't move a request a test pins** (seamless_chain/interlude pin the woods request at the lift doorway). Instead,
   `PREBUILD_SETTLE` (1 s) holds steps off just after a request so the crossing frames stay clean; a room waiting on the build
   never holds off.
4. **Make optional views lazy** (new armory guns build on first equip, not in every room's first-person step).
5. Remaining big steps (>0.2 s): `Ep2GoldTown.build` (~0.6-1.2 s), the crowd build (~0.8 s), player body/first-person (~0.25 s
   each), Inferno (~0.25 s). Next candidates for splitting - measure, split, re-measure.

## FIX THE SHIT 7 M4 (2026-12-18): the remount after day 88
Back at the lake from the ridge, Logan's Day-88 line holds the auction road's build (J11), so its 75 steps (cold: `_build_wagon` 427 ms,
player body/first person 265-353 ms, hall people 100-230 ms each) ran the moment he stopped talking: on [E], the heed and the walk-in
(190 / 132 / 120 ms frames). `LogansLakeChamber.prebuild_quiet()` now also holds from [E] until MOUNT_SETTLE (1.5 s) in the saddle.
Gate `tests/ep2_m4_remount_frames_test` (real frames; mutation without the hold fails). Board `docs/captures/fix-the-shit-7/m4/m4_board.jpg`.
Those steps are split per person and per model now (next section but one).

## A run resumed at the lake (2026-12-23)
No trail is in the world, so riding out built the whole trail in one 2.9 s frame. `_on_prebuild_requested` now builds `lake_trail` there instead of
the auction road (the trail asks for the road near the fork), and the lake's mouth waits on it (`_wants_handoff`, `world_routes.tick`). Gate
`tests/ep2_lake_resume_trail_test`. `auction_ride_audio.tscn -- scale=1` run headless prints every frame over 60 ms on the ride. See the next section
for the auction road's own steps.

## The auction road, built on the ride (2026-12-28)
- **Measure:** `tools/ep2_shots/auction_ride_audio.tscn -- out=DIR step=100000 long=25` headless names the build step of every long frame.
  `GM_PREBUILD_MS=7` with `tools/ep2_perf/prebuild_steps.tscn` lists the build alone, one row per frame. Run the ride twice: small frames vary a lot.
- **Causes, in order of size:** a model read inside `_person` (warm it first), several people in one job, a script in the streamed pack compiled on the
  ride (`Ep2SessionRoot.HALL_SCRIPTS` compiles the big ones with the session), things made on a room's first tick (`_ensure_cert`, `_ensure_hooves`),
  twelve bison at once (`Ep2Stampede.ready_one`), and the trail taken out of the world and put back in one frame at the fork.
- **Pause only where nothing is half registered:** after `add_child` and naming, before dressing. Callers must `await`; a helper that returns a value cannot pause.
- **Gate:** `ep2_build_slice_test` builds the road both ways and compares every node, and fails when pause points are lost.
- STILL OPEN: the hand-over at the fork is 110-118 ms; one picture of Inferno Bull is about 100 ms when a run is resumed at the lake.

## The walk to Logan
Two builds ran whole in one frame each as he came near: Logan's dock gait and the river wood (110-115 ms). They now build in slices; worst frame on the walk
33-37 ms (native, not measured in a browser). `tools/ep2_perf/lake_arrival_frames.tscn` prints the frames.

## After Mike Dean's last word (2026-12-29)
The next room must not be saved up for the moment a talk ends: the whole lake trail was being built in the 1.6 s after his last word (24 slow frames,
worst 118 ms native). It is now built in thin slices while he talks, with a rest of `Ep2SessionRoot.TOWN_REST` times the work after each. Nothing over
33 ms after the last word. Not measured in a browser. Gate: `tests/ep2_after_minister_test`.
