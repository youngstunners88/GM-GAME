# Ranked bottlenecks

Most expensive first, per kind. A row needs a number and its source; take a row out only when it is proven or shown to be impossible.
Take one: put your branch in "State". Method: `OPTIMIZATION.md`.

## What the player feels
| # | What | Number | Source | State |
|---|---|---|---|---|
| G1 | Auction road is built during the ride on the trail: heavy steps | 100-250 ms in one frame, native | skill `ep2-prebuild-frame-budget`, 2026-12-23. Measure again first | open |
| G2 | Hand-over at the fork to the auction road | about 120 ms, native | same | open |
| G3 | First play of a long song decodes it whole | about 0.7 MB a second of music, one frame | skill `ep2-browser-memory` | rule exists: start behind a wipe |

## From finished to live
Check times: `ops/shipping/gate-times.json`, 275 gates, 96 machine minutes. Steps: successful runs of 2026-12-28.

| # | What | Number | Idea to test | State |
|---|---|---|---|---|
| C1 | `town_autonomy_play`, three parts | 767 s, 13% of all gate time | 605 frames drawn by software; profile whether drawing, saving or the crowd costs | open |
| C2 | Checkout in every job | 32-110 s in each of 11 jobs | 2.7 GB of tracked files; which jobs need `docs/` and `artifacts/`? | open |
| C3 | `ep2_spatial_fit_test` | 194 s | it already has sections (`only=ride`); run them as parts | open |
| C4 | `ep2_no_forced_swap_test` | 170 s | profile | open |
| C5 | `ep2_river_run_escort_test` | 138 s | profile | open |
| C6 | `guards`: full history checkout, then gitleaks | 66-75 s + 71 s | it scans all history on every run; nothing may be left unscanned | open |
| C7 | `security-sentinel.sh` | 16.2 s to 7.5 s, here | left: five greps that read the models in `src/`, 0.4-0.7 s each | key scan done, see `shipped-optimizations.md` |
