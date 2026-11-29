# Lift -> forest -> quad -> road / horses reliability pass (2026-11-29)

Prompt: `prompts/PROMPT_EPISODE2_LIFT_FOREST_ROAD_RELIABILITY_2026-11-29.md`. Branch `fix/ep2-lift-forest-road-1129`.
Gate: `tests/ep2_lift_forest_road_test.tscn` (in CI). Runpod gate pod used for import + gates (RTX 2000 Ada Secure, $0.24/h).

## Ownership and root causes (inspected before any code)

| # | Founder item | Owner (file) | Root cause found |
|---|---|---|---|
| 1 | Shrub floats while the lift rises | `mine_lift.gd` `_surface_outside()` builds `SurfaceWoods` with `woods_quad.gd build_surface_vista()` | The vista's floor starts at wood z 4 (outside the mouth) but the forest slices were built in full. `_forest_blocked()` kept only **trees** out of the mine-mouth box; ferns, snags and rocks still landed at wood z -16..4 - in the wood they sit buried in the adit's rock hill, in the lift they hung at y 15 over the open shaft. |
| 2 | Light into the forest is strange / sliding | `mine_lift.gd` `_surface_light()` | One frame at `cage_y >= TOP_Y - 0.5` swapped the whole Environment (exposure 1.55 -> 1.05, ambient, fog, sky background), the sun (pitch -38 -> golden -14/160) and the gun's exposure. |
| 3 | Walks through rocks / logs; quad drives through a log | `woods_quad.gd` `_build_forest_chunk()`, `_collide()` | Rocks and fallen snags had **no collision** (only trunk circles). Snags (6 m along local X, scaled to 10.8 m) were placed by their *centre* > 4 m from the raw trail control points, so one could lie across the 4.6 m logging road. |
| 4 | Shrub rustle; bears too dumb | `woods_quad.gd` (noise events), `ep2_bear_brain.gd` | No undergrowth sound or noise at all. Sight filled the meter to "!" anywhere inside a 110 deg cone and 24 m - a glimpse from the side locked on. No smell. |
| 5 | Return to the forest after the quad; road disappears; any horse | `gold_town.gd _collide()`, `world_routes.gd`, `lake_trail.gd adopt_departure()`, `ep2_stable_yard.gd` | The town clamped him to z >= 1202 (the ranch) on the first visit while the woods hand-over is at z < 1150: no walk back until after the trail. The town room never drew the parked wood, so the road north of Dude's simply ended. After paying (GEARED) choosing another horse was refused. |
| 6 | Mount snaps the horse ~180 deg | `lake_trail.gd` setup | The trail started the horse along the road's first segment (`_place_at_distance(0)`: ~132 deg) while the rail horse faces the yard (-90 deg): a ~140-180 deg spin the moment the trail took over. In the departure area the horse also snapped to the stick direction each frame. |
| 7 | Music crossfade | `interlude_base.gd _apply_music()`, `woods_quad.gd _mount()` | Both used `AudioManager.play_room_music` -> `play_playlist`, which drops the old song in 0.45 s (`_duck_out_music`) and fades the new one up: a cut. Town / trail / lake already used the equal-power `crossfade_music`. |

## Architecture (fitted to what exists - no file moves)

Moving scripts would break `res://` paths, `.import`/`.uid` files, the class cache, `ep2_extras.pck` streaming and CI's pinned test names,
so new pieces sit next to their owners:

- **Routing**: `Ep2WorldRoutes` (already the one router for room boundaries and revisits) gains the town -> wood line on the first
  visit, the GEARED-but-not-departed continuing-story rule, and section music on revisits. No parallel router.
- **State**: room state stays where the save already keeps it (`section.*`, `world_routes.rooms`); no second store.
- **Separation**: `Ep2GroundObstacles` (collision only - bullets and bear sight lines keep their trunk test), `Ep2BearBrain` senses
  (sight / hearing / smell decide awareness; movement and combat untouched), `Ep2SectionMusic` (the one section-music rule),
  `Ep2WoodsHorizon` (drawing the parked wood from another room; draw-only, walking in is the real woods room), mount heading in the trail.

## The fixes

1. **Hill rule** in `_forest_blocked()`: nothing is planted inside the adit's rock hill (|x| < 9.2, z -14..2.6) - in both the wood and
   the vista, so the two stay placement-identical (the existing `transition_feedback_test` pin) and nothing in the wood changes on screen.
2. **Blend** over the last 7 m of the climb: every environment number eased, both suns cross-faded at their own fixed angles (energy and
   shadow opacity), the gun's exposure eased; at the top it is exactly the wood's Environment.
3. `Ep2GroundObstacles`: snags are capsules, rocks circles, each with a measured top. Solid below the top + 0.32 m step, passable above
   it, standable on it (`ground_at` feeds `_update_vertical`). A snag or rock whose real footprint would reach the road (or sneak trail)
   is not placed. Bears and Inferno walk round them too.
4. Ferns are registered in a 4 m grid; passing through one plays `ep2_fern_rustle_01/02` (CPU-synthesised, 17 KB,
   `tools/ep2_audio/synth_fern_rustle.py`) louder with speed, shakes the fern, and is a noise event (6 m walking -> 17 m running, x the
   bear's ears). Sight: only a clear look (inside half his sight, >= 7 m, within 32 deg of his gaze, or within 3 m) can fill the meter
   to "!"; otherwise it stops at 0.72 ("?"), he turns and investigates. Smell: a slow downwind scent meter (7 m x nose; Sniffer 1.8,
   Mumbles 1.3) that gives a place to check, never a lock.
5. The town opens its north edge to the woods line once the wood is kept and draws the wood (`Ep2WoodsHorizon`, its own floor kept);
   on mounting the trail takes over that copy as before. GEARED + no trail yet counts as an unfinished story on a revisit, so the
   departure is still there. Another horse can be chosen after paying until he mounts.
6. The trail starts with `mount_yaw()` (the rail horse's nose), turns at `HORSE_TURN_RATE` 2.6 rad/s and walks the way she faces.
7. `Ep2SectionMusic.enter()` (equal-power crossfade, 6 s; Deep Mining 3 5 s), used by the lift, the quad mount and the woods / lift on
   a revisit (the wood on foot gets the lift's song, as on the first sneak). The same song is never restarted.

## Known risks / follow-ups
- Logs and rocks block Lil Blunt and the walking cast; the bears' sight lines still ignore them (by design: knee-high stones should not hide him).
- The town's woods horizon is draw-only copies of the wood's forest slices (shared meshes, 240 m draw distance).
- Crouch does not exist, so rustle intensity is walk vs run only.

## Captures (gl_compatibility on the gate pod, `tools/ep2_shots/lift_forest_road_shot.tscn`)
`before_master.jpg` (master e5a19f0b) vs `after_fix.jpg`, same cameras. Rows 1-2 left: looking up the shaft at cage 6 / 9 / 11.5 / 13 /
14.3 / 15 m; then looking out at the mouth at the same heights; last row: the solid snag beside the quad road, the road itself, and Dude's
horse from the side at the ride's first frame and half a second later.
- Before: a fern hangs in the shaft from 13 m up (row 1 frame 4, row 3 frames 2-4). After: none.
- After: the mouth brightens step by step from 11.5 m to the top (it used to change in one frame at 14.5 m); below the blend the frames match master.
- After: the horse keeps the rail horse's heading at t0 and t1 (no turn while he sits still).
