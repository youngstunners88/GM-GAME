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
- **The dart lands where the sight points at the click.** Difficulty is the arm's sway only (hold aim to steady it, 2.2 s of breath).
- **Prove it:** `tests/ep2_saloon_darts_test.tscn`, and look at `tools/ep2_shots/darts_shot.tscn` (wide and portrait).
