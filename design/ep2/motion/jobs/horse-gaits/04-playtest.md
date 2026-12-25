# horse-gaits / 04-playtest

Status: measured in the engine; not played by hand in a browser

## Build and commands

`godot --headless --path . res://tests/ep2_horse_gait_test.tscn` and `tools/ep2_shots/horse_gait_shot.tscn`.

## Before vs after with units

| Pace | Planted hoof slid, before | after |
|---|---|---|
| 2.2 m/s | 1.4 m/s | 0.00 |
| 7.0 m/s | 4.4 m/s | 0.02 |
| 8.4 m/s (outlaws' old gallop) | 3.1 m/s | 0.02 |

## Evidence and verdict

Strips: `docs/captures/horse-gaits-quad-mount-2026-12-24/`. Untested: blends between gaits by eye, touch controls, a real browser.
