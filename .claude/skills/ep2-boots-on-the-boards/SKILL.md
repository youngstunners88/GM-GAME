---
name: ep2-boots-on-the-boards
description: Nobody in Episode 2 walks INSIDE a porch, deck, step, stage or raised floor. Use for any "walks in the floor", "sinks into the porch", "feet under the boards", "legs cut off at the shins", "walks through the steps" report (Utah on the Armory porch, townsfolk at shop porches, the auction door guard), before adding any walker route that crosses a raised surface, and before adding a building with a porch.
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Boots on the boards

## The cause (it has come back more than once)

Episode 2's walkers (`Ep2TownFolk`) get their height one of two ways:

| Mode | Height comes from | Fails when |
|---|---|---|
| `use_height = false` | `ground_fn(position)` every frame | the surface is missing from `ground_fn` (a new building's porch never added) |
| `use_height = true` (authored route: the Armory brain, shop visits, the auction cast, the dock) | a straight line between two authored waypoints' `y` | a waypoint is authored at y = 0 on a raised deck, or a leg crosses a deck edge or steps between two waypoints |

The second is the trap: a leg from the street (y 0) to the porch (y 0.44) interpolates height in a
straight line, so at the deck edge the boots are ~0.25 m inside the boards. Utah's Armory spots
`door` and `porch` were authored at y = 0 on a 0.44 m deck: he walked 44 cm down inside it.

The old grounding sweep only checked people standing still on `use_height = false`, so every
authored-route walker was invisible to the gate.

## The rule in code (one place)

`src/episode2/actors/ep2_town_folk.gd`:
- With `use_height` on and `ground_fn` set, `ground_fn` is the **lowest** the boots may go: `place()` and
  `walk_to()` raise an authored point to the floor there, and `step()` never lets `_floor_y` sink under it.
  Authored heights can still lift a walker above the floor (stairs, the Armory gallery at 3.8 m, seats).
- A leg whose both ends are on the floor (`_follow_ground`) follows `ground_fn` over the boards and steps
  between them instead of a straight line, so he neither sinks at the deck edge nor floats off the last step.

So the whole fix for a new place is: **give the walker a `ground_fn` that knows the surface.**

## Checklist for a sinking report

1. Find the walker's mode: `grep -n "use_height\|ground_fn" <scene>.gd` near where the actor is built.
2. Measure the real surface, never guess it: ray-cast the building GLB down at a grid of points
   (Blender `BVHTree.ray_cast`; `bpy` from PyPI works headless when blender.org is blocked). Note deck height,
   depth, width, landing and each step's front edge and height.
3. Put that profile into the scene's floor function (town: `Ep2GoldTown.ground_y`; the two-storey Armory is
   `Ep2GoldTown.armory_ground_y`, constants `ARMORY_*`). The player and everyone using that function then agree.
4. Set `ground_fn` on every walker there. Town: `Ep2GoldTown.ground_y`. Auction hall: `stage_floor`.
   Do NOT use a floor function that depends on the player's state (the Grand Hotel's `floor_y` tracks the
   player's storey): it would lift ground-floor walkers onto the upper storey.
5. Extend the gate (below) with a check that walks the exact route and fails on > 2 cm under the boards.

## Gate

`tests/ep2_town_grounding_test.tscn`:
- `ground_y` profile checks for every porch, including the Armory's deck, step and shop floor,
- a synthetic authored route off a porch (the bug's minimal repro),
- Utah's real `door -> porch -> lane` walk on the Armory brain, sampled every frame,
- the town sweep checks **everyone**, walking or authored, against the floor under them.

## Places covered (2026-12-21)

| Place | Walkers | Floor function |
|---|---|---|
| Gold town porches (Certificates, Saloon, A-F) | town crowd, back-lot miners, stockpile workers, Sheriff, opponent, shopkeepers | `Ep2GoldTown.ground_y` |
| Two-storey Armory (porch 0.44, steps 0.30 / 0.15; shop 0.0, the height the gun lesson is set at) | Rich, Utah | `Ep2GoldTown.ground_y` -> `armory_ground_y` |
| Auction hall stage and treads | the hall cast (`_person`) | `Ep2AuctionHouse.stage_floor` |
| Day-88 dock | Rich, Utah | authored deck height (`DOCK_DECK`), no crossing |
| Grand Hotel | the parlour women | authored (player-storey floor function is unsafe) |
| Auction door guard | static | ray to the porch deck (L9) |

Add a row when you add a raised surface or a walker route.

## Inside a room with a scripted scene
The floor function must return the height the scene's spots were set at, not a freshly measured plank height. Raising Rich 5 cm inside the Armory put his hand 5 cm off the Sharps in its case, and the rifle jumped at the pick-up and the put-back (`tests/ep2_rich_jitter_test.tscn`, which only reaches the lesson on CI).

## The other cause: the clip, not the floor
If he sinks on a flat floor, and only while he moves, the walk clip was made for another skeleton (Inferno: 9 to 22 cm under at every moment
of the stride, planted boots sliding 57 cm). Measure the skinned soles through the whole clip, not the actor's `y`. `Ep2BullGait` keeps
his clip (stride, knees, heel kick), levels each boot that carries him and holds it still; never swap in a new walk (`ep2-fix-one-keep-the-rest`); gate `tests/ep2_bull_boots_test.tscn` (`-- old` shows the library clips). Pictures:
`tools/ep2_shots/bull_boots_shot.tscn`, `bull_boots_rooms_shot.tscn`.
