# logan-rowing / 01-reference

Status: baseline measured in the engine (see 04)

## Source and replay

`godot --headless --path . res://tools/ep2_lake/rowing_probe.tscn`: Logan's Lake, first visit, the Shipment staged. Logan walks out, boards, rows
22 s, settles, then is called ashore and rows home. Same input every run. No supplied footage: the targets below are how a loaded rowing boat behaves, not a tracing.

## Timed beats

| Time in the 2.7 s stroke | State | Seat | Body | Oars | What should be seen |
|---|---|---|---|---|---|
| 0.00 | catch | planted | reaches to the stern | blades drop in | she is at her slowest |
| 0.00 - 1.49 | drive | planted | leans back | blades in the water | she gathers speed, bow lifts a little |
| 1.49 - 2.70 | recovery | planted | comes forward | blades clear of the water | she runs on and slows |

## Targets and constraints

- No speed, turn or direction change without a cause: starts from rest, no sideways slide over 15 degrees, turning speed builds up (estimates, not founder numbers).
- Speed stays near the old 0.42 m/s between the turns, so the 22 s row and the fishing chain keep their places.
- Palms stay within 4 cm of the oar grips (existing gate).
- Keep the settle, cast, call-ashore and return-from-the-ridge chains and `State` order.
