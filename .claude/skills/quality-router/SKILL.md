---
name: quality-router
description: The front door for quality work on GM-GAME. Sends a request to exactly one of five jobs - set goals, review a branch, playtest the live train, adjust one thing, hand out sessions - and says which specialist skill to load inside it. Use for "is it good enough", "check the quality", "review it", "playtest it", "make it better", or when it is unclear which quality, review or playtest skill applies.
---
# Quality router

`python3 scripts/quality-lane.py route <the request>` names the lane. Load that one skill, then at most one specialist from below.

| Lane | Skill | Takes in | Hands on | May change |
|---|---|---|---|---|
| goals | `quality-goals` | the founder's words | plans with a goal | playtest plans |
| review | `quality-review` | a finished branch | findings for its builder | nothing |
| playtest | `train-playtest` | the live train | pass / fail / unclear per goal | how a plan is played, the verdicts |
| dispatch | `quality-dispatch` | the fails | one session per unowned goal | the dispatch list |
| adjust | `quality-adjust` | one unmet goal | a branch marked ready | the game |

The whole pass, on a schedule: `playtest-cycle` (playtest, then dispatch, in one fresh session).
The loop: goals -> build -> review -> train (`ship-lanes`) -> playtest -> dispatch -> adjust -> review again.

## Keeping the jobs apart
- One lane at a time. Finish and commit before changing lane.
- A correction always runs in its own new session with a fresh checkout (founder rule), never in the one that found the fault.
- Whoever changes the game never writes its verdict and never rewords its goal. Whoever judges never fixes.
- `python3 scripts/quality-lane.py check <lane> --since <ref>` fails on files outside the lane. Run it before the commit. If it fails, the
  work belongs to another lane: hand it over. Do not widen the lane to get past it.
- `ship.py`, the gates, the front-page lock and the security sentinel are not quality lanes. They keep their own skills.

## Specialists (one, by what is wrong)
| Subject | Skill |
|---|---|
| Lil Blunt's hands and grips, or any look the founder fixed | `founder-eye` |
| Looks different from the founder's picture | `ep2-reference-match-loop` |
| Need to see one thing from every side | `see-it-yourself` |
| Movement, a hold, a hand-over, a film | `game-film-proof` |
| A person's or animal's body motion | `ep2-character-motion-qa` |
| Behaves against common sense | `ep2-world-common-sense` |
| Smudges, blotches | `blotch-forensics` |
| Weapon feel | `ep2-gunplay-feel` |
| Combat difficulty, prices | `balance-check` |
| Slow, stutters | `ep2-prebuild-frame-budget` |
| Pack size, compression, cleanup | `ship-visual-proof` |
| Code structure | `code-review` |
| Secrets, wallets, file access | `game-security-sentinel` |
| Repeat until it is right | `ep2-gauntlet-loop` |

Anything else: search `.claude/ROUTING.md`.
