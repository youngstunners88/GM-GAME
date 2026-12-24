---
name: account-shift
description: Prepare a planned change of shift between the two Claude accounts before one reaches its usage limit - record the usage, see which builds are unsafe, let nearly finished work finish, brief or hand over the rest, and say what waits. Use when the founder says "we are at 90%", "prepare the other account", "hand over before the limit", "shift change". For a limit already hit, the relay acts by itself; for the shipping job, use ship-handover.
---
# Account shift

The relay saves work after a limit hits. This gets it ready before, while there is still usage to write a good brief. Start at 85 percent. The founder's number is the usage; a cloud session cannot read it.

1. **Look.** `python3 scripts/ship.py shift <percent> --resets <time, if known>`. From 85 percent this account is offered no new builds.
   If the other account has no room or cannot be woken, say so at once: builds would wait for the reset.
2. **Sort** each OPEN and NO BRIEF branch. Check which session owns it (every page of the session list) before touching it.

| The build is | Do |
|---|---|
| finished and tested | its session runs `ship.py ready`; nothing to hand over |
| one test or one push from done | let its session finish, with a brief stored first |
| in the middle | its session hands it over now |
| not started | do not start it; hand over the brief |
| abandoned, or a copy of landed work | leave it, tell the founder |

3. **Hand over** in the session that owns the branch, because only it knows what is left and holds the unpushed edits:
   `python3 scripts/ship.py handover "Task... Context... Constraints... Done..."` (`ops/shipping/BRIEF.md`). It saves the edits, stores the
   brief and wakes the other account. Then that session stops editing the branch.
   From another session, send it one message with that command. Never pause, brief from guesswork, or edit someone else's branch.
4. **A brief for a shift also says:** what is finished, what was tried and failed, which test or picture is still missing, and the next command.
5. **Save this account's usage.** Open no new session, playtest or long test run before the reset. Scheduled tasks keep firing: name the ones
   that will use up the rest, and let the founder decide whether to pause them.
6. **Check.** `python3 scripts/ship.py jobs`: each handed-over build is PAUSED or already held by the other account. "Working" under this
   account means it is not handed over.
7. **Report** in a few lines: handed over, finishing here, waiting, and what only the founder can do.

After the reset: `python3 scripts/ship.py jobs` before editing anything. A build the other account holds is theirs until it is ready.
Messages in the baton are public: no chat text, names or keys.
