# C3: walk all the way round the Reserve

**Cause.** `gold_town.gd` `_collide()` clamped the player to x <= 40, the room's flat east edge (unchanged since the first town,
5d327545). The Reserve (2026-11-21, turned to face the church 2026-11-22) stands at x 34.1..41.9, so its whole back and the east
ends of both sides lay outside the walkable room. The stockpile test only ever walked to the door, so nothing caught it.

**Fix.** The east edge steps out to x 44.5 between z 1477 and 1494, round the Reserve's lot (`EAST_EDGE`, `RESERVE_LOT_EAST`,
`RESERVE_LOT_Z`). That is open desert, already kept clear of scrub by `STOCKPILE_CLEAR`. The Reserve still faces the church (P1-8).

**Gate.** `tests/ep2_stockpile_test.gd` `_test_walk_round` walks a closed loop 1 m off the plinth through the town's own collision.

| | worst corner miss | stuck frames | furthest east |
|---|---|---|---|
| before (master 807ea2ea) | 10.51 m | 2233 | x 40.0 (back wall x 41.9) |
| after | 0.05 m | 0 | x 42.9 |

Board `c3_reserve_walkround_after.jpg`: the top-down shows the walk-round loop (green) and the old edge (red, through the plinth),
two eye-level frames from behind the Reserve, and the front. Rendered with `reserve_shot.tscn -- c3=1` (gl_compatibility).
