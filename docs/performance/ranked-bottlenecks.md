# Ranked bottlenecks

Most expensive first, per kind. A row needs a number and its source; take a row out only when it is proven or shown to be impossible.
Take one: put your branch in "State". Method: `OPTIMIZATION.md`.

## What the player feels
| # | What | Number | Source | State |
|---|---|---|---|---|
| G1 | Auction road is built during the ride on the trail: heavy steps | was 315 ms worst, 8 frames over 100 ms; now 60-88 ms worst, none over 100 ms, native | `auction_ride_audio.tscn -- long=25`, 2026-12-28 | done; browser not measured |
| G2 | Hand-over at the fork to the auction road | was 148 ms, now 110-118 ms, native: the rest is moving the trail (4,000 nodes) and the new room's first frame | same | open, smaller |
| G2b | A run resumed at the lake reads Inferno Bull on the trail for the forest behind him | was 324 ms in one frame, now three of 95-123 ms: one is a single large picture | same | open, smaller |
| G3 | First play of a long song decodes it whole | about 0.7 MB a second of music, one frame | skill `ep2-browser-memory` | rule exists: start behind a wipe |

## From finished to live
Check times: `ops/shipping/gate-times.json`, 293 gates, 107 machine minutes. A full check is as slow as its slowest machine.

| # | What | Number | Idea to test | State |
|---|---|---|---|---|
| C0 | Eight test machines, unevenly loaded | slowest 454 s, quickest 251 s; about 329 s each with fresh times | write fresh times when `gates.py audit` says they are old | done; read the real time after a run |
| C1 | `town_autonomy_play`, three parts, and `stable_yard_shot` | 664 s and 92 s on GitHub | only the saved frame is drawn now | done: here one part takes 88 s instead of 172 s, the yard 31 s instead of 67 s |
| C2 | Checkout in every job | 32-110 s in each of 11 jobs | 2.7 GB of tracked files; which jobs need `docs/` and `artifacts/`? | open |
| C3 | `ep2_spatial_fit_test` | 164 s | a quarter loads scenes, a sixth is `skinned_bone_points` in `src/debug/ep2_spatial_fit.gd` | open |
| C4 | `ep2_no_forced_swap_test` | 132 s | profile | open |
| C5 | `ep2_river_run_escort_test` | 128 s | profile | open |
| C6 | `guards`: full history checkout, then gitleaks | 66-75 s + 71 s | it scans all history on every run; nothing may be left unscanned | open |
| C7 | `security-sentinel.sh` | 16.2 s to 7.5 s, here | left: five greps that read the models in `src/`, 0.4-0.7 s each | key scan done, see `shipped-optimizations.md` |
| C8 | `ep2_gold_town_test` | 199 s to 136 s, here | left: the townsfolk's own steps, 29% | town places are looked up now |
