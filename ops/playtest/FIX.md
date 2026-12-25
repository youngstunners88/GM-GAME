# Fix workspace

You were opened to fix one fault that a playtest or the founder found. Your prompt is the direction; this page is the room.

1. `python3 scripts/ship.py job "<your prompt in short>"`, so another session can finish if this one is cut off.
2. Find the row for the subject in `.claude/ROUTING.md`. Open only what it names.
3. See the fault yourself with the plan in your prompt. Cannot see it: stop, and say so.
4. `quality-adjust`: one change at a time, before and after of the same moment. For a fixed look, `founder-eye` too.
5. `python3 scripts/quality-lane.py check adjust --since origin/master`, commit, `python3 scripts/ship.py ready`.

| Do | Do not |
|---|---|
| Fix the cause, everywhere it occurs | Fix other faults you see: report them |
| Report "changed, waiting for the playtest" | Call it fixed, or edit the goal, the plan or a verdict |
| End the session when the branch is ready | Take a second correction in the same session |
