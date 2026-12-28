---
name: ep2-props-on-the-floor
description: Every barrel, crate, keg, trough, lamp post and rail in the gold town stands ON the boards or ground under it, never sunk through or hanging. Use when placing, moving or adding any prop, when a floor, porch or boardwalk changes height, or on "barrels through the floor", "sunk", "floating prop", "clipping into the boards". Also when EP2_PROPS_ON_FLOOR fails.
---
# Props stand on the floor

A prop typed in at y = 0 sinks 0.44 m into the boardwalk. So heights are never typed in.

1. **Place by the plan, lift by the code.** Give x and z; pass the point through `Ep2GoldTown.on_floor(at)`. It asks `ground_y` what is under it.
2. **All of it on one floor.** A barrel half over the boardwalk's edge (x = +-6.3) cannot be right at any height: move it whole onto the boards or whole
   onto the street.
3. **Measure the model, not its origin.** Some kit pieces hang above their own origin (the trough's box, `TROUGH_LOW`): give them feet, or lower them.
4. **Leave doors and walking lines free**, and look for a neighbour it would stand inside.
5. **Rebuild what stops him:** `GODOT_BIN=... bash tools/ep2_shots/build_town_solids.sh` (under a minute). Without it he walks through the prop's new place
   and is stopped by its old one.
6. **Add it with readable names:** `add_child(n, true)`. Renamed copies (`@Node3D@41`) slip past a check that looks for names.

## Prove it
- `tests/ep2_props_on_floor_test.tscn` measures the lowest point of every mesh against the floor under it. A new kind of prop: add its name to the test's list.
- `tests/ep2_town_solids_test.tscn` (nobody walks through it, no door is blocked) and `tests/ep2_town_grounding_test.tscn` (people).
- One picture from his eye: `tools/ep2_shots/street_stand_shot.tscn -- <dir> <name>,<x>,<z>,<look x>,<look y>,<look z>`.
