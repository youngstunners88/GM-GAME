# Founder questions, 2026-12-07 (sent once; work continues without waiting)

1. **F9 auction road through the mountain** — tunnel, or re-route round it?
   Measured: the road never dips below the terrain heightfield on either route (trail fork, and the
   lake return after Day 88) — see `captures/f9_road_topdown.png`, `captures/f9_road_topdown_lake_route.png`.
   The "mountain" is therefore a separate backdrop mesh on the road. **Recommendation: re-route** (no new
   assets, common sense); a timbered GoldMine mine tunnel is the alternative.
2. **F11 heist film** — re-shoot (paid Seedance, shot list + cost first) or the theft **in-engine** in the hall?
   **Recommendation: in-engine.** (F2 also found the auctioneer was cut off every ~6 s; fixed.)
3. **F13 gate guards' golden Thompsons** — port arms, or low ready?

Answers: _pending_

Note 2026-12-09 (F9): his FIX_THE_SHIT_1 text already gives the rule - "If the mountain stays fixed then we can make it a tunnel
... but if the mountain is misplaced then fix this". F9 proceeds on that rule (find the mountain, classify it); an answer here
still wins. Measurements: `f9_findings/README.md`.

Applied 2026-12-09 (F9, his rule): **misplaced -> fixed, no tunnel.** The mountain was found on the real session path
(`Ep2Playtest.AUCTION`, `tools/ep2_shots/f9_session_ride.tscn`): it is the trail's copy of Logan's Lake's own ground
(`TrailBehindReal/Visuals/ActualLogansLake/ShoreAndMountain`, added by the 2026-12-02 continuous-lake change). That heightfield
stops in open 22-46 m cut walls on its west and north edges, which stand beside the road to the grounds (road s 246-490, 78-268 m
to the right) as cut-off hills and a floating slab, and the trail's last 90 m were dug under its flank. Nothing stood on the road
itself, so no tunnel. Fixed at the writer: the hills now fall to the desert floor (`Ep2LakeLandscape._build_foot`) and the trail
has its own cut (`Ep2LakeLandform.trail_cut`). Evidence: `f9_findings/README.md`. A different answer from him still wins.
