# System map (Episode 2, the first-person game)

| System | Main file and entry | Also | Skill | Check |
|---|---|---|---|---|
| Player: walk, look, shoot, room frame | `src/episode2/chamber/interlude_base.gd` `step()` | each room extends it | `ep2-world-common-sense` | `ep2_logans_lake_test` |
| Weapons owned, held, ammunition | `src/episode2/chamber/ep2_armory_state.gd` | `ep2_armory_gun_view.gd` | `ep2-armory-guns` | `ep2_armory_chain_test` |
| HUD, rounds, weapon picker | `src/episode2/chamber/ep2_fps_hud.gd` `_draw()`, `shows_rounds()` | `interlude_base.gd` feeds it | `ep2-weapon-selector-icons` | `ep2_pickaxe_and_skyline_test` |
| Rooms and hand-overs | `src/episode2/session/ep2_session_root.gd` `_enter_chamber_chained()` | `src/episode2/session/world_routes.gd` `travel()` | `ep2-world-is-one-place` | `ep2_world_is_one_place_test` |
| Building rooms without a hitch | `src/episode2/session/ep2_slice.gd` | each room's `_build_steps()` | `ep2-prebuild-frame-budget` | `ep2_after_minister_test` |
| Town: streets, solids, desert, mesas | `src/episode2/chamber/ep2_gold_town.gd` `build()`, `collide()`, `mesa_transforms()` | `gold_town.gd` (the story and people) | `ep2-western-world-forge` | `ep2_gold_town_test` |
| Staying with a man who speaks | `src/episode2/chamber/interlude_base.gd` `_kept_near()`, each room answers `_kept_by()` | `gold_town.gd`, `logans_lake.gd`, `river_cover.gd` | `ep2-npc-conversation-flow` | `ep2_kept_in_talk_test` |
| Townspeople: body, clips | `src/episode2/actors/ep2_town_folk.gd` `setup()` | `ep2_stride_walk.gd`, `ep2_talk_arms.gd`, `ep2_lady_moves.gd` | `ep2-npc-gestures` | `ep2_lady_moves_test` |
| Farmer and donkey | `src/episode2/actors/ep2_farmer_trip.gd` `tick()` | `ep2_road_cart.gd`, `ep2_farmer_groom.gd` | `ep2-road-donkey-cart` | `ep2_farmer_groom_test` |
| Spoken lines | `src/episode2/audio/ep2_speech.gd`, `src/episode2/audio/town_voice_bank.gd` | `src/autoload/audio_manager.gd` `play_voice()` | `ep2-npc-conversation-flow` | `ep2_town_audio_test` |
| Mouths | `src/episode2/actors/ep2_mouth.gd` `hear()` | `src/episode2/audio/ep2_lip_tracks.gd` (generated) | `ep2-talking-mouths` | `ep2_mouths_test` |
