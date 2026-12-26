---
name: ep2-town-solids
description: Lil Blunt must not walk through things in the GoldMine town - porch beams and posts, water troughs, hitching rails, tables, chairs, counters, stoves, wagons, ore piles. How the solid shapes are generated from the drawn meshes, how to rebuild them and how to prove nothing is open and no floor is shut off. TRIGGER on "walk through", "walks into the trough / beam / table / wall", "no collision", or whenever a fixed prop, porch, room piece or building in the town is added or moved.
---

# Town solids

- **What stops him:** `GoldTownChamber._collide` = `collide_walker` (walls, prop circles, people) + `Ep2TownSolids.push` (boxes from the drawn meshes).
  Walkers use `collide_walker` only: the crowd and the Stockpile's men have their own paths and work AT these things.
- **The boxes are generated.** `src/episode2/chamber/ep2_town_solids_data.gd` comes from `bash tools/ep2_shots/build_town_solids.sh` (about a minute). Run it after
  moving or adding anything fixed. Never add a circle by hand for a new prop: circles were why the ends of troughs and all the room furniture were open.
- **Measured:** mesh surface 0.35-1.05 m above the floor where his middle could stand and walk away. Lower is a step, higher is over his head.

## Traps
- Stairs: a tread is higher than a step from the floor beside it. `_floor` in `walk_through_audit.gd` asks the Armory and the Grand Hotel for the climb.
  Without it the Armory's staircase becomes a wall.
- Anything that moves or opens (doors, workers, miners, the Sharps case, the farmer's cart) goes in `NOT_FIXED`; its own code answers for it.
- Two boxes can wedge him: `_collide` then leaves him where he was, unless he is already inside something.
- Headless runs have no instance transforms, so porch posts (one MultiMesh) are missing from a headless audit. Generate under xvfb; the gate reads the posts from
  `Ep2GoldTown.trim_placed`.

## Prove it
`tests/ep2_town_solids_test.tscn`: audit of the whole town = 0 things, every post, the trough from four sides, every counter still reachable, no floor cut off.
"Shut off" once found the Armory stair: read where the lost piece is before allowing it.
