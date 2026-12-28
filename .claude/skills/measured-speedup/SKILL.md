---
name: measured-speedup
description: Make something in this repo faster and prove it - profile, rank, change one thing, benchmark before and after, log only proven wins. The founder's micro-optimisation method. TRIGGER on "make it faster", "optimise", "performance", "speed up", "slow script / check / build / room", "flame graph", "bottleneck", "10x", "Improve Credit Burn", or before claiming that any change made something faster or smaller.
---

# Measured speedup

A gain is a number from the same command, before and after, with the same result. Everything else is a guess.

## Start
1. Read `docs/performance/OPTIMIZATION.md` (the loop, what to measure with, traps) and `docs/performance/ranked-bottlenecks.md`.
2. No target given: take the top open row; what the player feels comes before the checks. Write your branch in its State.
3. Founder says something in the game is slow: that is the target, and its skill in the "What to measure with" table leads.

## Loop
```bash
python3 scripts/perf.py profile my-check -- python3 scripts/my-check.py
```
```bash
python3 scripts/perf.py before my-check -n 5 -- python3 scripts/my-check.py
```
Change one thing, then:
```bash
python3 scripts/perf.py after my-check
```
- `WIN`: run the tests of what you changed, commit the change with its benchmark, update the row, go to the next row or stop.
- `NO GAIN`: take the change out. The profile named another line, or the cost is outside the code.
- `REJECTED`: the result changed. It is a bug now, not an optimisation.
- A slow command: `-n 3`, and in the background if it passes a minute.

## Before you change a gate or a check
Plant the fault it must catch and see it caught by the old and the new version (example: `tests/security_sentinel_test.sh`).
A faster check that catches less is a broken check. Skill: `check-that-bites`.

## Do not
- Claim from reading code. `perf-profile` only estimates: it finds candidates, it proves nothing.
- Lower quality, drop a check, cut a feature or change what the player sees.
- Say the game got faster because a script did.
- Start a crowd of agents unasked.

## Report
One line per change: what, before, after, on which machine, what was not measured (browser, phone).
