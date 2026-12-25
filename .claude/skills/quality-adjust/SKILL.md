---
name: quality-adjust
description: Fix or tune one thing in GM-GAME that fell short - a goal that failed the playtest, or a founder note that something looks or feels wrong - with one change at a time and a before and after of the same moment. Use for "adjust", "tune", "polish", "not good enough", "that goal failed". Never judges its own work as passed.
---
# Quality adjust

One goal, one new session, one new branch from `origin/master`. If this session planned, built, reviewed or playtested the work, it does not
fix it: hand the correction to `quality-dispatch`, however small. Already in a session opened for this correction? Carry on.

1. **Before.** Show the fault yourself first: play its plan, or capture the same place and moment. If you cannot make it happen, stop and
   say so. Do not guess a fix.
2. **Cause.** Find the line, value or asset responsible, and prove it by changing only that. Load one specialist from `quality-router`.
3. **Change one thing.** Then capture the same moment again and compare. Keep it only if it is better; otherwise undo it before the next try.
4. **Everywhere.** Look for the same fault in other places and fix those too (`one-mistake`).
5. **Neighbours.** Check what shares the value: other rooms, other characters, the phone layout. Run their tests.
6. **Three tries.** If three different fixes have not worked, the cause is wrong. Go back to step 2 with what the tries showed.
7. A look he has fixed: `python3 scripts/founder_eye.py touched`, then `founder-eye`. Every question is yes on your own board first.
8. `python3 scripts/quality-lane.py check adjust --since origin/master`, commit, `python3 scripts/ship.py ready`.

Report "changed, waiting for the playtest" with the before and after. The next train's playtest decides whether the goal is met. A wrong goal
or plan goes back to `quality-goals`; do not edit it here.
