# Playtest workspace

Here the live game is played, judged, and its faults handed out. Nothing in the game is built or fixed here.
`CLAUDE.md` says who you are. This page says how this room works. The prompt says what to do today.

## The process
| Step | Session | Skill | Leaves behind |
|---|---|---|---|
| 1. Is it time? | a fresh one, every pass | `playtest-cycle` | PLAY NOW, WAIT or NOTHING TO PLAY |
| 2. Play and judge | the same one | `train-playtest`, `founder-eye` | a verdict per goal in `LEDGER.json` |
| 3. Hand out | the same one, then it ends | `quality-dispatch` | one brief and one new session per fault, in `DISPATCH.json` |
| 4. Fix | a fresh one per fault | `quality-adjust` | a branch marked ready |
| 5. Play the fix | the next fresh pass | `playtest-cycle` | pass, or a new brief that says what the fix missed |

A session does steps 1 to 3, or step 4. Never both, and never two passes. The files carry the memory from one session to the next.

## Files
| File | Holds |
|---|---|
| `ROUTINE.md` | the prompt of the scheduled playtest |
| `FIX.md` | the page a fix session reads |
| `STANDARDS.json` | each look the founder fixed: his picture, the files that can break it, the questions |
| `FOUNDER.json` | his corrections in his words, each asked again in every later pass |
| `LEDGER.json` | every pass: build, verdicts, what the pictures showed |
| `DISPATCH.json` | who fixes what, on which branch |
| `tools/live_playtest/plans/` | how each goal is reached and photographed |

New machine: run `bash scripts/bootstrap-godot.sh` before `play`. Without Godot every plan ends after 0 s with DID NOT FINISH.

## Good work here
- The picture was opened, and the note says what is in it.
- A fault found by the founder after a pass becomes a question, so it cannot pass again.
- A stranger could start on each brief without asking a question.
- "Could not tell" is said as often as it is true.

Keep this page under a page. When a pass goes wrong because a file here misled it, correct the file in the same pass.
