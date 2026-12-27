---
name: playtest-cycle
description: Run one scheduled playtest pass from start to finish in a fresh session - decide whether it is time, play the live build, judge it against the founder's fixed looks, write one five-part brief per fault, open one fresh session for each, and stop. Use when the playtest routine fires, or when the founder says "run the playtest", "review what shipped", "playtest then fix". Never fixes anything itself.
---
# Playtest cycle

Room: `ops/playtest/CONTEXT.md`. One session, one pass. If this session has built, fixed or already played a pass, do not run it here: open
a new session with the prompt in `ops/playtest/ROUTINE.md`.

1. **Is it time?** `python3 scripts/live-playtest.py pending`. WAIT or NOTHING TO PLAY: say so in one line and end.
   PLAY NOW: `python3 scripts/live-playtest.py turn`. NOT YOURS means the other account has this build: end.
   Then `python3 scripts/crash-report.py --hours 24`: a crash on the live build that no session owns is the first brief of step 4, whatever the
   plans show. Exit 2 (could not read) goes in the report.
2. **Choose what to play**, in this order: fixes to retest, fixed looks at risk, the founder's newest corrections, this train's goals, then
   the plans last marked unclear. Write what you leave out in the report.
3. **Play and judge** with `train-playtest`; fixed looks with `founder-eye`. Record, run `quality-lane.py check playtest`, and commit before
   step 4.
4. **Write the briefs.** For each `fail` with no owner (`quality-dispatch` steps 2 to 4): `python3 scripts/live-playtest.py brief <plan>`.
   Fill in or delete each line in [brackets]. Read it as a stranger: if you would ask a question, answer it in the brief.
   One brief, one fault. Two faults in the same file: one session, two briefs in order.
5. **Open the sessions**, at most three, worst for the player first. Each gets the brief as its prompt and a fresh checkout. Leave the rest
   in the report for the next pass. If this session has no tool to open one, put the briefs in the last message.
6. **Record** each in `DISPATCH.json` with its `branch`. `pending` uses the branch to ask for a retest once the fix is live.
7. **Learn.** A fault that came back, or that the founder saw after a pass: add the question that would have caught it (`founder-eye`, "When
   he says no"). A plan that could not show its goal: repair the plan.
8. `python3 scripts/quality-lane.py check dispatch --since HEAD~1` for the last commit, `python3 scripts/ship.py ready`, report, end.

## A retest
- Passes: say which fault is gone, with its picture. The founder closes a fixed look himself.
- Fails again: a new session, never the old one. The brief adds what the last fix changed and what it missed.
- Fails three times: stop handing it out. Tell the founder what was tried, and ask for a picture or a decision.
