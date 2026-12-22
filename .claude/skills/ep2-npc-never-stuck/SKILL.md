---
name: ep2-npc-never-stuck
description: No Episode 2 character may get stuck, walk past the person he is walking to and turn back, or need something killed to free him. Use before adding or changing any NPC walk, companion approach, greeting trigger, waypoint list, or anything solid a character can reach (horse, wagon, crate, post, quad, porch), and whenever the founder says stuck, stupid walking, walked past me, cannot get out, intelligence.
---

# Nobody gets stuck

## Rules for every walk
1. **Route, do not push.** Give a walker `obstacles` (circles) AND `walls` (segments). `Ep2Actor` plans round them
   (`Ep2LocalPath`). A walker with neither walks straight.
2. **Every walk ends.** `Ep2Actor` re-plans after 1.5 s without getting closer and ends the walk after three re-plans.
   Never write a walking state that only leaves on reaching an exact point.
3. **Walking to Lil Blunt, arrived means near him.** Check his live position while walking; stop and speak when close
   with no wall between. Never aim once at where he was and finish the walk regardless.
4. **No hand-laid waypoints past the player.** A fixed lane point that takes him beyond Lil Blunt reads as stupid.
5. **Waiting and stepping round must not loop.** After stepping round someone, give a grace time before stopping again.
6. **Every new solid thing** goes into the room's blockers in the same commit.
7. **The player never has to destroy something to free an NPC.** If that could happen, the walk is wrong.

## Prove it
- `tests/ep2_inferno_never_stuck_test.tscn`: porch corner, horse, boxed-in walk.
- `tests/ep2_fix5_solid_bodies_test.tscn`: nobody walks through anybody.
- For a new room, add its worst pocket (copied positions of the real solids) to the stuck test.
- Then watch the beat on the real renderer with Lil Blunt standing in three places: beside the path, behind the
  walker, and in a doorway.
