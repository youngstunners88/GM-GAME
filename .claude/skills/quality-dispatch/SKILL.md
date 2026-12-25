---
name: quality-dispatch
description: Turn the failed goals of a train playtest into work - find who already owns each one, and open one new session, with a fresh workspace, for each correction nobody owns. Use when the founder asks for a correction, after train-playtest records a fail, or for "open sessions for what is missing", "who owns this". Hands out work only; does not fix or judge.
---
# Quality dispatch

1. Take the `fail` verdicts from the last entry of `ops/playtest/LEDGER.json`, and any correction the founder asks for. `unclear` needs a better plan, not a session.
2. Skip a goal that already has an owner. Look in `ops/playtest/DISPATCH.json`, in `python3 scripts/ship.py list`, and in the session list
   (every page). `live-playtest.py brief` refuses when an open branch already has this goal; do not use `--anyway` unless that branch is abandoned.
3. Skip what the founder has put on hold, and what only the founder can supply (a key, a story decision). List those for the founder.
4. Goals with the same cause or the same file go in one session, so two sessions do not collide.
5. Open a new session with a fresh checkout of `master`; do not send the correction to an old session or fix it here. `python3
   scripts/live-playtest.py brief <plan>` writes the five parts (identity, task, context, constraints, output). Check that it says:
   - the goal, in the founder's words
   - what the playtest saw, on which build, and the command that shows it: `python3 scripts/live-playtest.py play <plan>`
   - for a fixed look: its name in `ops/playtest/STANDARDS.json`, the questions answered no, and "Use `founder-eye`"
   - the files to start in, if known, and what must not change
   - "Use `quality-adjust`. Finish with `python3 scripts/ship.py ready`."
6. Add it to `DISPATCH.json`: `{"goal": plan, "build": sha, "session": id, "branch": its branch, "opened": date}`. A goal that fails again after its session
   finished gets a new entry that says what the last fix missed.
7. Tell the founder: opened, already owned, waiting on you.
