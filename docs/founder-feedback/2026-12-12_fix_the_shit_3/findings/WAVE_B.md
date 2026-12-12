# FIX THE SHIT 3, Wave B: the repeats (H13, H10, H2)

Not founder-verified. Boards: `docs/captures/fix-the-shit-3/h13/`.

## H13: "some of hammers men on top of the ridge need to have winchesters. i stated this before so if it didnt ship make sure!!!"
**What was live:** G10 (12-09, LIVE in build 2026-12-09-0bcece1) did put six men on the ridge top, Sharps and Winchester in turn
(`Ep2HammerLoadout.RIDGE`). Captured on the real session path (`tools/ep2_shots/fts3_capture.gd mode=h13`): all six stand there,
three with the rifleman's baked lever rifle.

**Why he does not get Winchesters (found by playing it, not by reading):** an idle run on the ridge, logged every 10 s
(`tests/ep2_ridge_winchesters_test`): through the whole run only ridge:0 (a Sharps man) ever fired. The Winchester man 63-69 m away
(inside his 75 m reach) and a Sharps man 6-12 m from Lil Blunt stayed in "watch" for 150 s. `_step_watchers` gives the "guns on him
at once" slot (`shooters_at_once`, 1 at the first gate) to the first ready man in list order, and ridge:0 was always ready first when
the shared gap ran out. So the Winchester men were there but never shot at him.

**Also:** the Winchester they held is the stick baked into `hammer_rifleman.glb`: thin, dark, short, reads as a pistol through the scope.

**Fix:**
- `river_cover.gd` `_step_watchers`: the man who has waited longest with a round ready takes the next turn (`wait`, `next_up`); the
  G10 "one gun at a time early, more by gate" cap is unchanged.
- `ep2_hammer_loadout.gd` `arm_long_gun`: a Winchester man holds the real 1886 (`assets/winchester_1886.glb`, main pack) on the baked
  rifle's line, butt on the butt plate, as the Sharps men hold the Sharps; the baked stick is cut out of both poses. A dead man drops it.
- `river_cover.gd` `_tick`: a ridge built before the streamed rifleman mounted gets its men on the next step.

**Honest note on the look:** at low ready, seen from 22 m, the 1886 is still a thin line on screen (board). The difference he will
feel is that they now shoot at him.

**Gate:** `tests/ep2_ridge_winchesters_test` (8 checks, pinned). Mutation-checked: list-order turns (2 FAIL), the baked stick
(3 FAIL), no late spawn (1 FAIL). The other ridge gates stay green (day88_range, newshit_p3, hammer_pursuit, river_cover,
no_forced_swap, lake_auction_road, lake_exits: 472 checks).

## H10: "Rich is still spastic the way he holds the rifle" (4th+ time)
**Where Rich holds a rifle:** only the Armory Sharps lesson (the case -> his hands -> the talk -> back in the case) and, if Lil Blunt
shoots him, his retaliation draw (`Ep2ProtectedRetaliation`). The dock, the Shipment carry: no rifle.

**Measured (every drawn frame of the lesson, `tools/ep2_shots/sharps_lesson_frames.tscn`, now also logging the left hand on the
fore-end and both elbows):** 1121 frames with the Sharps in his hand. Right hand on the grip within 1.8 cm, the rifle never more than
3.9 deg a frame: inside the bar. But his **left hand slid 3-5 cm off the fore-end and back** at every clip change while he held it -
the start of the talk (inspect), "reach" and "counter" - 0.7 s each, 60 frames over 2 cm, worst 5.2 cm. A support hand that drifts
off the gun and snaps back on at every gesture is the spastic look.

**Cause:** `Ep2SharpsCase` handed both arms to the animation clips for the whole talk (`_arms(0, ..., 0, ...)`); each clip's left hand
meets the fore-end only once that clip has settled, so every crossfade blended two hands that both miss it.

**Fix:** `ep2_sharps_case.gd`: the left arm is solved onto the fore-end of the rifle in his hand at full weight from the moment the rifle
reaches his chest (where it already was full) through the talk, until he lets go at the put-back; it then eases off as the rifle goes
down into the case, as before. No weight ever jumps. `ep2_arm_ik.gd` `follow_bone`: the left hand aims at the rifle on his right hand bone
as it stands at solve time - aimed at the rifle as it stood before the clip moved it, the hand trailed it by a frame (0.5-2 cm of tremble
whenever the rifle moved, measured on the first try). The right arm and the clips are untouched.

**After:** left hand worst **0.7 cm** (was 5.2), 0 frames over 2 cm (was 60); right hand 1.8 cm, rifle 3.9 deg/frame (unchanged); worst
arm step 6.6 deg/frame (ceiling 20); elbows never more than 4.7 deg a frame. Board: `docs/captures/fix-the-shit-3/h10/h10_board.jpg`
(the left hand's distance from the fore-end on every held frame, master vs fix). Noted, not changed (he did not ask): his right elbow is
nearly straight (175 deg) while he holds it at the counter - that is the clip's pose.

Not re-measured this round: the retaliation draw (0.65 s, only if he shoots Rich).

**Gate:** `tests/ep2_rich_rifle_hold_test` (7 checks, pinned, `--fixed-fps 30`). Mutation (master's `ep2_sharps_case.gd`): 2 FAIL
(5.2 cm, 69 frames over 2 cm). Sweep at 30 fps: rich_everywhere, rich_jitter, rich_grip (253 checks), armory_guns, armory_chain,
armory_real_weapons, personal_armory, armory_two_story, spatial_fit: all pass.

## H2: "the path to the forest where Lil Blunt came from with Inferno must still be accessible and visible after Lil Blunt mounts"
**What the code did:** the wood (its forest and the quad road) is drawn on the town's horizon, and on the horizon of the trail he rides
after mounting, only while the woods room itself is held in the world (`Ep2WorldRoutes.rooms`). On a straight run it is: he rode out of
it. But entered any other way - Continue from a save, or the `?playtest=dude` preset made because his laptop crashed before Dude's -
there was no woods room at all.

**Measured on the real session path (dude preset):** no wood in the world, nothing on the horizon on foot or in the saddle (his image h2),
and riding the quad road north from Dude's stopped dead at the wood's line (z -80): the road led nowhere.

**Fix:**
- `ep2_session_root.gd` `_drive_world_woods`: whenever the town, or the trail carrying its streets, has no wood in the world, the session
  builds one in the background (its own off-screen world, a few ms a frame, only while the story's own background build is idle; never the
  story's build slot), parks it as a revisit, and draws it on the horizon (`open_woods_return` / `Ep2WoodsHorizon.adopt`).
- `woods_quad.gd` `world_backdrop` / `world_backdrop_ready`: that wood is the one he walked out of - no Inferno shown, no opening scene,
  no ambience until he is in it - and it leaves out its own copy of the town (4.4 s of build in four steps, measured, which would have
  been a stall in the street he stands in). Its largest remaining step is the player body build every room's background build has
  (~260 ms on the pod).

- **And on every run, straight runs too:** the wood's south edge is at z ~960, 270 m from Dude's rail, and the woods room culls its trunk
  and crown slices past 240 m (inside the wood the fog has swallowed them by then). So from Dude's the wood was never drawn: flat desert.
  `ep2_woods_horizon.gd`: in the town's and the trail's copies, the trunk and crown slices of the edge that faces the town (slices 12-16,
  their far end south of z 760, ~560 trees) draw at any distance and the fog fades them; the deep wood stays culled. Chosen by slice name,
  because a MultiMesh's bounds are empty in a headless run.

**Not changed:** a straight run (the wood he rode out of is used, as before). Looking south from INSIDE this rebuilt wood, its own copy of
the town is not there (the real town takes over at the wood's line); on a straight run it is.

**Gate:** `tests/ep2_one_world_forest_test` (10 checks, pinned): the wood in the world and on the horizon in town, still there in the saddle
at the same place with its town-facing edge not culled, a ride from Dude's rail up the quad road into the wood within 60 s as a revisit (no Inferno, still mounted), and back
out onto the trail. Mutations: no background wood 5 FAIL; the edge culled as before 1 FAIL. Sweep: 34 town / trail / woods / lake gates on the pod, all pass.

---

# Wave C (started)

## H7: "Remove thios from the rifle as it doesnt make sense" (image h4)
**What it is:** the scoped Sharps (`src/episode2/extras/armory/sharps_scoped.glb`, used by every first-person view, Rich's case, the
racks and the ridge Sharps men) still carried the base and lowered leaf of the original rifle's ladder rear sight on the barrel, just
ahead of the scope: 0.10-0.20 m along the barrel, standing up to 20 mm above the barrel's top line. `build_scoped_sharps.py` had cut away
only what stood above 0.027 m; the rest survived. (The scope in the shipped file is not the one that script builds, so that script was not
re-run: it would have changed the scope.)

**Fix:** `tools/ep2_forge/strip_sharps_ladder.py` presses the 176 vertices of that stretch that stood above the barrel's own top line
(measured across its width from the clean barrel either side) down onto it. Deleting the faces instead left spikes and a gap (tried,
rendered): the scan's sight shares vertices with the barrel. Only those POSITION values changed; the scope, its mounts, the materials and
the rest of the rifle are byte-identical. Board: `docs/captures/fix-the-shit-3/h7/h7_model_before_after.jpg` (model close-up).
The sight's lower side block remains on the barrel's side, below its top line (it reads as a band from the side).

**Gate:** `tests/ep2_sharps_no_stray_sight_test` (5 checks, pinned): nothing ahead of the scope over 1 mm above the barrel's line (was
20 mm), the scope tube and mounts at their old bounds, the rifle body otherwise the same. The scope is untouched, so the scope zoom's
line-up (`ep2_weapon_consistency_test`) is unaffected.

## H12: "the fight at the ridge is to cyclic. It needs to persist throughout. Its too easy for them to only occur at the checkpoints"
**Measured (the same scripted shooter, his Remington, the ridge fire on, through the real session):** on master, from the launch to the
dock, 123 of 180 seconds had nothing after him or the Shipment; the longest quiet stretch was 59 s. The fight came only as each gate's
wave, then nothing until the next overlook.

**Fix (`river_cover.gd`):** a pressure director (`_tick_director`) for the whole run. Whenever fewer than 2 things have been after him or
the Shipment for 1 s, it sends more: bears off the bank 60 m ahead of the crate (they have to swim in) and every third an archer bear on
the far bank. They harass (`harass`): a gate still clears on its own wave, so the run always moves on, but a bear that reaches the crate
still holds and tips it. At most 3 of the director's at once; their dead are let go once out of sight (a run sends ~100, every body in the
list is stepped every frame). Utah's rounds at each overlook now also cover the gun in his hands (since H6 he may hold any), with room for
the director's bears. Checkpoints are unchanged (retries only). Not done: replacing shot ridge watchers, rafts arriving mid-stretch.

**After:** 7 of 207 seconds quiet, the longest 1 s; the scripted shooter still reaches the dock (0 tipped, 0 down, 238 shots, 108 sent by
the director); the idle player loses the Shipment in 72 s. Board: `docs/captures/fix-the-shit-3/h12/h12_board.jpg` (per second, master vs
fix), series `ridge_threats_before_after.csv`.

**Gate:** `tests/ep2_ridge_persists_test` (6 checks, pinned): the scripted shooter wins; never more than 8 s quiet in a row, nor in any
60 s window; the director sends between the waves; its dead do not pile up; the idle player loses. Mutation (no director): 2 FAIL.
`ep2_river_cover_test` moved to the new intent: its scripted player shoots the director's bears as they come and its counts are the
waves' own (104 checks, all pass). day88_range, newshit_p3, hammer_pursuit, ridge_winchesters, no_forced_swap, lake_exits,
lake_auction_road, wildlife_combat, vicious_bears: all pass.
