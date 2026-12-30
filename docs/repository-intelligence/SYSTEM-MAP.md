# Episode 2 runtime routes

## hud axe melee weapons inventory GM-001
- `src/episode2/chamber/ep2_armory_state.gd` owns select, snapshot and restore. PICK is a tool. The simulation still retains a gun.
- `src/episode2/chamber/interlude_base.gd` handles _move_player, shoot and _tick_viewmodel. `src/episode2/chamber/ep2_viewmodel.gd` handles fire, pick_recovery and _step_pickaxe. `src/episode2/chamber/ep2_winchester.gd` handles trigger and reload.
- `src/episode2/chamber/ep2_fps_hud.gd` selects _draw_pick or ammo in _draw. `src/episode2/chamber/ep2_weapon_selector.gd` loads `src/episode2/extras/armory/showcase/war_pick_icon.png`. The mounted override lives in `src/episode2/chamber/gold_town.gd`.
- `.claude/skills/ep2-living-woods/SKILL.md` · `tests/ep2_personal_armory_test.tscn` · `tests/ep2_weapons_test.tscn` · `tests/ep2_repair_test.tscn` · `docs/repository-intelligence/ASSET-INDEX.md`

## auction-house world-building terrain landmarks transitions GM-002
- `src/episode2/session/ep2_session_root.gd` handles room prebuild. `src/episode2/session/world_routes.gd` handles travel. `src/episode2/chamber/ep2_gold_town.gd` builds desert terrain and grades lighting.
- `src/episode2/chamber/ep2_lake_road.gd` defines fork_point and show_branch. `src/episode2/chamber/auction_road.gd` defines porch_transform and add_far_markers. `src/episode2/chamber/gold_town.gd` builds _step_auction_view. `src/episode2/chamber/lake_trail.gd` adopts the town and hands off `src/episode2/chamber/ep2_auction_early.gd` to preview_road.
- `src/episode2/chamber/ep2_auction_house.gd` builds far_shell from `src/episode2/extras/town/auction_house.glb` after `src/episode2/ep2_extras.gd` reports availability.
- `.claude/skills/world-building-workflow/SKILL.md` · `tests/ep2_auction_fork_test.tscn` · `tests/ep2_one_world_ride_test.tscn` · `tests/ep2_repair_test.tscn` · `docs/repository-intelligence/WORLD-LANDMARKS.md`

## lip-sync npc-dialogue audio animation stockpile GM-003
- `src/episode2/chamber/gold_town.gd` builds _build_back_lot_miners. `src/episode2/extras/stockpile/stockpile_workers.gd` assigns CREW and by_id. `src/episode2/extras/stockpile/crew_man.gd` installs the rig before manual clip playback.
- `src/episode2/extras/stockpile/yard_talk.gd` schedules turns. `src/episode2/extras/stockpile/yard_voice.gd` gates say and hush. `src/episode2/audio/town_voice_bank.gd` maps take IDs. `src/episode2/audio/ep2_speech.gd` calls hear_line from play_3d. `src/episode2/actors/ep2_mouth.gd` samples `src/episode2/audio/ep2_lip_tracks.gd` in tick and applies Lips over body motion.
- `src/episode2/extras/stockpile/crew/crew_weighmaster.glb` · `src/episode2/extras/stockpile/crew/crew_carrier.glb` · `.claude/skills/ep2-talking-mouths/SKILL.md` · `tests/ep2_mouths_test.tscn` · `tests/ep2_repair_test.tscn` · `docs/repository-intelligence/CHARACTER-REGISTRY.md`

## skills
Use `docs/repository-intelligence/SKILL-REGISTRY.md` for selection and limits. Consult `.claude/skills/world-building-workflow/SKILL.md`, `.claude/skills/ep2-talking-mouths/SKILL.md` and `.claude/skills/quality-review/SKILL.md`. Check `tests/ep2_repair_test.tscn` and `docs/repository-intelligence/VERIFICATION.md` for test coverage.
