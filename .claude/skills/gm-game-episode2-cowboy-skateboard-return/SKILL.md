---
name: gm-game-episode2-cowboy-skateboard-return
description: Rich's cowboy trail board on the day-88 dock - the steps up to the ridge, the 2 BTC sale, the rope haul, the kicking ride and the fast way back to Logan's Lake. Use when changing the board, the dock after the handoff, the way back to the lake, or when the founder says "skateboard", "ride back", "dock steps", "board sound".
---

# The trail board

1. The Shipment is in (`Beat.DONE`): the bar at the head of the steps lifts and Rich walks out to the board.
2. Within 7 m Rich makes his offer. E buys it for exactly **2 BTC** (`Ep2ArmoryState.purchase_trail_board`); short of that nothing is taken.
3. Lil Blunt thanks him. Rich heaves it up to the ridge on a rope (`HAUL_S`), hand over hand. Lil Blunt climbs the timber steps.
4. E mounts it at the top, nose to the lake. He kicks on the flat and uphill (leg in view, scrape sound), runs free down the big hill
   (`HILL_TOP`) and slows to a walk by the lake. **The board never goes down the steps.**
5. He speaks of home on Uranus and whoops on the hill (`Ep2DockRide.HIS`); mounting his horse at Logan's he says goodbye to the board
   (`LogansLakeChamber.BOARD_BYE`).

| What | Code |
|---|---|
| The board's shape: walnut, leather, brass tacks, golden edge rails, horseshoe, 4x4 tyres | `src/episode2/actors/ep2_trail_board.gd` |
| Steps, rope rig, sale, haul, ride, lines | `src/episode2/chamber/ep2_dock_ride.gd` |
| Where he may walk beyond the ridge | `Ep2DockRide.stand`, `RiverCoverChamber.floor_at` |
| The kicking leg | `src/episode2/actors/ep2_board_leg.gd` |
| Roll and kick sounds | `board_roll_loop`, `board_kick` in `assets/town-audio.json` (sfx) |
| Saved | the armory snapshot, `trail_board` |

- Rich and Utah stay at the dock, Logan stays at the lake. Walking back still works without the board.
- Rich's lines (`Ep2DockRide.LINES`) and Lil Blunt's are recorded in their own voices (`assets/town-audio.json`, takes in `extras/audio/town`). The price
  also stands as the objective (`OFFER`). To change any words: edit both files and record; for Rich also run `tools/ep2_lips/tracks.py`.
- Gate: `tests/ep2_trail_board_test.tscn`. Pictures: `tools/ep2_shots/day88_fight_and_board_shot.tscn`.
