---
name: ep2-stockpile-never-frozen
description: The Stockpile's men (and any working crew) never stand like statues - not after a shot, not seen from far off or through the telescope, not when two of them block each other. TRIGGER on "why are the stockpile people frozen", "the workers stand still", men stuck nose to nose, a crew that stops for good when Lil Blunt shoots, or edits to yard_shots.gd, stockpile_workers.gd, stockpile_hands.gd, crew_man.gd.
---

# A working yard is never frozen

Find WHICH freeze it is before changing anything. Four look the same on a screenshot:

| Freeze | Cause | Where |
|---|---|---|
| All stop, again and again, while he practises shooting nearby | Every shot restarted a long "danger" hold | `yard_shots.gd`: a shot that is not into the yard gets a glance (`glance_at`); a shot into it stops them for `ALARM` s, then they are wary and work on |
| Seen from the hill or through the Sharps' telescope they are statues | The crew slept past a short distance | `stockpile_workers.gd`: `ASLEEP_AT`, `FAR_AT` / `FAR_STEP`; full speed while the telescope is up |
| A man who has stopped does not even breathe | His standing pose was a still picture | `crew_man.gd`: breathing, `start`, `_step_nerves` |
| Two men wait for each other for ever | The barrow's ring already overlapped the other man, so every way out counted as blocked | `stockpile_hands.gd` `_open_way`: from inside a ring he may walk out, never deeper in |

## Rules
1. **No stop without an end.** Every hold has a time after which work goes on, however often its cause repeats.
2. **Measure the drawn bones**, not the state name: a man "working" with still hands is frozen.
3. **A yard test that fails with one man at the same place for minutes is a deadlock.** Print his place, his path, the bodies within 2 m and
   what blocks the OTHER man; then put both men there in the gate, so it takes seconds to repeat.
4. Shots that hit or barely miss a man still stop him: calm is not deaf.

## Prove it
`tests/ep2_stockpile_alive_test.tscn` (practice shots, shots into the yard, 100 / 150 / 200 m, nose to nose by the gate), then every
`tests/ep2_stockpile_*` and `ep2_back_lot_miners_test`. `ep2_stockpile_life_test` is the long one: it finds the deadlocks.
