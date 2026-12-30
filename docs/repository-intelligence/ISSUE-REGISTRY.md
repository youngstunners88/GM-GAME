# Episode 2 targeted repairs
See [verification](VERIFICATION.md) for test conditions and [system map](SYSTEM-MAP.md) for callers. Paths below use src/episode2 as the base.

## GM-001 · IMPLEMENTED
The pick showed 4 / 15 and shell pips. chamber/interlude_base.gd passed the retained gun's counts while the tool was selected. chamber/ep2_fps_hud.gd also drew the ammo block unconditionally. _tick_viewmodel now supplies the actual swing recovery from chamber/ep2_viewmodel.gd. _draw_pick renders the pick icon and a temporary recovery bar with a desktop melee label. A missing streamed icon falls back to a drawn pick. The empty inventory suppresses the readout. chamber/gold_town.gd explicitly overrides held equipment for the mounted Gatling. Check switching and reload in personal_armory, weapons and repair.

## GM-002 · IMPLEMENTED
Town drew the short fork without the early trail's hall or markers. chamber/auction_road.gd now shares porch_transform and add_far_markers. chamber/ep2_auction_house.gd omits distant signs in town. chamber/ep2_auction_early.gd and chamber/gold_town.gd use the same orientation and porch. _step_auction_view adds an exterior only and _tick handles a late extras pack. chamber/ep2_lake_road.gd hides and restores the vista with show_branch. Test auction_fork and repair. The original camera pose is unavailable. Legitimate mesas remain opaque.

## GM-003 · IMPLEMENTED with reproduction limits
The Stockpile pair appeared silent. Baseline renders demonstrated working jaw motion. A still image cannot establish the original playback failure. The old player path inferred a take from resource_path and could select a nearby worker when its owner's rig was unavailable. The old clock also continued on a paused player. extras/stockpile/yard_voice.gd now carries the known bank ID through audio/ep2_speech.gd to actors/ep2_mouth.gd. hear_line selects the owning worker, tick holds on pause, _rest resets the four dedicated lip poses even when body clips are stationary, and the two facial rigs have greater jaw travel. The shared carrier skin also receives this tuning on the stacker. Keep scheduling and body clips intact. Test mouths and repair with a silent listener and repeated turns.

## Source anchors at implementation
Use the symbols when line numbers drift. File paths start at src/episode2.

| Issue | Caller → consumer |
|---|---|
| GM-001 | chamber/interlude_base.gd:1299 → chamber/ep2_viewmodel.gd:1080 and chamber/ep2_fps_hud.gd:488. Mounted override in chamber/gold_town.gd:1205. |
| GM-002 | chamber/gold_town.gd:594 → chamber/auction_road.gd:92 and 518 → chamber/ep2_auction_house.gd:459. Trail counterparts in chamber/ep2_auction_early.gd:71 and chamber/ep2_lake_road.gd:116. |
| GM-003 | extras/stockpile/yard_voice.gd:103 → audio/ep2_speech.gd:37 → actors/ep2_mouth.gd:94, 221 and 290. |
