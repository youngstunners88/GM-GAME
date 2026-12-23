---
name: train-playtest
description: After a merge train is live on itch, play the shipped build once, check every goal the train carried against pictures and numbers, and record pass, fail or unclear for each. Use when a train has landed, or when the founder asks "is it really live", "did you play it", "were the goals met". One pass per train, never per branch.
---
# Train playtest

One pass per live train. Each train contains all earlier ones, so skipping a train and playing the next loses nothing.

0. **Fresh session only.** If this session has already played a pass, or has built or fixed anything, do not play here. Run step 1; if a pass is
   due, open one new session (repository attached) with the prompt in `ops/playtest/ROUTINE.md`, say so in one line, and stop.
1. `python3 scripts/live-playtest.py pending`. NOTHING TO PLAY or WAIT: stop, unless the founder asked for a pass.
2. List the goals. Read the commits and the new STATUS.md lines it prints, and the founder's words in the brief they point to. A goal is what
   the player sees or can do, not "the test passes".
3. Each goal needs a plan in `tools/live_playtest/plans/`. Reuse one, or write one with `quality-goals`.
4. `fetch`, then `play` (`--dir` picks the folder; run it in the background).
   `pending` also lists each FIXED LOOK this train could have changed. Its plan must be played, whether or not a goal mentions it.
5. **Look at the pictures.** A passed check says a number changed. Only the picture shows whether it looks right.
   A plan with a `standard` is judged with `founder-eye`: board beside his picture, one question at a time.
6. Give each goal a verdict:
   - `pass`: seen in the pictures, and its checks passed.
   - `fail`: the game did the wrong thing. Play it a second time, and rule out the plan (wrong spot, wrong moment, wrong camera) first.
   - `unclear`: this playtest cannot tell. Say what would. Never report it as a pass or a fail.
7. Hand each `fail` to `quality-dispatch`. Do not fix it here, and do not reword a goal to fit what was built.
8. Verdicts: `{"plan": ["pass", "note", {"question": ["yes", "which picture, what is in it"]}]}`; the third part only for a fixed look.
   If the founder disagrees with a verdict, now or later: `founder_eye.py said` (skill `founder-eye`). Never argue that it passed.
9. `record verdicts.json`, `python3 scripts/quality-lane.py check playtest`, commit, `python3 scripts/ship.py ready`, and tell the founder in a few lines: met, not met, could not tell.

## Limits to say out loud
- The files played are the ones CI uploaded to itch. The itch page itself, the access code and the browser are not covered.
- Rendering is in software, so frame rate says nothing about a phone. Sound is off.
- `place`, `beat` and `preset` skip ahead. Say so; do not call it a play-through.
