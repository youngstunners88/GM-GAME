# Issue registry

Repaired faults with their proven cause. Earlier ones: `docs/founder-feedback/` (by date) and `STATUS.md`.

| Date | Fault | Cause | Repaired in | Check |
|---|---|---|---|---|
| 2026-12-29 | He could walk away from Dude, Mike Dean, the Sheriff, Rich and the giant while they spoke | nothing held him; each talk only noticed that he had gone | `interlude_base.gd` `_kept_near()`, `_kept_by()` in each room | `ep2_kept_in_talk_test` |
| 2026-12-29 | The game stuck after Mike Dean's last word | the whole lake trail was built in the 1.6 s after it (24 slow frames, worst 118 ms) | built in thin slices while he talks; `TOWN_REST` in `ep2_session_root.gd` | `ep2_after_minister_test` |
| 2026-12-29 | The hotel's women stood and walked like men | men's clips; the three window women's legs were skinned to the hips | `ep2_lady_moves.gd`, `tools/ep2_rig/hotel_window_legs.py` | `ep2_lady_moves_test` |
| 2026-12-29 | Farmer: reins through the donkey, an empty hand, never off his seat | both reins ran straight from one hand to the bit | `ep2_road_cart.gd`, `ep2_farmer_groom.gd` | `ep2_farmer_groom_test`, `ep2_road_cart_motion_test` |
| 2026-12-29 | GM-001: the pickaxe showed ammunition | the HUD printed the rounds of the gun he had put down | `ep2_fps_hud.gd` `shows_rounds()` | `ep2_pickaxe_and_skyline_test` |
| 2026-12-29 | GM-002: no auction house on the town's horizon | only the trail and the road drew it, and a mesa stood on the line of sight | `ep2_auction_far.gd`, `ep2_gold_town.gd` `mesa_transforms()` | `ep2_pickaxe_and_skyline_test`, `ep2_mountain_off_road_test` |
| 2026-12-29 | GM-003: speaking men with still mouths | not reproduced: every recorded speaker has lips and every line moves them | nothing but the farmer's new line, `tools/ep2_lips/tracks.py` | `ep2_mouths_test` |

## Episode 2 targeted repairs
See [verification](VERIFICATION.md) for test conditions and [system map](SYSTEM-MAP.md) for callers. Paths below use src/episode2 as the base.

## GM-001 · IMPLEMENTED
The pick showed 4 / 15 and shell pips. chamber/interlude_base.gd passed the retained gun's counts while the tool was selected. chamber/ep2_fps_hud.gd also drew the ammo block unconditionally. _tick_viewmodel now supplies the actual swing recovery from chamber/ep2_viewmodel.gd. _draw_pick renders the pick icon and a temporary recovery bar with a desktop melee label. A missing streamed icon falls back to a drawn pick. The empty inventory suppresses the readout. chamber/gold_town.gd explicitly overrides held equipment for the mounted Gatling. Check switching and reload in personal_armory, weapons and repair.

## GM-002 · IMPLEMENTED
Town drew the short fork without the early trail's hall or markers. chamber/auction_road.gd now shares porch_transform and add_far_markers. chamber/ep2_auction_house.gd omits distant signs in town. chamber/ep2_auction_early.gd and chamber/gold_town.gd use the same orientation and porch. _step_auction_far adds chamber/ep2_auction_far.gd, which builds the exterior, retries on pack mount and switches visibility in _enter_tree when borrowed. Test auction_fork and repair. The original camera pose is unavailable. Legitimate mesas remain opaque.

## GM-003 · IMPLEMENTED with reproduction limits
The Stockpile pair appeared silent. Baseline renders demonstrated working jaw motion. A still image cannot establish the original playback failure. The old player path inferred a take from resource_path and could select a nearby worker when its owner's rig was unavailable. The old clock also continued on a paused player. extras/stockpile/yard_voice.gd now carries the known bank ID through audio/ep2_speech.gd to actors/ep2_mouth.gd. hear_line selects the owning worker, tick holds on pause, _rest resets the four dedicated lip poses even when body clips are stationary, and the two facial rigs have greater jaw travel. The shared carrier skin also receives this tuning on the stacker. Keep scheduling and body clips intact. Test mouths and repair with a silent listener and repeated turns.

## Source anchors at implementation
Use the symbols when line numbers drift. File paths start at src/episode2.

| Issue | Caller → consumer |
|---|---|
| GM-001 | chamber/interlude_base.gd:1327 → chamber/ep2_viewmodel.gd:1080 and chamber/ep2_fps_hud.gd:493. Mounted override in chamber/gold_town.gd:1219. |
| GM-002 | chamber/gold_town.gd:630 → chamber/ep2_auction_far.gd:34 → chamber/auction_road.gd:92 and 518 → chamber/ep2_auction_house.gd:461. Trail counterparts in chamber/ep2_auction_early.gd:71 and chamber/ep2_lake_road.gd:116. |
| GM-003 | extras/stockpile/yard_voice.gd:103 → audio/ep2_speech.gd:37 → actors/ep2_mouth.gd:94, 221 and 290. |
