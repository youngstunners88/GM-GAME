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
