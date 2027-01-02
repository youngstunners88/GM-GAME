---
name: gm-game-episode2-cowboy-skateboard-return
description: Rich's cowboy trail board - sold from the ridge top over the day-88 dock, heaved up by Lil Blunt himself, ridden without a break to Logan's shore, sold to Logan for 2 BTC and fished aboard with his rod. Use when changing the board, the dock after the handoff, the way back to the lake, Logan's Day 88 words, or when the founder says "skateboard", "ride back", "board sound", "trade the board".
---

# The trail board

1. The Shipment is in (`Beat.DONE`). Rich walks out to the board on the dock and calls his offer up to Lil Blunt on the ridge top (`TOP_REACH`).
2. E up there buys it for exactly **2 BTC**; short of that nothing is taken. Lil Blunt never goes down to the dock.
3. Rich walks to its nose and ties it on (`_tick_tie`, state `tie`). **Lil Blunt heaves it up himself**: the first E takes the rope, each E
   after that is one pull (`HEAVES`), both gloves on the line (`Ep2RopeHands`), no gun. No press, no movement; letting go keeps it where it
   hangs. The rope runs nose, pulley, low block (`LEAD`), fists: the low block keeps his arms out of the view of the board.
   **Only the rope brings it up. No ramp, steps or stairs, ever.** It can be ridden only once it stands on the ridge.
4. E mounts it. He cannot leave it before Logan. **Nothing of his leg shows**; only the eye dips on a kick.
5. Kicks: flat, gentle and downhill ground. Every `KICK_FLAT` s, down to `KICK_HILL` s by speed and grade. **None on the ridge's plank steps**
   (`RiverCoverChamber.plank_steps_at`), nor just before them: she glides over.
6. Nine riding lines at their places on the way (`Ep2BoardRide.ON_THE_WAY`), each once. The whole ride lasts only 30 to 45 s.
7. The ride goes on through the room change (`carry` -> handoff `board_ride` -> `resume`) and ends at `Ep2Day88Meeting.STOP`.
8. Logan, fishing on the water and facing the bank, speaks only when he is reached. Then E trades the board for 2 BTC; he casts, hooks it, reels
   it in and props it on the bow (`Ep2LoganSkiff.fetch`). He goes ashore for a shot horse only after that.

| What | Code |
|---|---|
| The board's shape | `src/episode2/actors/ep2_trail_board.gd` |
| Rope rig, sale, haul | `src/episode2/chamber/ep2_dock_ride.gd` |
| Riding, kicks, sounds, his lines (both rooms) | `src/episode2/chamber/ep2_board_ride.gd` |
| Arrival, Logan's words, the trade | `src/episode2/chamber/ep2_day88_meeting.gd` |
| The rod fetching the board | `src/episode2/actors/ep2_logan_skiff.gd`, `Catch` |
| Saved | armory snapshot: `trail_board`, `trail_board_below` (paid for, still on the dock; missing in an old save = already up), `trail_board_traded` |

- Every line is recorded (`assets/town-audio.json`; then `tools/ep2_lips/tracks.py`). Words live in the code and the JSON: change both.
- Gate: `tests/ep2_trail_board_test.tscn`. Pictures: `tools/ep2_shots/board_to_logan_shot.tscn` (add `lake` for the shore), `board_heave_shot.tscn` (the knot and every pull).
