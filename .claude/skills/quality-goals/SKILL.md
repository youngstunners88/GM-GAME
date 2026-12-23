---
name: quality-goals
description: Turn a founder request into goals a player can see and a plan that will show each one, before the work is built. Use at the start of a build, or when shipped work has no plan in tools/live_playtest/plans to test it. Sets the target only; does not build, play or judge.
---
# Quality goals

1. Read the founder's own words. List every separate thing asked for, including the small ones.
2. Write each as one sentence about what the player sees or can do: "He pays and the coin flies to the bar", not "coin tween added".
3. Give each goal a plan in `tools/live_playtest/plans/<place>_<thing>.json`: `goal`, `room`, `preset` and `steps` (step list at the top of
   `tools/live_playtest/player.gd`). End with an `expect` where a number can prove it, and a `shot` or `film` where only eyes can.
   To see a hand, a face or something far off, use `spy` (a free camera that hides his own gun); for a freeze, use `perf` (longest frame).
   Plan expressions have no type constants: write `Vector3(0,1,0)`, not `Vector3.UP`; a wrong camera spot shows as the same view in every shot.
4. Point the camera at the thing. Film movement with frames about half a second apart; a single picture cannot show it.
5. Add what common sense expects around it (`ep2-world-common-sense`) as steps, not as new promises.
6. If a goal cannot be tested this way (sound, phone speed, the itch page), say so to the founder and name what would test it.
7. A look he has fixed (hands, a hold, a character's face): give the plan its `"standard"`, or add the look first (`founder-eye`).
   "No holes" is not a goal for a hand; "he grips it as in the picture" is.
8. `python3 scripts/quality-lane.py check goals`, then commit the plans with the build.

If the founder changes their mind, change the goal here. Nobody rewords a goal because the build missed it.
