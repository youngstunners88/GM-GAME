# logan-rowing / 04-playtest

Status: measured in the engine at 60 steps a second; not played by hand in a browser

## Build and commands

`godot --headless --path . res://tools/ep2_lake/rowing_probe.tscn`; film: `tools/ep2_shots/logan_routine_shot.tscn -- mode=row`.

## Before vs after with units

| Rowing out and settling | Before | After | Target |
|---|---|---|---|
| Biggest change of speed | 22 m/s2 (full speed in one frame) | 0.47 m/s2 | < 1.5 |
| Fastest turning | 1.03 rad/s, at once | 0.41 rad/s, built up over strokes | no jump |
| Sideways slide, worst | 53 degrees | 7 degrees | < 15 |
| Hull trim | none | up to 1.3 degrees | visible, small |
| Mean speed, settle included | 0.36 m/s | 0.26 m/s (he brings her round before he pulls ahead) | near the old: missed |
| Blades through the water in the drive | 0.37 m/s | 0.39 m/s | lower: missed |
| Left oar through the cargo ramp, leaving the dock | 1.3 s | never | never |
| Palms off the grips | 0.000 m | 0.000 m | < 0.04 |

| Rowing home | Before | After |
|---|---|---|
| Biggest change of turning speed | 54 rad/s2 | 2.8 rad/s2 |
| Biggest change of speed | 82 m/s2 | 9.5 m/s2 (0.16 m/s, as he starts to spin her round) |
| Speed on the longest pull | 1.25 m/s | 1.25 m/s |

Seven minutes of rowing and fishing by turns: steers for all four corners, never more than 0.39 m off the line between them.

## Evidence and verdict

Better by the numbers and in the film. Untested: a browser, a phone, the founder's eye. Left alone: coming home, she still drifts slightly sideways while he spins her
round, and the left oar brushes the end of the ramp for about 0.1 s, as before.
