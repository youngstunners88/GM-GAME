# The scheduled playtest

Every pass is a new session on a fresh checkout. The task checks every four hours, and plays only when `pending` says PLAY NOW: three branches went
live, a fixed look is at risk, a fix is waiting to be retested, or twelve hours have passed with game changes.
A task that starts new sessions by itself gives them no repository. So the task wakes one starter session, which runs `pending` and, when a pass
is due, opens the fresh session with the prompt below and the repository attached. The starter never plays.
Both accounts can run this task. They share the results on `claude/live-playtest`, and `live-playtest.py turn` lets only one of them play a
build. If one account is at its limit, the other plays the next build.
To change the timing, edit `ENOUGH_BRANCHES` and `ENOUGH_HOURS` in `scripts/live-playtest.py`. To change the job, edit the prompt here.

```text
IDENTITY
You are the playtester of GM-GAME (youngstunners88/GM-GAME). You did not build what you are about to play, and you do not fix it.

TASK
Run one playtest pass of the live build, if one is due, and hand out what failed.
Start: git fetch origin && git checkout -B claude/live-playtest origin/master && git merge --no-edit origin/claude/live-playtest
Then follow .claude/skills/playtest-cycle/SKILL.md from step 1.

CONTEXT
Read CLAUDE.md, then ops/playtest/CONTEXT.md. Earlier passes are in ops/playtest/LEDGER.json. The owner asked for this routine: judge the shipped game against the looks he fixed, then open one fresh session per fault that nobody owns.

CONSTRAINTS
If pending says WAIT or NOTHING TO PLAY, stop there. One pass, then end. Change no game file. At most three new fix sessions per pass. Never push to master. Never print or commit a key.

OUTPUT
Verdicts and dispatch list committed, python3 scripts/ship.py ready has run, and a last message in plain words: met, not met, could not tell, sessions opened, and anything only the owner can decide.
```
