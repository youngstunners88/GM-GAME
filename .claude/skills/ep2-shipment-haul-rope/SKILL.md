---
name: ep2-shipment-haul-rope
description: The day-88 Shipment being hauled OFF the river by the bears and Hammer's men, and the rope at every ridge barrack Lil Blunt throws to heave it back, in GM Game Episode 2. TRIGGER on "bears must move it off the river", "rope at each barrack", "rope it back into the water", "the shipment tips", "haul", "heave".
---

# The haul and the rope

## The rule of the fight
The enemy's goal is to get the Shipment off the river. `_crate_board / BOARD_TIME` is how far they have hauled it: 0 is mid-river, 1 is the trees.
`haul_m()` turns it into metres, `crate_ashore()` is past the bank.

| State | What happens |
|---|---|
| Bears or a hooked raft on it | It moves sideways, faster with more hands (capped at `HAUL_CREW`), slower over land |
| Nobody on it, in the water | The current brings it back to mid-river, and it drifts on |
| Nobody on it, on the bank | It stays there. Only the rope brings it back |
| All the way | `_package_lost`: the current gate starts again |

**They always haul to the far bank.** The rope pulls from the ridge, so hauling toward the ridge would make the rope pull it further ashore.

## The rope
`ep2_river_rope.gd` draws the coil, hook and line. The chamber owns the rules in `use_rope()`: E (or the thumb button) throws from inside a barrack within
`ROPE_REACH`, then each press is one heave. The line slows the haul (`ROPE_HOLD`), so he can shoot between heaves. Leaving the barrack drops it.

## Traps
- `cleared` can be true with the crate on the bank. Drift must also check `crate_ashore()`, or it slides along the grass.
- Bears need the ground height for where they are (`_bear_ground`): -0.95 in midstream, 0.25 on the bank.
- A scripted player (`tests/ep2_ridge_bot.gd`) has to use the rope as well, or a run can stall with the crate ashore.
- `_retry_gate` must coil the rope.

## Gate
`tests/ep2_hammer_men_river_test.tscn -- haul`, `ep2_river_cover`, `ep2_ridge_persists`, `ep2_river_run_escort`. Look: `hammer_ridge_river_shot.tscn -- part=haul`.

His hands on the rope, and the gun put away meanwhile: `ep2-rope-hands`.
