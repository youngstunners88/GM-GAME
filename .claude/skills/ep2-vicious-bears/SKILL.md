---
name: ep2-vicious-bears
description: Bears that hear him in the grass at once, come on hard and move like bears (founder 2026-12-09, FIX THE SHIT 2 G9 - "still too stupid", "not vicious enough", "their movements are trash"). Use for bear hearing, alert thresholds, charge/attack tuning and bear locomotion in the woods, on the trail or at the river. Works under ep2-living-woods (the contract) and ep2-character-performance (motion).
argument-hint: "senses | aggression | motion | gate"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Vicious bears

His words: "the bears are still to stupid. The grass making noise should immediately alert them. They are also still
not vicious enough. Their movements are trash."

Read first: `.claude/skills/ep2-living-woods/SKILL.md`, `design/ep2/LIVING_WOODS_CONTRACT.md`.

## How it is built now (master d40a60b)

- Brain: `src/episode2/actors/ep2_bear_brain.gd` (592 lines). `enum Aware { UNAWARE, SUSPICIOUS, INVESTIGATE, ALERT,
  SEARCH, DEAD }` (18). `hear()` (189-213): any noise inside `radius * _ear()` sets only **SUSPICIOUS** with a react
  delay (`p["react"]`, +1.8 s asleep) and a blurred target. Sight: `LOCK_CONE_DEG` 32, `LOCK_MIN_M` 7,
  `PERIPHERAL_CAP` 0.72 (229-232); smell `SMELL_M` 7 (295).
- The noise: `woods_quad.gd` `_tick_rustle` (2045+) fires only in **ferns** (`fern_at`), only on foot (`_riding` off),
  as `"rustle"` over `RUSTLE_WALK_M`..`RUSTLE_RUN_M`. Grass makes no noise at all. Comment at 269 (founder 2026-11-29).
- Kit and poses: `ep2_bear_kit.gd`, `ep2_bear_arms_down.gd`, `ep2_bear_head_down.gd`; river bears in
  `river_cover.gd` (`SWIM_SPEED`, `BANK_SPEED`, `RIDGE_BEAR_SPEED`, `RIDGE_BEAR_AGGRO` 28).
- Gates now: `tests/ep2_bear_attacks_test`, the living-woods tests.

## The bars (be-delusional)

- **Senses.** Target: **a rustle in grass or fern within earshot puts every bear that hears it into ALERT on that
  frame (0 s react), facing the sound**; asleep, one wake beat at most. Grass has to make the noise first: extend the
  rustle to the grass the player walks in, mounted too (a horse in grass is louder, not silent).
- **Aggression.** Target: **an alert bear closes at full charge and attacks until he is dead or out of reach**, never
  idles, never stops for a "?" once it has heard him. Faster charge, shorter recover between swipes, flank instead of
  a straight line, a second bear joins. Name the numbers before and after (charge m/s, swipe interval, time from alert
  to first swipe).
- **Motion.** Target: **0 sliding or ice-skating frames**: foot speed matches ground speed on every gait, turns are
  pivots with weight, the charge reads as a gallop. Use the `ep2-character-performance` foot-slide probe; record
  before/after.
- Invariant: still survivable (the F14 kill lines, `ep2_bear_attacks_test`, the river's `BOARD_TIME` balance), no
  bear through walls or rocks (`ep2-shot-truth` solids), frame time on the web build.
- Honest floor: if the rig's clips cannot gallop without sliding, prove it with the probe and ask for a clip in
  `findings/founder_questions.md` instead of faking speed.

## Gate

`tests/ep2_vicious_bears_test.gd` + `.tscn`: grass rustle -> ALERT on the same tick; time from alert to first swipe
under the new number; foot-slide under the bar on the charge clip. Pin it; mutation-check it.
