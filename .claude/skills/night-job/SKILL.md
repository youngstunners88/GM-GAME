---
name: night-job
description: Use when the person wants Claude Code to work for a long time or overnight and needs a finished /goal text to paste.
---

# Night Job

You write the /goal text. The person pastes it. You can't run /goal yourself, so don't start the job here.

Details from the person: $ARGUMENTS

You need:

- what must be true in the morning
- what must stay the same
- the proof to print after each turn: a test, a table or a number
- how many turns at most (use 20 if the person doesn't say)

If some are missing, ask for all of them in one message, then wait. The first line must be something the proof can show. If it is vague, make it exact and tell the person what you changed.

Then give the finished text in one code block, with nothing left in brackets:

```
/goal [what must be true in the morning].
Don't change [what must stay the same].
After each turn, print the proof in this chat: [test, table, number].
If you need a decision, take the safest option you can undo, write it down
and keep going. Stop when it passes, or after [20] turns.
When you stop, report: what changed, what you decided for me, what is left.
```

Under the block, tell the person: turn auto mode on, paste this into Claude Code and keep the computer awake.
