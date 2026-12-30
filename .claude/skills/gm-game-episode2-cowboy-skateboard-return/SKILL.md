---
name: gm-game-episode2-cowboy-skateboard-return
description: Rich's cowboy trail board on the day-88 dock - the ramp down from the ridge, the 2 BTC sale, mounting it with E and the fast ride back to Logan's Lake. Use when changing the board, the dock after the handoff, the way back to the lake, or when the founder says "skateboard", "ride back", "dock ramp".
---

# The trail board

1. The Shipment is in (`Beat.DONE`): the bar on the ramp at the ridge's end lifts and Rich walks out to the board.
2. Within 7 m Rich makes his offer. E buys it for exactly **2 BTC** (`Ep2ArmoryState.purchase_trail_board`); short of that nothing is taken.
3. E mounts it, E again hops off. 10.5 m/s, sprint 15 m/s; it slows to a walk by the lake and stands there after the hand-over.

| What | Code |
|---|---|
| The board's shape: walnut, leather, brass tacks, horseshoe, 4x4 tyres | `src/episode2/actors/ep2_trail_board.gd` |
| Ramp, sale, ride, Rich's lines | `src/episode2/chamber/ep2_dock_ride.gd` |
| Where he may walk beyond the ridge | `Ep2DockRide.stand`, `RiverCoverChamber.floor_at` |
| Saved | the armory snapshot, `trail_board` |

- Rich and Utah stay at the dock, Logan stays at the lake. Walking back still works without the board.
- Rich's three lines (`Ep2DockRide.LINES`) are recorded in his own voice (`assets/town-audio.json`, takes in `extras/audio/town`). The price
  also stands as the objective (`OFFER`). To change his words: edit both files, record, then run `tools/ep2_lips/tracks.py`.
- Gate: `tests/ep2_trail_board_test.tscn`. Pictures: `tools/ep2_shots/day88_fight_and_board_shot.tscn`.
