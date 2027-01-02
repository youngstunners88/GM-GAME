# File map: Rich and Utah ride to the auction hall, then the three-man chase to GoldMine Station

Mapped against `youngstunners88/GM-GAME` master at commit `4b9ec2f2` (2027-01-02 11:32 UTC). Line numbers drift after that commit: if a range looks wrong, search for the function name in the same file. Godot 4.3 GDScript project; Episode 2 is a first-person shooter.

Read this page instead of searching the repo. Open only the ranges listed for the part you are working on.

**Built 2027-01-02.** The line numbers below are from before the build. What it added:

| File | What |
|---|---|
| `src/episode2/chamber/ep2_partners_ride.gd` | Rich and Utah: `arrive()` down the road, `TALK` / `JOIN` lines, `_place_for()` their places on the ride, `_fight()` |
| `src/episode2/chamber/ep2_elite_ride.gd` | `mount_up()` (any man on a saddled horse), `marks()`, `shot()`, `drop()`, `bodies()`, riderless horses `_stray()` |
| `src/episode2/actors/ep2_rider_fall.gd` | The fall out of the saddle, shared with `lake_trail.gd` |
| `src/episode2/art/ep2_horse_coat.gd` | Coats `raven` and `fawn`, `PARTNERS`, the marked shader; mask `src/episode2/extras/town/horse_marks.png` from `tools/ep2_forge/horse_marks.py` |
| `src/episode2/chamber/auction_road.gd` | `_tick_partners()`, `_partners_told()`, `_partners_join()`, `_build_rejoin()` / `_rejoin()` for a saved game |
| `src/episode2/chamber/ep2_armory_state.gd` | `partners_joined`, the saved fact |
| `tests/ep2_rich_utah_ride_test.tscn`, `tools/ep2_shots/rich_utah_ride_shot.tscn` | The gate and the pictures |

## 0. The repo's own maps (already there, use them first)

| What | Where |
|---|---|
| Area rules for Episode 2 (founder locks, first-person only) | `src/episode2/CONTEXT.md` |
| Which file owns a system | `docs/repository-intelligence/START-HERE.md`, `SYSTEM-MAP.md` |
| Speaker to model, voices, lips | `docs/repository-intelligence/CHARACTER-REGISTRY.md`, `Ep2Mouth.CAST` in `src/episode2/actors/ep2_mouth.gd:15` |
| Route rows for this area | `.claude/ROUTING.md` rows at lines 28, 29, 52, 53 (heist film, gold coat, mounted chase, station). Search with `python3 scripts/find-route.py chase station coat` |
| Continuity questions to answer before building | `.claude/skills/ep2-continuity/SKILL.md` |
| Latest state of the chase, coat and station | `STATUS.md`, top seven 2027-01-02 entries |

## 1. The auction road room (owns the hall exit, the hitching rail, mounting and the chase)

`src/episode2/chamber/auction_road.gd` (class `AuctionRoadChamber`, 2,356 lines)

| Lines | What it does | Why this build cares |
|---|---|---|
| 48-74 (constants block) | `ARRIVE_S` 345 (gate), `PORCH_S`, `DISMOUNT_S`, `CHASE_END_S` 75, `CHASE_LEAD` 7, `CHASE_RIDE_SPEED` 10.5, `REMOUNT_REACH` 3.2, `MOUNTED_EYE` | Speeds and distances the two new riders must match |
| 147-165 | `GATE_GUARDS`, `DOOR_GUARD`, gate talk constants | Hammer's men who may still stand at the gate when Rich and Utah ride in |
| 199-205 | `_elite`, `HEARTS`, `_health`, `chase_hits`, `_chase_done`, `_chase_t` | Chase state |
| 288-295 | `at(s, d)`, `road_s(p)` | Road coordinates: use these to lay the two riders' way in down the road |
| 274-279 | `to_house`, `from_house` | Room space to hall space and back |
| 1280-1281 | `hammer_men()` | Gang men outside still standing |
| 1286-1297 | `_on_heist_film_finished()` | Film ends, the hall is staged, `_ready_gang` starts |
| 1339-1350 | `_on_heist_film_done()` | He stands before the block: the earliest point Rich and Utah can start riding in |
| 1354-1356 | `chase_open()` | The gang has left: true when the ride may start |
| 1360-1370 | `_ready_gang(budget_ms)` | Builds `EliteRide` a slice at a time: build the two new riders the same way, out of sight |
| 1374-1392 | `_remount()` | He mounts: objective "After Jack Hammer!", music, hearts, `_elite.begin()` |
| 1396-1410 | `_chase_shot(muzzle, on_him)` | Gang rounds on him; coat takes a twentieth of a heart |
| 1430-1460 | `_ride_after_gang(delta)` | His horse steers itself along the gang's track |
| 1469-1471 | `_can_remount()` | Gate for the "Mount up [E]" prompt: the talk must come before this opens |
| 1475-1487 | `_tick_chase(delta)` | Advances `_elite`, ends the episode at the train (`_resolve({... "end_session": true ...})`) |
| 1732-1751 | `_build_horse()` | Lil Blunt's road horse: model load, gait install, `Ep2HorseCoat.apply`, `Ep2HorseTack.put_on` (the recipe for a new horse) |
| 1758-1845 | `_on_setup()` | Room start and Continue: anything that must survive a reload is restored here |
| 1892-1905 | `start_rig()` | E pressed: calls `_remount()` when `_can_remount()` |
| 1992-2091 | `_tick(delta)` | Main loop; chase and coat handover are ticked at 2077-2078; the "Mount up [E]" prompt at 2085 |
| 2114-2137 | `hitch_way()`, `post_spots()` | Walk to the rail; room the new horses must not block |
| 2161-2185 | `_tick_horse(delta)` | His horse at the rail |
| 2189-2221 | `_collide(p)` | What a ridden horse may not pass through |
| 2230-2242 | `_caption(text, seconds)` | Caption line for a line with no recording yet |
| 2301-2335 | `_on_player_shot()` | His shots on this road. Hammer's mounted riders are NOT in it: "your own shots still pass through the riders" (STATUS). This build must add them |

## 2. The hall (doors, rail, tied horses, Renegade)

`src/episode2/chamber/ep2_auction_house.gd` (class `Ep2AuctionHouse`, hall space: front wall at `Z0` 2.0, back at `Z1` 32, width `W` 22)

| Lines | What |
|---|---|
| 14-22 | `W`, `Z0`, `Z1`, `DOOR_W`, `SIDE_DOOR_Z` 26, `BACK_DOOR_X` 9.2: the three ways out (front, side, back) |
| 41-42 | `RENEGADE_MARK`, `HITCH` (-6.5, 0, -15): the hitching rail, short of the porch |
| 66 | `TIED_COATS := ["white", "black"]`: two tied horses already at the rail, one of them black |
| 650-672 | Rail and the two tied horses (`Ep2HorseCoat.apply` per horse) |
| 1011-1012 | `inside(p)`: true inside the hall |
| 1075-1091 | `shot()` |
| 1463-1571 | `tick()` |
| 1575-1580 | `build_station_now()` |
| 1617-1620 | `film_done()` |

## 3. The heist aftermath and the gang's getaway (what Rich and Utah arrive too late for)

| File | Lines | What |
|---|---|---|
| `src/episode2/chamber/ep2_heist_aftermath.gd` | 51-88 `stage()`, 235-256 `_board_gang()`, 260-265 `release()`, 282-317 `facts()` | Hall after the robbery, gang boarding, the facts other rooms read. `RIDE_LINE` "JACK HAMMER: Ride!" at line 26 |
| `src/episode2/chamber/ep2_heist_getaway.gd` | 16-30 constants (`STATION`, `AT_TRAIN`, `CHASE_NEAR`/`FAR`, `CHASE_FAST`/`SLOW`, `OPEN_AT`), 162-175 `in_chase_lane()`, `at_train()`, 335-341 `release()`, 354-386 `tick()`, 389-397 `_ready_to_go()`, 400-440 `_drive()` | The two royal carriages (Jack Hammer aboard) drive to the train; their pace stretches or closes with Lil Blunt's distance (`_drive` 403-405) |
| `src/episode2/chamber/ep2_train_station.gd` | whole file (1,110 lines); spec `design/ep2/station/STATION_CEMETERY.md` | GoldMine Station, the carriage road and the cemetery on it. Read only if the ride's end changes |

## 4. The gold coat (the thing Rich and Utah notice)

| File | Lines | What |
|---|---|---|
| `src/episode2/chamber/ep2_coat_handover.gd` | 10 `LINES`, 73-124 `step()`, 128-135 `_hold_horse()`, 242-256 `_talk()`/`_say()`, 376-383 `_finish()` | Renegade hands the coat over after the film. The horse will not go until he has it |
| `src/episode2/actors/ep2_gold_coat.gd` | 74-76 `on_body()`, 130-138 `on_hand()` (rein hand sleeve), 145-162 `cloth()` | What the coat looks like on him; `Ep2GoldCoat.worn` |
| `src/episode2/chamber/ep2_armory_state.gd` | 131 `var gold_coat`, 139 `var horse_coat`, 451-454 `put_on_gold_coat()`, 695-698 save dict, 773 load | The saved fact. A new saved fact (for example "Rich and Utah have joined") follows the same four places |

## 5. Hammer's mounted gang in the chase (who Rich and Utah shoot)

`src/episode2/chamber/ep2_elite_ride.gd` (595 lines), a child of the hall, in hall space

| Lines | What |
|---|---|
| 7-8 `MEN`, `LANES` (2.2, -2.4, 4.1) | Three elite riders (two Tommy men, one Borchardt) |
| 17-21 `CREW` | BlackSuit (lane 6.1), RiverRider (-8.8, rejoin), RiverVeteran (-7.2, pass) |
| 30-42 | `MEET_AT`, `PASS_AT`, `QUIET` (cemetery 158-184 m: no shots), `LAST_SHOT` 206, `BURST` 9, `SHOT_GAPS` |
| 48-51 | `signal struck`, `signal missed`, `hold_fire` |
| 69-73 `prepare()`, 76-123 `_build_all()` | Built a slice at a time (`Ep2Slice`) |
| 127-170 `_mount(model_name, coat, i)` | **The recipe to put a man on a saddled horse**: horse.glb, `Ep2HorseCoat.apply`, `Ep2HorseTack.put_on`, gait, `Ep2TownFolk.setup`, `Seat.seat_on`, `Ep2RanchPose.install_ride`. Reuse it for Rich and Utah |
| 200-205 `begin()` | Starts the ride |
| 236-239 `_point(s, lane)` | A point on the track at `s`, `lane` metres aside |
| 242-269 `advance()` | Per-frame riders; `player_s` from `track.get_closest_offset` |
| 272-320 `_ride_crew()`, 323-326 `_retire()` | The crew's beats |
| 330-346 `_room(s, lane, wide)` | Keeps riders off the carriages, the cemetery sign and the kerbs. New lanes must go through it |
| 368-397 `_tick_shots()`, 400-421 `_next_shooter()`, 424-448 `_fire()`, 452-460 `_blocked()` | Who fires when; a carriage between stops the round |
| 496-550 `_dress()` | Rider clothing fixes (seated legs) |

`src/episode2/chamber/ep2_gang_wagon.gd` (193 lines): the gang wagon on the range. `src/episode2/actors/ep2_hammer_loadout.gd`: `long_gun_in_hand(id)`, `wear_coat()`.

## 6. Riders, horses and guns in the saddle (building blocks)

| File | Lines | What |
|---|---|---|
| `src/episode2/actors/ep2_rider_seat.gd` | 5-12 constants, 24-39 `seat_on(who, mount)` | Seats a man on a horse. Mixamo rigs work directly (`Ep2ContactRig.of(who)`), so Rich and Utah's rigs need no name map |
| `src/episode2/actors/ep2_ride_gun.gd` | 23-35 `give(who, id, names, own)`; vars `target`, `want`, `kick` | Long gun in the right hand on a saddle: carried upright, levelled at `target`, kicked by the shot |
| `src/episode2/actors/ep2_horse_gait.gd` | `install()`, `drive()` | Walk, canter, gallop from ground speed |
| `src/episode2/actors/ep2_horse_tack.gd` | 5-14 constants, `put_on()`, `NOT_COAT` meta on tack | Saddle, bridle, reins; tack is never recoloured |
| `src/episode2/art/ep2_horse_coat.gd` | 4-9 `COATS` (brown, white, black, palomino), 12-27 `_SHADER`, 42-87 `apply()`, 91-101 `wear_his()` | **Horse colours.** Whole-body recolour only: no markings and no hooves yet. The new light-brown coat, the white on the snout and the golden hooves start here |
| `src/episode2/assets/town/horse.glb` | one skinned mesh `Mesh_0.001`, one material `RETOPO_MAT`, one texture `retopo_albedo`; 19 joints including `head` and the four hoof joints `FL_ho`, `FR_ho`, `HL_ho`, `HR_ho`; clips `horse_graze`, `horse_stand`, `horse_walk` | Every horse in Episode 2 is this model. Hoof and head joints give a mask for gold hooves and a white snout without a new model |
| `src/episode2/chamber/ep2_stable_yard.gd`, `.claude/skills/ep2-horse-color-choice/SKILL.md` | Dude's stable coats (`YARD_ORDER` in ep2_horse_coat.gd:10) | Where the existing coats are seen, to prove the new light brown is new |

## 7. Rich and Utah themselves

| File | Lines | What |
|---|---|---|
| `src/episode2/ep2_extras.gd` | 19-20 `RICH`, `UTAH` | Models in the streamed pack: `src/episode2/extras/folk/rich_armory2.glb`, `utah_armory2.glb` (Mixamo rigs, 69 joints, lip bones; clips Idle, Walk, Talk, Greet, Point, HandOver, CigarPuff and more) |
| `src/episode2/chamber/gold_town.gd` | 176-180 `RICH_MODEL`, `UTAH_MODEL`, `UTAH_HEIGHT` 1.74, `RICH2_HEIGHT` 1.80; 1075 and 1088 `setup()` calls | Heights and tints to keep them the same men |
| `src/episode2/chamber/river_cover.gd` | 1297-1314 `_build_utah()`, 1316-1333 `_build_rich()`, 1336-1345 `_arm_on_dock()` | Where they were last built and armed (the day-88 dock) |
| `src/episode2/chamber/ep2_dock_fight.gd` | 5-28 constants (`KILLS` 3, `RANGE`, `HIT`, `LEVER_S`, `BURST`), 49-58 `arm()` (Rich: Winchester, Utah: golden Tommy), 196-253 `_fire_turn()`/`_shoot()`, 257-284 `_land()`, 314-329 `_pick()` | **How they already fight**: own guns, own timing, a cap on what they drop so the player still has to win it. Reuse the cap and the picking, not the dock posture |
| `src/episode2/actors/ep2_dock_gunner.gd` | 9-13 `TOMMY_MODEL` (golden Tommy), scale, grip, muzzle | Utah's golden Thompson prop |
| `src/episode2/actors/ep2_mouth.gd` | 15 `CAST` has "rich", "utah" | Lips already wired for both |

## 8. Shooting riders off horses (exists on the lake trail, not on this road)

`src/episode2/chamber/lake_trail.gd`: 825-851 `_spawn_rider()`, 854-911 `_make_rider()`, 1128-1142 `_seat_rider()`, 1157-1177 `_begin_rider_fall()`, 1183-1233 `_tick_rider_fall()`, 2213-2239 `_drop_bandit()` (a player hit throws the rider). The pattern to copy for the chase: leave the seat, fall with the horse's speed, lie where he lands, the horse runs on.

## 9. Spoken lines

| File | What |
|---|---|
| `assets/town-audio.json` | `voices` has `rich`, `utah`, `lil_blunt`; `lines` (572 entries, `{id, speaker, text, voice_settings}`); `lines_pending_rerecord` for lines with no take yet |
| `src/episode2/audio/town_voice_bank.gd` | Take ids to files |
| `src/episode2/audio/ep2_speech.gd` | 16-20 `line_id()`, 29-34 `voiced()`, 37-50 `play_3d()`, 54-63 `pace()`/`read_seconds()` |
| `src/episode2/audio/ep2_lip_tracks.gd` (written by `tools/ep2_lips/tracks.py`) | Mouth movement per take |
| `src/episode2/extras/audio/town/` | Where recorded takes go (streamed pack) |

## 10. Checks and pictures

| What | Where |
|---|---|
| Chase test (`-- capture` under xvfb saves `.farm/chase/ride*.jpg`, `close*.jpg`) | `tests/ep2_hammer_chase_variety_test.gd` / `.tscn` |
| Heist film and coat tests | `tests/ep2_heist_film_test.tscn`, `tests/ep2_gold_coat_test.tscn`, `tests/ep2_gold_coat_bullets_test.tscn`, `tests/ep2_auction_ride_through_test.tscn` |
| Run one gate as CI runs it | `python3 scripts/ci/gates.py run --only <test name>`; CI list in `.github/workflows/export-game.yml` (chase at line 801) |
| Pictures on a real renderer | `docs/repository-intelligence/VERIFICATION.md`, `tools/ep2_shots/` |
| Freeze and load rules before `ship.py ready` | `.claude/skills/ep2-freeze-prevention/SKILL.md`, `python3 tools/freeze_sweep/script_order.py --check` |
| Pack room (both packs under 199,229,440 bytes) | CLAUDE.md SPACE RULE; `python3 tools/ep2_forge/lossy_textures.py --check` |
| Failed ambitious targets | `IMPOSSIBLE.md` (repo root) |

## 11. Skills named in the request

`harness-audit`, `be-ambitious`, `be-delusional` and `be-superintelligent` are already in the repo at `.claude/skills/<name>/SKILL.md`, and they match the linked versions on `DannyMac180/skills` main as of 2027-01-02. Routes: `.claude/ROUTING.md` rows 45, 66 and 128.
