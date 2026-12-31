---
name: ep2-world-always-complete
description: Everything that exists in the Episode 2 world is in sight from everywhere it should be, all the time - the forest, the mesas, the town and the auction grounds stand on the horizon of the whole ride to Logan's Lake, after Continue as much as after a ride in from the town, and the wood keeps its trees when he comes back. A place whose time has not come is shown and guarded by people who turn him back, never left out of the world. Use for "why isn't the forest in the background", "why don't we see the auction", missing trees / mesas / rocks, a bare desert, an area he must not enter yet, and before calling any outdoor room or route done.
argument-hint: "check | add a landmark | guard a place"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# The world is always complete

Founder, 2026-12-28 (`docs/founder-feedback/2026-12-28_one_world_ride/`): this is one environment that constantly has all of its elements
in it. The forest must be in the background and the auction in sight on the way to Logan's Lake. Nobody may go to the auction early, but a
player who does is turned back, and the gentlemen there tell him he is way too early.

`ep2-world-is-one-place` guards the hand-over (nothing changes). This skill guards the inventory (nothing is missing).

## Rules
1. **Every way in gives the same world.** Test each outdoor room entered three ways: ridden into, Continue (the room alone, nothing visited),
   and back again. Most missing-landmark faults only happen after Continue, because the neighbour room was never built.
2. **A landmark is owned by one builder and placed in one frame.** Room B shows room A's thing by calling A's builder or copying its nodes at the
   survey offset, never by placing it again by hand. (The trail placed its own mesas with town numbers: 1.2 km out.)
3. **"Not yet" is a person, not an absence.** A closed place is drawn, and somebody there stops him, says why, and he is led back in the
   same world: no wall in the desert, no fade, no teleport. He can try again and hear it again. If the men are dead the bar still closes the road.
4. **A copy never shares a MultiMesh with its original.** Two rooms on one MultiMesh can lose their trees together.
5. **The last room of a ride is checked too.** The auction road owns a rim of mesas (`auction_road.gd` `_build_rim`) and hides it only while a
   lent room is drawing its own. Entered by Continue or from Logan's Lake, it once had a bare horizon. Test each way in.
6. **A thing he reaches for from afar must read from afar.** Look at the picture at 400 m: haze bleached the auction hall into the sky.

## Where it lives
| What | Where |
|---|---|
| The wood is built when the town or the trail has none | `ep2_session_root.gd` `_needs_world_woods`, `_drive_world_woods` |
| The wood on other rooms' horizon | `ep2_woods_horizon.gd` `adopt` (copies every `Forest*` piece) |
| The tree line west and east of the wood, so it spans the ride | `woods_quad.gd` `_build_forest_wings` |
| Trees planted afresh each time he rides back in | `woods_quad.gd` `renew_forest`, called by `world_routes.gd` `travel` |
| Mesas, scrub and rocks for town and trail | `gold_town.gd` `build_town_desert` |
| The auction grounds before the river battle, and the two men | `ep2_auction_early.gd`; the ride down to them `lake_trail.gd` `_move_branch` |
| "River battle done" | `auction_fork_open`, set every tick by `world_routes.gd` |

## Missing trees in the wood (founder picture 2, 2026-12-28)
Trunks, crowns and ferns were gone while logs, rocks and road still drew. **The cause was not reproduced**: town, trail and story orders on the
exact live build, and a browser run, all drew every tree. The missing set is exactly the pieces `adopt` shared between rooms. The remedy is
rule 4 plus `renew_forest`. If it is reported again: read the console for `[FOREST] n of m pieces were missing on the way back in`, ask which rooms
he had visited, and do not call it solved because the gate passes.

## Check
- `tests/ep2_one_world_ride_test.tscn` (26 checks): Continue on the trail, forest cover by station, mesas, auction in sight, the turn-back,
  the swap to the real road, trees after coming back with every piece removed.
- Pictures: `tools/ep2_shots/one_world_trail_shot.tscn -- resume=1 only=trail at=20,110,150` (after Continue), `only=branch` (the turn-back),
  `only=woods`. Look at every direction, not only ahead.
- `tests/ep2_horizon_post_smoke_doorman_test.tscn`: mesas on the auction road entered on its own. Pictures all round, by way in:
  `tools/ep2_shots/horizon_1230_shot.tscn -- route=trail|lake|alone`.
- Adding a landmark: add it to this table, to the gate, and look at it from the town, three trail stations and the lake.
