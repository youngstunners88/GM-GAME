---
name: ep2-one-horse-one-world
description: The horse he walks up to is the horse he rides, and the world does not change under him when he mounts (founder 2026-12-09, FIX THE SHIT 2 G5-G7). Use for picking/mounting a horse at Dude's (swaps, "select", the coat turning brown), the first mount from the town to the lake trail (topography morphing, the road back to the forest from Dude's), and the ride after it to the auction ("the road is not the same", cannot reach the auction). Carries the files, the leads and the bars.
argument-hint: "horse | mount-world | road | gate"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# One horse, one world

His words (`docs/founder-feedback/2026-12-09_fix_the_shit_2/FIX_THE_SHIT_2.md`):
> "when lil Blunt selects a horse it switches with another!!! I want him to select a horse and fucking ride it mounting
> it. There should be a select feature its just mount. And when he mounts the fucking horse changes to a brown horse"

(Read "There should be a select feature its just mount" as "there should be NO select feature, it's just mount": the
sentence before says he wants to walk up and ride. If you read it the other way, ask in `findings/founder_questions.md`.)

> "the road back to the forest from Dude is fucked as the scene changes when Lil Blunt mounts for the first time and
> totally changes the topography ... I want it to be that the world constant is in one atmosphere and not morphing"
> "There's a glitch after Lil Blunt mount and goes to the auction, The road is not the same. I wasnt able to go to the
> auction because the glitch doesnt allow me to."

## How it is built now (master d40a60b)

**The horse (G7).** `src/episode2/chamber/ep2_stable_yard.gd`:
- `RAIL := 1` (122-126): he mounts at the rail. `try_choose()` (762-770) on [E] beside a horse sets `_chosen_horse`
  and `_bring_to_rail()` (797+) **leads the picked horse to the rail and walks the rail horse to the picked horse's
  spot**. That is the swap he sees. `mount_ready()` (783) waits for the lead.
- `chosen_coat()` (845) falls back to `"brown"`; so does `gold_town.gd` 1751 (`_resolve({... "horse_coat": ... else
  "brown"`). `Ep2HorseCoat.ridden` carries the coat: set in `lake_trail.gd` 390-391, applied again in
  `logans_lake.gd` 978 and `auction_road.gd` 945. `Ep2HorseCoat` is `src/episode2/art/ep2_horse_coat.gd`.
- The trail's departure copy: `lake_trail.gd` 231-247 `_step_departure_yard()` calls `bring_to_rail_now(horse_index)`
  and hides the rail horse (the player's horse replaces it).
- Lead for "turns brown": any path where `_stable_yard` is null, `horse_index`/`horse_coat` is missing from the
  hand-off, a save from before 2026-11-22 (`_chosen_horse <= 0` -> RAIL, 1279), or the trail's own `_horse` built
  before `Ep2HorseCoat.apply`. Log the coat at every hand-off on the real path.

**The world at the first mount (G6).** Mounting at Dude's ends the town room: `gold_town.gd` `Beat.DONE` ->
`_resolve({"next_chamber": "lake_trail", ...})` (1751). The lake trail adopts the town's visuals
(`adopt_departure`, `restore_departure`) but **hides the town's `DesertFloor` and lays its own 1600 x 1700 m floor**
(`lake_trail.gd` 270-275, `FLOOR_SIZE`, `FLOOR_CENTER`, `TOWN_FLOOR`, `_hidden_town_floor`), with its own light and
scatter. That swap at the moment he mounts is the prime suspect for "totally changes the topography". Hand-overs live
in `src/episode2/session/world_routes.gd` (`travel` 44+, `continuing_story`, `_world_revisit`). The way back to the
forest from Dude's after that is the trail room's copy of the town, not the town.

**The road to the auction after the mount (G5).** F9 shipped on 2026-12-09 (`ep2-auction-road-f9`, `f9_findings/`).
It measured the path lake -> trail -> fork -> road. He reports the glitch **after mounting**, on the way to the
auction, and that it blocks him. Reproduce first: which build he played, where he mounted (Dude's? the lake?), and what
stops him (a wall, a fall, a missing hand-over, a room that never loads).

## The bars (be-delusional)

- **G7 horse identity.** Target: **100% of frames, from the first look at the paddock to the auction porch, show the
  same horse (index, coat, saddle) under or beside him; 0 swaps, 0 coat changes.** Radical subtraction: delete the
  select/lead/rail machinery (`try_choose`, `_bring_to_rail`, `_leads`, `mount_ready`'s wait) and mount the horse he
  walks to with [E] after it is paid for; keep only what the paid sale needs. Invariant: the sale (`horse_bought`), Dude
  not selling his own horse (index 0), F7's "horse walks to him, never reverses" (`ep2_horse_comes_to_mount_test`).
  Proof: a probe that records `(index, coat)` every frame through every hand-over, for each of the yard's coats.
- **G6 one world.** Target: **0 cm of terrain change at any world point he can see when he mounts**, and no change in
  light, fog or sky. Systematize: for every room hand-over in `world_routes.gd`, sample the ground height and the
  albedo at a grid of points in view before and after the swap; any delta over 5 cm or a visible colour step fails.
  Invariant: the 190 MiB pack cap, the non-threaded web export, the revisit routes (`ep2-revisit-route-integrity`).
  Honest floor: if two rooms cannot share one ground, prove the seam is out of view and the far terrain identical.
- **G5 the road after the mount.** Target: **the ride from the mount to the auction porch completes on every
  route he can take** (the session ride, both corridor edges, the cross-country line: `ep2-auction-road-f9` §1), with
  0 blocked frames and 0 INSIDE frames. Invariant: F9's gate `ep2_auction_road_f9_test` and `f9_ride_frames.py --gate`.

## Gate

`tests/ep2_one_horse_one_world_test.gd` + `.tscn`: horse identity through the hand-overs (headless-safe: read indices
and coats, not MultiMesh), the ground-height grid at every hand-over, and the route reaches `ARRIVE_S`. Pin it in
`.github/workflows/export-game.yml`. Mutation-check each part.
