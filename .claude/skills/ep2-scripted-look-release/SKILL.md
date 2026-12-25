---
name: ep2-scripted-look-release
description: A scripted glance in Episode 2 must never hold the player's view - look_toward turns his eye once, then the mouse or finger owns it, even while someone is speaking. Use when "the player is unable to look around", "the camera is stuck / pulls back to Rich", the view fights the mouse during dialogue, or before adding any look_toward call.
---

# Scripted look, then let go

`Ep2Interlude.look_toward(p, rate)` sets `_look_goal_on`; `_apply_look_goal` then eases yaw and pitch to `p` EVERY frame until `release_look()`.
That is right only while the show blocks control. With `_start_show(..., false)` the player still has his mouse, and the goal drags the
view back at `rate` per second: turning at w rad/s he only ever gets about `w / rate` rad away from the speaker.

## Rule
| Show | Look |
|---|---|
| `blocks_control = true` (a real cutscene) | `look_toward` ... `release_look` as the last step |
| `blocks_control = false` (anyone speaking in play) | a glance: turn once, let go on arrival or on the first look input, whichever is first |

## Fix at the root (one place, every caller)
Put the let-go in `interlude_base.gd`, not in each caller:
1. In `look()`: when the player has control and a goal is on, a real look input calls `release_look()`. Ignore sub-pixel noise.
2. In `_apply_look_goal()`: when the player has control, release once the view is within about 3 degrees, or after `GLANCE_S`.
3. Leave the blocked case as it is.
Then `_glance()` in `gold_town.gd` (it only lets go during `Beat.OFFICE`) is redundant: replace its calls with `look_toward` and delete it, after
checking `tests/ep2_sheriff_greet_test.gd`, which reads `look_goal_on()`.

List every caller first and check each one is still right: `grep -rn "look_toward(" src/episode2/chamber`. Rooms that override `look()` (the mounted
Gatling in `gold_town.gd`, the lake trail, the auction road, the woods quad) must reach the same let-go. The smelting facility has its own base: check it too.

## Also locks the view (rule these out)
`has_player_control()` false (`_show_blocks_control`, `armory_open()`, the law's `blocks_control()`); the shop open (mouse visible on purpose);
the mounted Gatling's arc.

## Prove it
- Test, in the real chamber with real steps: reach `Beat.ARMORY`, wait for Rich's first line, feed `look(Vector2(400, 0))` over 0.5 s, then nothing for 1 s.
  Yaw must have moved by the full input and must not drift back. Repeat for every speaking beat that calls `look_toward`. It must fail on the old code.
- With no input the view still turns to the speaker once.
- The same through touch look (`ep2-mobile-touch`).
