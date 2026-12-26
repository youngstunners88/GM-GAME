---
name: ep2-saloon-darts
description: The playable BONDS dart board in the GoldMine saloon - the founder's bond artwork as the board, darts bought from the barman for 1/28 BTC, aiming, throwing, scoring by bond, the slate, the save. TRIGGER on "dart", "darts", "dart board", "bonds board", "bullseye", exact BTC (fractions) in the purse, or changing the bond artwork.
---

# Saloon darts

- **Script:** `src/episode2/chamber/ep2_saloon_darts.gd` (rules, aim, flight, hand, slate). The room only owns camera, input and purse:
  the block "the BONDS dart board in the saloon" in `gold_town.gd`. The barman's part is `Ep2BarmanArms.hand_over()` (a dry serve).
- **Frame:** node origin on the wall behind the bull, +z to the thrower, +x to his right, +y up. All aim and hits are in that frame.
- **Art:** `src/episode2/extras/town/darts/` (streamed pack). Board picture = the founder's `BondsDarts.svg`, square, centred on the bull.
  Model: `blender -b --factory-startup -P tools/ep2_blender/build_darts_kit.py`. Ring radii (`R_*`, artwork pixels) and `WEDGES` were read
  off the picture: a new picture means re-reading both, and `GameManager.DART_BONDS` must list the same bonds (the test compares them).
- **Rules:** bond 10, star 25, double x2, triple x3, bull 50, off the board 0. The darts cost 1/28 BTC (`PRICE_BTC`) once and are his for good.
  No crypto is paid out for playing.
- **BTC is exact:** `purse_btc_balance()` / `purse_spend_btc()`; whole balances stay ints in the save. Show it with `purse_btc_text()` (four decimals at most).
- **The throw is a draw and a release.** Hold the trigger: the arm goes back (`draw`, 1.0 = full, `DRAW_S`). Let go: the dart flies to the drop mark. Short drops low, too far sails
  high (`DRAW_LIFT`); past a full draw the arm shakes. Holding aim steadies the sway. Every second turn the hand is quicker and shakier (`hard()`).
- **How he is told, without words:** the drop mark in the sight (HUD `drop_mark`, gold when true) and three chalk drawings on the slate. Words only where keys are shown, and in
  the call after a miss (`draw_note`).
- **Release comes from polling** (`ep2_session_root._hold_trigger`), so a lost focus or a lifted finger always lets go.
- **From the line:** `OCHE` 3.5 m. The slate is scaled to be read from there; words left, figures right, never one centred block.
- **One board.** Rooms are moved in the scene tree on every arrival and return, and `_exit_tree` runs each time. Freeing something there made the board think it was never built,
  and it hung a second board and slate over the first: that was the garbled text. Free in `NOTIFICATION_PREDELETE`, or make it a child.
- **No first-throw hitch:** the dart patterns lie inside the board so their shaders are drawn with the room, the sounds are decoded with the room, and no other room is built while he
  plays (`in_a_game_of_skill`).
- **Prove it:** `tests/ep2_saloon_darts_test.tscn`, and look at `tools/ep2_shots/darts_shot.tscn` (wide and portrait).
