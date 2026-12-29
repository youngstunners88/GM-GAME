---
name: ep2-instant-transition
description: The runner -> hideout cut must start on the frame it is asked to. TRIGGER on "delay", "delayed", "stuck on the cart", "slow to start", "loading hitch", edits to Ep2SessionRoot._warm_chamber_assets, SmeltingFacilityChamber.setup/_start_video_film/_ensure_room, CLIFF_HANDOFF.
---
# The rule
Nothing heavy runs between the runner's last frame and the film's first frame.
1. First runner panic (`cliff_panic`, 120 m out): `_warm_chamber_assets` requests the film `.ogv` and every hideout `.glb` on a worker thread.
2. At `chamber_z - CLIFF_HANDOFF` the session root instantiates the facility; `setup()` starts the video in the same frame (measured: setup returns in ~10 ms) and builds NOTHING.
3. `PREBUILD_AT` (1 s) into the film the room is built behind the picture. `_ready` must not build it (it defers its fallback build one frame, so `setup()` decides).
4. Film kf1 is the runner view (cart from behind in the mine, same speed): a match-cut, no fade.
# Never
Build the room, load models or run a fade-from-black before the first video frame. Gate: `tests/ep2_smelting_facility_test.gd` ("playing from frame 0", "not built at 0.5 s").
# While the film plays
Film, sound and game share one thread in the browser: any frame over about 40 ms freezes the picture and crackles.
- Room pieces are built one a frame. The ride he left is freed a few pieces a frame (`Ep2SessionRoot._retire`), never in one go.
- Shader looks can cost over a second each, so they are drawn only in `FILM_QUIET` (silent, nearly still film seconds), what he lands on
  first, and only if the last look's cost fits what is left of the quiet. The rest waits for the held last picture. If the film is
  re-cut, measure the quiet moments again (`ffmpeg -af silencedetect`, then look at the frames).
# Measure
Native: `tools/ep2_perf/film_cut_probe.tscn -- cut=cart|heist secs=N [skip=N]`. Browser: `node scripts/ep2-film-cut-web-probe.mjs cart|heist <url>`.
Both print every freeze over 120 ms. Run one after any change to what happens behind a film.
# Skipping
SPACE during the film freezes the picture he skipped on; the room is finished and drawn behind it, then the picture dissolves. Never cut to black.
