# logan-rowing / 04-playtest

Status: measured in the engine at 60 steps a second; not played by hand in a browser

## Build and commands

`godot --headless --path . res://tools/ep2_lake/rowing_probe.tscn`; film: `tools/ep2_shots/logan_routine_shot.tscn -- mode=row`.

## Before vs after with units

| Rowing out and settling | Before | After | Target |
|---|---|---|---|
| Biggest change of speed | 22 m/s2 (full speed in one frame) | 0.46 m/s2 | < 1.5 |
| Fastest turning | 1.03 rad/s, at once | 0.35 rad/s, built up over strokes | no jump |
| Sideways slide, worst | 53 degrees | 6 degrees | < 15 |
| Hull trim | none | up to 1.3 degrees | visible, small |
| Mean speed, settle included | 0.36 m/s | 0.33 m/s | near the old |
| Blades through the water in the drive | 0.37 m/s | 0.31 m/s | lower |
| Palms off the grips | 0.000 m | 0.000 m | < 0.04 |

| Rowing home | Before | After |
|---|---|---|
| Biggest change of turning speed | 54 rad/s2 | 2.9 rad/s2 |
| Biggest change of speed | 82 m/s2 | 9.6 m/s2 (0.16 m/s, as he starts to spin her round) |
| Time from being called at 27 s | 15.5 s | 17.7 s |

Seven minutes of rowing and fishing by turns: steers for all four corners, never more than 1.03 m off the line between them.

## Evidence and verdict

Better by the numbers and in the films. Untested: a browser, a phone, the founder's eye. Left alone: she still drifts slightly sideways while he spins her round at the dock.
