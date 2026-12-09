---
name: ep2-hammer-pursuit
description: Jack Hammer's men fight like men who want the Shipment (founder 2026-12-09, FIX THE SHIT 2 G10) - they use cover that actually covers, more of them come on horses, the ridge mixes Winchesters with Sharps, each gunfight starts when Lil Blunt reaches its checkpoint, and the Day-88 pursuit is rigorous. Use for the lake-trail ambushes and rider, the Day-88 ridge watchers and rafts, and any Hammer's-men AI or loadout change.
argument-hint: "audit | cover | riders | ridge | checkpoints | gate"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Hammer's men: the pursuit

His words: "Hammer's men are also too stupid. You shouldnt be able to shoot them through the rock. What would be the
point of hiding there. We need more men appearing on horses. Why would there only be one. Some of hammer's men on the
top of the ridge should have winchesters in conjunction with those who have Sharps. Its currently too easy and the
gun fight must be conditional on Lil Blunt arriving at the check points. The pursuit for the day 88 shipment must occur
rigorously"

## Where they are (master d40a60b)

- **Loadout table:** `src/episode2/actors/ep2_hammer_loadout.gd`. `LAKE_TRAIL` (18 men, BORCH/WIN), `RIDGE` = **three
  Winchesters, no Sharps** (the founder wants both), `ROUNDS`.
- **Lake trail** (`src/episode2/chamber/lake_trail.gd`): `BANDIT_SPECS` (63+), holdouts vs rushers (76-85),
  `AMBUSH_AHEAD` 48 / `AMBUSH_BEHIND` 14 (46-47, the trigger window by route s), cover `_build_ambush_cover` (467),
  **one** chasing rider `_spawn_rider` (587-611, `_make_rider` 614), tick 700-716. The stampede sits between the first
  ambush and the rider (139).
- **Day-88 river** (`src/episode2/chamber/river_cover.gd`): gates `GATE_NAMES` (35), `WAVES`, `ARCHERS`, `RAFT_CREWS`
  (58-64), `HAMMER_LOOKS` (72), `MAN_*` tuning (88-93, `SHOOTERS_AT_ONCE := 1`), `WATCH_POSTS` (1790, three),
  `_spawn_watchers` (1810), `_step_watchers` (1855), `_begin_gate` (1620), `_retry_gate` (2819), raiders
  `_step_raider` (2329). Founder history: `docs/founder-feedback/2026-11-04_day88_river_cover.md`,
  `2026-11-06_day88_shipment_rewind_reload.md`; F10 in `ep2-fix-the-shit-1206`.

Which "check points" he means: the river's three gates (and the overlooks that cover them) are the Day-88
checkpoints; the trail's ambushes are keyed by route s. Make both conditional on him **arriving** (in place, in view),
not on time or on s alone. If the session finds he meant something else, write it in `findings/founder_questions.md`.

## The bars (be-delusional)

- **Cover is cover.** Through `ep2-shot-truth`: **0 rounds through rock**, his and theirs. Then the men use it: a
  holdout under fire stays down and moves to the next cover; a rusher runs cover to cover, never through the open in a
  line. Target: in a seeded 60 s fight, **0 seconds of a man standing in the open with a covered spot within 6 m**.
- **Riders.** Target: **every ambush has mounted men** (at least two riders per fight, more on the Day-88 approach);
  they ride, flank and fire from the saddle (the seated rider rig `_make_rider`, never standing on the horse). Shot
  horses and dismounted riders follow the existing wildlife and corpse rules.
- **Ridge loadout.** Target: **the ridge mixes Sharps and Winchesters** (at least one of each per post group): Sharps at
  long range with the F10 tell (glint, crack, smoke), Winchesters closer and faster. Change `RIDGE` and add posts;
  every gun a dead man drops is the gun he carried.
- **Checkpoints.** Target: **no shot is fired at him before he reaches the checkpoint the fight belongs to**, and every
  checkpoint fight starts within 1 s of his arrival. The run cannot be "won" by skipping a checkpoint: the Shipment
  waits or the fight follows him.
- **Rigorous pursuit.** Target: **Hammer's men press the Shipment at every gate**: raiders, riders on the banks, ridge
  rifles, with the pressure up from gate 1 to 3; `SHOOTERS_AT_ONCE` rises with the gate. Measure "too easy": damage
  taken and time-to-clear per gate on a scripted run, before and after; the after must be clearly harder and still
  clearable (retry rule `_retry_gate` intact).
- Invariant: F10 (`ep2_day88_range_test`, `ep2_day88_dock_test`), F14 kill lines, the river cover test
  (`ep2_river_cover_test`), the lake trail test (`ep2_lake_trail_test`), the 190 MiB pack, web frame time.

## Gate

`tests/ep2_hammer_pursuit_test.gd` + `.tscn`: ridge loadout has both guns; rider count per ambush; no shot before the
checkpoint; occluded men survive a round into their rock; per-gate pressure numbers above the old ones. Pin it;
mutation-check it.
