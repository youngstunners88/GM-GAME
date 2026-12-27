---
name: blaze-magic-board
description: The magic skateboard in Blaze Rush (Episode 1's secret runner) - one glowing weed-green board per course that waits at the start of its stretch, carries Lil Blunt over the gap and the candles, leans on left / right, pops on a tap and sets him down at the far end. TRIGGER on "what happened to the skateboard", "magic skateboard", "hoverboard", the board missing, a crash while riding, a token he cannot reach on the board, or any edit to board_zone, blaze_board.gd or the obstacles inside a board stretch.
---

# The magic board

| What | Where |
|---|---|
| Look, states (WAITING, RIDDEN, LEAVING), lift, lean, pop | `src/dashmode/blaze_board.gd` (`BlazeBoard`) |
| When he steps on and off | `blaze_rush.gd` `_update_board`, `_physics_process` |
| The stretch per course | `blaze_rush_layouts.gd` `board_zone {start, end, path_height}` |
| The other board (decor in the Smoke Lounge) | `src/level/secret_realm.gd` `_attach_skateboard` |

## The rules
1. **Hands off, he gets through.** With no key pressed the board crosses the gap, clears every candle and collects every token of its stretch.
2. **He sees it before he rides it** (it waits on the floor, bobbing), and it flies off ahead when he is down. It never appears under him.
3. **The stretch starts after a hazard he has cleared and ends with room for the next jump** (over 60 px on the floor before the next one).
   It must hold the whole gap: keep `end` at least 200 px past the gap's far edge, since the last `LANDING_PX` come down to the floor.
4. **One tap path.** A tap pops the board through the same `_jump_buffer`; never read touch here (`gm-game-blaze-rush-mobile`).
   Left / right is an extra for keys and pads; a phone needs only the tap.
5. **A crash puts it back** (`park()` from `_reset_player`). The warning bar skips hazards inside the stretch.
6. **The deck is green, its light is not.** Glow gold, smoke grey: soft green over these skies reads as a smudge (`python3 scripts/check-green-vfx.py`).

## Gate and pictures
`tests/blaze_board_test.tscn` (three courses), `tests/founder_critical_probe_test.tscn`, all `tests/blaze_*`.
`tools/blaze_shots/board_shot.tscn -- out=<dir> level=<1|2|3>` under xvfb: waiting, picked up, over the gap, popped, set down.

## Why it went missing
Its level data and a test were in the game, but the ride was not, and the test only printed a note about that and passed. A check that reports a
missing feature must fail (`check-that-bites`).
