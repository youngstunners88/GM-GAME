---
name: ep2-auction-road-f9
description: FIX THE SHIT F9 - the road to the auction grounds. "The trees half appear" near the grounds (image6), "the player is actually going through mountains to get there" (tunnel if the mountain is fixed, fix it if it is misplaced - the founder's own rule), and "the road to the auction ground is a complete fuck up". Use for any work on auction_road.gd, the trail fork, the landmark oaks (auction_oak.gd), the trail's copied lake (preview_lake) or a tunnel/re-route on that road. It carries the measuring tools, the traps they hit, and the done-gate.
argument-hint: "measure | ride | decide | fix-trees | fix-road | gate | proof"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# F9: the road to the auction grounds

Sources: `docs/founder-feedback/2026-12-06_fix_the_shit/FIX_THE_SHIT_1.md` (his words, the image6 paragraph),
`images/image6.png`, `prompts/PROMPT_FIX_THE_SHIT_2026-12-06.md` §F9, the measurements in
`docs/founder-feedback/2026-12-06_fix_the_shit/f9_findings/` (2026-12-09), and the session prompt
`prompts/PROMPT_F9_AUCTION_ROAD_2026-12-09.md`.

## The founder's decision rule (do not re-ask it)

> "If the mountain stays fixed then we can make it a tunnel through the mountain, but if the mountain is misplaced then fix this."

So F9 is not blocked on a question. Find the mountain he rides through, then:
- **fixed** = a landform that belongs where it stands (a hill of the lake's heightfield, a ridge the map draws) -> **tunnel**;
- **misplaced** = a mesh that should not stand there (scatter or a copied room on the road, a backdrop clipping the way) -> **move it / re-route**.

If `founder_questions_2026-12-07.md` gets an answer ("tunnel" / "re-route"), his answer wins over the rule.

## The world on this road (how it is actually built)

- The session rides Logan's Lake (after Day 88, `Ep2Playtest.AUCTION`) -> the **lake trail** (`lake_trail.gd`) -> the
  **fork** at `Ep2LakeRoad.FORK_S = 172` -> the **auction road room** (`auction_road.gd`), s = 0 at the fork, along
  `ROAD_YAW = FORK_YAW = PI/4`, gate at `ARRIVE_S = 345`, porch `PORCH_S = 395`, roam `CORRIDOR = 24` m either side.
- On the fork hand-over, `world_routes.gd` calls `road.adopt_trail(trail)`: the trail's whole `_visuals` (its desert,
  scatter, `Mesas`, the departure town, AND **`ActualLogansLake`** - the full copy of the lake that
  `LakeTrailChamber.preview_lake` makes one root per frame, hills included) stand in the road's world at `trail_xform()`.
- The lake -> road hand-over (`adopt_lake`, `LAKE_*`, `Ep2LakeLandform.ROAD_*`, `ROAD_CUT_ON := false`) is **dead code
  since New Fixes C7**: `LogansLakeChamber._on_road_start()` returns `false`. Do not fix that route; do not delete it
  without checking `tests/ep2_lake_auction_road_test.gd`.
- The oaks: `src/episode2/extras/auction/oak/auction_oak.gd` (streamed), placed by `Ep2AuctionHouse._oaks()` (`OAKS`).
  Near wood/crown `visibility_range_end = LOD_FAR (60)`, far post + "a few big cards" `visibility_range_begin = 60`,
  margins 4 m, **fade mode DISABLED** (the default). The far crown reads as a flat floating disc from 70-300 m
  (`f9_findings/ride_045.jpg`).

## What 2026-12-09 measured (static build, not the founder's session)

| Check | Result |
|---|---|
| Any mesh over the road strip on the live (trail) route | 2: the fork signpost board overhangs the road edge by ~1.1 m (s 7); the claim wagon across the road (s 128-132, by design?) |
| Mounted eye inside any mesh box on the road | only the claim wagon (4 m) |
| Landforms near the road | none: `Mesas` 1.1-1.9 km left; the copied lake's `ShoreAndMountain` 291 m right |
| Trail ridden before the fork | buried under the copied lake's ground for 32 m (0.2-0.77 m) near the lake end |
| LOD hand-overs with no fade, in view of the road | 10 scenery nodes (both oaks' 4 parts, the banjo and bass) + 70 actors |
| Ride capture (trail + road, every 10 m) | no INSIDE frame; crowns 0.29-0.44 filled; pops at the 60 m hand-over (0.44 -> 0.97) |

**The mountain was NOT reproduced by the assembled rooms.** The next step is the real session (below). Candidates:
(1) cross-country: he left the road (24 m corridor) or cut a corner off the trail through the copied lake's hills;
(2) a room lent in the founder's run but not in the harness (the ridge / river_cover visuals after Day 88, the region map warp);
(3) the build he played differs (check the BUILD tag in his screenshots against `git log`);
(4) he means the mesas and the lake's hills the road points at as "riding through mountains" - then the fix is scenery
placement, not a tunnel.

## Tools (all new 2026-12-09)

```bash
# 1. Every mesh footprint in the ROAD frame (s along, d right, heights) + LOD nodes + the trail ridden before the fork
xvfb-run -a -s "-screen 0 640x360x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
  --path . res://tools/ep2_shots/auction_road_obstacles.tscn -- route=trail out=.farm/f9/obstacles.json
# 2. Measure + draw it (top-down PNG, F9_AUDIT.md; --gate exits 1 on the live route's faults)
python3 tools/ep2_map/f9_road_audit.py .farm/f9/obstacles.json --out .farm/f9 --route trail --gate
# 3. The ride from the rider's eye, every 10 m, with each oak crown's screen box (from=trail|gate150)
xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
  --fixed-fps 30 --path . res://tools/ep2_shots/auction_road_ride.tscn -- out=.farm/f9/ride step=10 from=trail
# 4. Read the ride: contact sheet, INSIDE / CROWN_HOLE / CROWN_POP flags
python3 tools/ep2_map/f9_ride_frames.py .farm/f9/ride --gate
```

## Traps (each cost time on 2026-12-09)
- **J14 (2026-12-14): the AUCTION preset never builds the town, but a real run carries it.** The trail adopts the town's visuals at
  Dude's (`adopt_departure`) and the road adopts the trail's (`adopt_trail`), so the town's 22 desert mesas (`Ep2GoldTown.build_desert`,
  brick-banded `tex_sandstone.jpg`) stand in the road's world. Two sat across the branch (s 116-160, 194-322). F9's audit and ride
  both passed because they never loaded the town. Gate: `tests/ep2_mountain_off_road_test` (every mesa >= 30 m clear of all three
  roads; `Ep2GoldTown.mesa_transforms`). Capture: `tools/ep2_shots/j14_mesa_road_shot.tscn` (a camera in the town-carrying trail along
  FORK_YAW; it does not take the fork - `auction_fork_open` is re-read every tick by world_routes, so a probe cannot force it).

1. **`--headless` lies about MultiMesh.** The dummy renderer returns an identity transform for every MultiMesh
   instance: all scatter collapses onto its node's origin and the probe "finds" 37 firs on one spot. Run the probe with
   `xvfb-run` + `gl_compatibility`. A CI gate (headless) must test placement *functions* and plain MeshInstances,
   never MultiMesh instance transforms.
2. **The trail without its lake copy is a different world.** `preview_lake` runs in the session, not in `setup()`.
   Both tools call it (`_lake_preview`), one root per frame. A harness that skips it misses the lake's hills.
3. **A heightfield is one huge AABB.** `ShoreAndMountain` spans 430 x 430 m; its box says "eye inside" everywhere.
   Judge heightfields by sampling `Ep2LakeLandform.drawn_height` (the probe's `terrain` / `ride` arrays), never by box.
4. **The 2026-12-07 probe sampled only the terrain** and concluded "the road never dips below the ground"; true and
   useless: the founder's mountain is wherever he rode, which a terrain-only sample on the centre line cannot see.
5. **`rm -rf` is denied** in this environment: write new output folders instead of clearing old ones.
6. **Fade on the web build:** the web export uses the Compatibility renderer. Check whether
   `visibility_range_fade_mode` (FADE_SELF / FADE_DEPENDENCIES) works there before relying on it: capture the hand-over
   frame in `gl_compatibility`. If it does not fade there, push the hand-over beyond the point where the crown's
   silhouette changes, or make the far mesh silhouette-match the near one (same dome, same height, no flat disc).
7. The road-ahead copies (`preview_road` in the trail and the lake) are separate node trees: a fix to the road room's
   own nodes must also show in `RoadAhead`, or the road changes when he crosses the fork.

8. **The harness is not the session.** Only `tools/ep2_shots/f9_session_ride.tscn` (`Ep2SessionRoot` +
   `Ep2Playtest.AUCTION`, steered, `start_rig()` at the claim) showed the mountain and the light jump at the fork.
   Run it at 640x360 with `scale=3` and log to a file (a full ride is ~25 min); 1280x720 times out.
9. **`-s` scripts cannot compile classes that touch autoloads** (`AuctionRoadChamber`): do the maths with the static
   `Ep2LakeRoad` / `Ep2LakeLandform` functions instead.
10. **Alpha-scissor leaves vanish with distance** (averaged alpha in small mips drops under the cut). That was the
   "half-appearing" crown in image6, not only the LOD. `lake_foliage.gdshader` `mip_alpha_keep` (default 0 = unchanged)
   lifts alpha per mip level; the oaks use 0.45.

## What F9 did (2026-12-09, not founder-verified)

- **Mountain = misplaced -> fixed, no tunnel.** It was the trail's copy of the lake's ground
  (`TrailBehindReal/Visuals/ActualLogansLake/ShoreAndMountain`): 22-46 m open cut walls on its west/north edges beside the
  road, and the trail's last 90 m dug up to 0.77 m under its flank. Fixed: `Ep2LakeLandscape._build_foot` (the hills fall to
  the desert floor; no grid vertex moved) and `Ep2LakeLandform.trail_cut` (south of the lake mouth only).
  `Ep2LakeRoad.lake_xform()` is now the one place the lake sits on the trail (`LakeTrailChamber.lake_transform` uses it).
- **Road:** one dirt ribbon (`Ep2LakeRoad.ribbon`, `BRANCH_W`) from the fork to the gate; the trail's branch is hidden while
  the road room owns that ground (`Ep2LakeRoad.show_branch`). The trail's whole Environment and sun are carried across the
  fork and walked to the hall's dusk by the gate (`_take_trail_light` / `_tick_light`, `GRADE`). Signpost off the road
  (`sign_foot`), wagon solid after the claim, dust gust soft puffs.
- **Oaks:** no LOD (`LOD_FAR` 0, no far meshes), `MIP_ALPHA_KEEP` 0.45. Yard folk drawn to 260 m (`YARD_DRAW_FAR`).
- Gate: `tests/ep2_auction_road_f9_test` (26 checks, mutation-checked), pinned in CI.

## Done means

- The mountain: its node path and position named in `f9_findings/`, the rule applied (tunnel or moved), and a ride
  capture on the **real session path** with no INSIDE frame and the road visible end to end.
- The trees: from 150 m down to the gate every 10 m, each crown >= 0.55 filled and no frame-to-frame step > 0.18
  (`f9_ride_frames.py --gate`), confirmed by eye beside image6.
- "Complete fuck up": the fault list (seams, floating props, road edges, the claim wagon, ambush cover) written
  **before** fixing, each item fixed or explained.
- A headless gate `tests/ep2_auction_road_f9_test` pinned in `.github/workflows/export-game.yml`, mutation-checked.
- `ep2-fix-the-shit-1206` table row F9 updated, STATUS.md "not founder-verified", vault log, `always-ship-live`.

## Carriage road and papers pass (2026-12-22, not founder-verified)

Founder: the road must acknowledge it leads somewhere prestigious (carriages use it), the left mountain was unclear, boxes lay about
aimlessly, the certificate men need a small shade tree each, an open hand when they ask, and Lil Blunt must show his certificate at
the wagon and at the hall door.
- **Sides:** road `+d` (`_right`) is the RIDER'S LEFT on screen (`_look_yaw` grows to the left). The town is on the right (-d, 260-310 m);
  the "unclear mountain" on the left was the lake copy's smooth green `ShoreAndMountain`. A capture harness must run `_lake_preview`
  or it never sees the left side, and must pin the road's camera (the lake brings its own current camera).
- **Mountains (2026-12-23):** the founder rejected two added ranges ("appeared out of no where"). Never add a mountain here: he means the two
  that were always there, and "unclear" means their look. Left = the lake's hill (`Ep2LakeLandform._crags` gives crests and gullies, rock in
  `lake_ground.gdshader` from ~9 m up, slopes stay lush green; re-bake with `tools/ep2_lake/bake_ground.tscn` after a height change).
  Right = the town's `Mesas` (`Ep2GoldTown.mesa_mat()` / `mesa_air()`, own thin haze). Captures: `auction_road_dress_shot -- only=skyline
  [at=220:68,290:0]`, from the lake `lake_hills_shot`. Board `docs/captures/auction-road-corrections/mountains_before_after.jpg`.
- **Dressing:** `_road_props` (rounded `FieldStones` multimesh, `_kerbs`, `_lamps`, milestones). Name generated siblings uniquely:
  duplicate names are auto-renamed and a name search finds one.
- **Shade trees:** `SHADE_TREES`, size 0.42, `with_apples = false` on `auction_oak.gd`. The oak's low leaves reach ~3.2 m from the
  trunk, so a trunk must stand >= 6.3 m off the centre line or F9's head-height check (now vertex-level for generated meshes) fails.
  Solid via `_tree_push` in `_collide`.
- **Open hand:** `actors/ep2_ask_hand.gd` (SkeletonModifier3D, no finger bones on the checkers: forearm forward, palm turned up from
  the T-pose rest). The asker plays Idle, not Talk (Talk flings the other arm). `_glance_at` turns the view 1.2 s, then `release_look`.
- **Certificate:** `chamber/ep2_certificate_show.gd` on the camera, texture `extras/auction/certificate/bid_certificate.jpg`
  (`tools/ep2_forge/make_bid_certificate.py`). Claim line 2 raises it; the house's `door_asked` signal raises it at the door.
  `_viewmodel_lowered()` lowers the rifle for the whole papers talk.
- Gate: `tests/ep2_road_prestige_test.tscn` (40 checks). Captures: `tools/ep2_shots/auction_road_dress_shot.tscn -- only=road|claim|door`,
  `tools/ep2_shots/ask_hand_shot.tscn`.

## "Mic feedback" before the ride (2026-12-23)
Cause: the synthesized mount whistle, a near-pure 1.4-2.4 kHz tone holding 84-88% of the mix as he presses [E] at the lake. It now is
tongue clicks and a soft low whistle (`tools/ep2_audio/build_mount_call.py`). For any squeal report record the real ride first:
`tools/ep2_shots/auction_ride_audio.tscn` (movie writer, logs every sound) then `tools/ep2_audio/find_squeal.py ride.avi ride.log`.

## Before the river battle (2026-12-28)
The trail shows the grounds from the start: `chamber/ep2_auction_early.gd` builds the road, gate, hall shell, trees, bar and the two claim men
with this room's own builders (`draw_road`, `_road_props`, `_far_markers`, `_build_gate`, `_person`). Change those and both views change.
`preview_road` swaps the real road in when it is built. Turning back too early: skill `ep2-world-always-complete`.
