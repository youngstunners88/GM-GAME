# System map (Episode 2, the first-person game)

| System | Main file and entry | Also | Skill | Check |
|---|---|---|---|---|
| Player: walk, look, shoot, room frame | `src/episode2/chamber/interlude_base.gd` `step()` | each room extends it | `ep2-world-common-sense` | `ep2_logans_lake_test` |
| Weapons owned, held, ammunition | `src/episode2/chamber/ep2_armory_state.gd` | `ep2_armory_gun_view.gd` | `ep2-armory-guns` | `ep2_armory_chain_test` |
| HUD, rounds, weapon picker | `src/episode2/chamber/ep2_fps_hud.gd` `_draw()`, `shows_rounds()` | `interlude_base.gd` feeds it | `ep2-weapon-selector-icons` | `ep2_pickaxe_and_skyline_test` |
| Rooms and hand-overs | `src/episode2/session/ep2_session_root.gd` `_enter_chamber_chained()` | `src/episode2/session/world_routes.gd` `travel()` | `ep2-world-is-one-place` | `ep2_world_is_one_place_test` |
| Building rooms without a hitch | `src/episode2/session/ep2_slice.gd` | each room's `_build_steps()` | `ep2-prebuild-frame-budget` | `ep2_after_minister_test` |
| Town: streets, solids, desert, mesas | `src/episode2/chamber/ep2_gold_town.gd` `build()`, `collide()`, `mesa_transforms()` | `gold_town.gd` (the story and people) | `ep2-western-world-forge` | `ep2_gold_town_test` |
| Staying with a man who speaks | `src/episode2/chamber/interlude_base.gd` `_kept_near()`, each room answers `_kept_by()` | `gold_town.gd`, `river_cover.gd` | `ep2-npc-conversation-flow` | `ep2_kept_in_talk_test` |
| Townspeople: body, clips | `src/episode2/actors/ep2_town_folk.gd` `setup()` | `ep2_stride_walk.gd`, `ep2_talk_arms.gd`, `ep2_lady_moves.gd` | `ep2-npc-gestures` | `ep2_lady_moves_test` |
| Farmer and donkey | `src/episode2/actors/ep2_farmer_trip.gd` `tick()` | `ep2_road_cart.gd`, `ep2_farmer_groom.gd` | `ep2-road-donkey-cart` | `ep2_farmer_groom_test` |
| Spoken lines | `src/episode2/audio/ep2_speech.gd`, `src/episode2/audio/town_voice_bank.gd` | `src/autoload/audio_manager.gd` `play_voice()` | `ep2-npc-conversation-flow` | `ep2_town_audio_test` |
| Mouths | `src/episode2/actors/ep2_mouth.gd` `hear()` | `src/episode2/audio/ep2_lip_tracks.gd` (generated) | `ep2-talking-mouths` | `ep2_mouths_test` |

## Episode 2 runtime routes

## hud axe melee weapons inventory GM-001
- `src/episode2/chamber/ep2_armory_state.gd` owns select, snapshot and restore. PICK is a tool. The simulation still retains a gun.
- `src/episode2/chamber/interlude_base.gd` handles _move_player, shoot and _tick_viewmodel. `src/episode2/chamber/ep2_viewmodel.gd` handles fire, pick_recovery and _step_pickaxe. `src/episode2/chamber/ep2_winchester.gd` handles trigger and reload.
- `src/episode2/chamber/ep2_fps_hud.gd` selects _draw_pick or ammo in _draw. `src/episode2/chamber/ep2_weapon_selector.gd` loads `src/episode2/extras/armory/showcase/war_pick_icon.png`. The mounted override lives in `src/episode2/chamber/gold_town.gd`.
- `.claude/skills/ep2-living-woods/SKILL.md` · `tests/ep2_personal_armory_test.tscn` · `tests/ep2_weapons_test.tscn` · `tests/ep2_repair_test.tscn` · `docs/repository-intelligence/ASSET-INDEX.md`

## auction-house world-building terrain landmarks transitions GM-002
- `src/episode2/session/ep2_session_root.gd` handles room prebuild. `src/episode2/session/world_routes.gd` handles travel. `src/episode2/chamber/ep2_gold_town.gd` builds desert terrain and grades lighting.
- `src/episode2/chamber/ep2_lake_road.gd` defines fork_point and show_branch. `src/episode2/chamber/auction_road.gd` defines porch_transform and add_far_markers. `src/episode2/chamber/gold_town.gd` calls _step_auction_far. `src/episode2/chamber/ep2_auction_far.gd` owns the skyline and its late pack retry. `src/episode2/chamber/lake_trail.gd` adopts the town and hands off `src/episode2/chamber/ep2_auction_early.gd` to preview_road.
- `src/episode2/chamber/ep2_auction_house.gd` builds far_shell from `src/episode2/extras/town/auction_house.glb` after `src/episode2/ep2_extras.gd` reports availability.
- `.claude/skills/world-building-workflow/SKILL.md` · `tests/ep2_pickaxe_and_skyline_test.tscn` · `tests/ep2_auction_fork_test.tscn` · `tests/ep2_one_world_ride_test.tscn` · `tests/ep2_repair_test.tscn` · `docs/repository-intelligence/WORLD-LANDMARKS.md`

## lip-sync npc-dialogue audio animation stockpile GM-003
- `src/episode2/chamber/gold_town.gd` builds _build_back_lot_miners. `src/episode2/extras/stockpile/stockpile_workers.gd` assigns CREW and by_id. `src/episode2/extras/stockpile/crew_man.gd` installs the rig before manual clip playback.
- `src/episode2/extras/stockpile/yard_talk.gd` schedules turns. `src/episode2/extras/stockpile/yard_voice.gd` gates say and hush. `src/episode2/audio/town_voice_bank.gd` maps take IDs. `src/episode2/audio/ep2_speech.gd` calls hear_line from play_3d. `src/episode2/actors/ep2_mouth.gd` samples `src/episode2/audio/ep2_lip_tracks.gd` in tick and applies Lips over body motion.
- `src/episode2/extras/stockpile/crew/crew_weighmaster.glb` · `src/episode2/extras/stockpile/crew/crew_carrier.glb` · `.claude/skills/ep2-talking-mouths/SKILL.md` · `tests/ep2_mouths_test.tscn` · `tests/ep2_repair_test.tscn` · `docs/repository-intelligence/CHARACTER-REGISTRY.md`

## skills
Use `docs/repository-intelligence/SKILL-REGISTRY.md` for selection and limits. Consult `.claude/skills/world-building-workflow/SKILL.md`, `.claude/skills/ep2-talking-mouths/SKILL.md` and `.claude/skills/quality-review/SKILL.md`. Check `tests/ep2_repair_test.tscn` and `docs/repository-intelligence/VERIFICATION.md` for test coverage.
