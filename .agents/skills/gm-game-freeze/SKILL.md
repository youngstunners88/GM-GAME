---
name: gm-game-freeze
description: Diagnose and repair GM-GAME freezes, stalls and lost controls in battles or room transitions. Use for recurring Episode 2 lockups including the Day 88 shipment and the ride from Logan's Lake to the auction.
---

# Reproduce the player's route

Record the served BUILD, device, browser, input, last moving object, audio, and whether the picture recovers. Use an isolated save. Run the preceding room through the first playable action in the next one, then repeat on Continue and after a retry. Keep story state, inventory, gate count and horse intact.

1. Capture elapsed wall time between frames externally. Bound each run with a timeout. If frames stop, sample the main thread and check console, WebGL context loss, and memory. If frames continue, trace input, pause, beat, resolution, next room ID, build index and handoff predicate. Check both the sender and receiver of one-shot signals.
2. On Godot 4.3 run the following from the project root with the Episode 2 extras imported. Substitute the affected room IDs and extend the route probe for other rooms.

   ```sh
   GM_PREBUILD_IDS=river_cover,logans_lake,auction_road GM_PREBUILD_WARM=1 timeout 120 godot --headless tools/ep2_perf/prebuild_steps.tscn
   timeout 120 godot --headless tools/ep2_perf/route_cost.tscn
   ```

3. Compare cold and repeat runs on the same machine. Measure setup, first tick, wave creation, retries, preview duplication and teardown separately. A single callable or recursive duplicate can exceed the entire frame budget. Inspect counts of descendants and retained rooms. Check missing or late extras before trusting a fast run.
4. Fix the measured operation. Preserve encounters, visual continuity, save semantics and access controls. Gate work on readiness and keep fallback paths for delayed packs. Add a regression that fails before the change.
5. For this route run tests/ep2_{river_cover,day88_dock,day88_range,logan_return_stall,auction_fork,auction_hall_once}_test.tscn individually. Inspect script errors even on exit 0. Repeat the real route without forced build completion or idle waits. Check crate delivery, remount, fork, claim and hall entry.
6. Verify the nonthreaded web build with frame timings and controls. Report source, local timings, exported replay and served BUILD separately. A headless pass cannot establish browser responsiveness.
