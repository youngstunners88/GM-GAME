# F9 - the road to the auction grounds (2026-12-09: found, decided, fixed; NOT founder-verified)

Founder, FIX_THE_SHIT_1 (2026-12-06), image6: trees that half appear near the auction grounds; "riding through mountains" ("if the
mountain stays fixed then we can make it a tunnel ... but if the mountain is misplaced then fix this"); "the road to the auction
ground is a complete fuck up".

Session prompt: `prompts/PROMPT_F9_AUCTION_ROAD_2026-12-09.md`. Skill: `ep2-auction-road-f9`.

## 1. The mountain, on the real session path

Earlier measurements (below, "first audit") used the rooms put together by hand and could not find a mountain. The real session path
can: `tools/ep2_shots/f9_session_ride.tscn` runs `Ep2SessionRoot` with `Ep2Playtest.AUCTION`, mounts at the lake, rides the trail,
takes the fork, shows the papers at the claim and rides to the gate. It saves a frame every 10 m, and the lake's copy is made just as
the game makes it.

- **What it is:** `TrailBehindReal/Visuals/ActualLogansLake/ShoreAndMountain`. This is the heightfield of Logan's Lake (grid x
  -130..170, z -100..210 in the lake's frame, peak 48.8 m). The trail draws its own copy of it (`LakeTrailChamber.preview_lake`, the
  continuous-lake change of 2026-12-02), and the road room carries that copy across the fork (`adopt_trail`).
- **Where:** the heightfield was built to be seen from inside the lake's bowl, and it ended in open, sheer cut walls: 21-46 m on its
  west edge and 22-46 m on its north edge. From the road those walls stand to the right, from road (s, d) (246, 78) to (490, 268),
  with corners at (61, 314) and (306, 505). The rider sees cut-off green hills and a floating slab beside the grounds: image6's
  background, and before frames 40, 45 and 52.
- **And the trail ran through it:** the trail's last ~90 m ran *under* its flank, with ground 0.3-0.77 m over the trail's centre and
  1.5-2 m banks either side: a trench (before frames 0-3).
- **Nothing stood on the road itself.**

**Decision (his rule): misplaced -> fixed, no tunnel.** The mountain is not a fixed landmark the road has to pass. It is a backdrop
whose edges were never meant to be seen, and the trail was laid through it by accident. Both faults were fixed where they are
written:
- `Ep2LakeLandscape._build_foot`: the hills now fall to the desert floor all round the grid. The slope is 2.6 m out per metre of
  height, eased, with a little wander, tucked 0.35 m under the plain. No grid vertex moved, so the lake seen from inside is unchanged.
- `Ep2LakeLandform.trail_cut`: the ground is lowered to the trail along its own centre line (5 m half-width plus a 10 m bank), south
  of the lake mouth only. North of the mouth the lake's land is untouched. `Ep2LakeRoad.lake_xform()` is now the one place where the
  lake sits on the trail (`LakeTrailChamber.lake_transform` uses it).

## 2. The fault list (written from the before ride, before fixing)

| # | Fault (before ride s3) | Status |
|---|---|---|
| 1 | Light jumps at the fork: golden trail light -> pale noon plain in one frame (frames 32 -> 33) | FIXED: the road takes the trail's whole Environment and sun at the hand-over and walks them to the hall's dusk by the gate (`_take_trail_light`, `_tick_light`, `GRADE`) |
| 2 | The lake copy's cut walls / floating slab beside the road | FIXED: the hills' foot |
| 3 | The trail running 0.3-0.77 m *under* the lake copy's ground for its last ~90 m, with banks within 4-6 m | FIXED: the trail's cut. It now lies on the ground (<= 0.06 m, centre and 4 m either side) in a shallow valley: the shoulders start 5 m out and rise 1:5 (1.5-2 m at 15 m on the west, under 1 m on the east), up to the lake's western hills (~4 m at 30 m). From the saddle this frame changes little (board row 1); that is the land, not a trench |
| 4 | Fork signpost board overhanging the road | FIXED: `Ep2LakeRoad.sign_foot()`, 3.8 m off the branch's centre (board edge 1.1 m off the road's edge) |
| 5 | Two roads over the first 150 m (the trail's branch under the road room's strip), then a hard-edged pale gravel plank to the gate | FIXED: one dirt ribbon from the fork to the gate (`Ep2LakeRoad.ribbon`, `BRANCH_W`). The branch is hidden while the road room owns that ground (`Ep2LakeRoad.show_branch`) |
| 6 | That one road then vanished into the desert (the trail's pale dust on a pale plain) | FIXED: packed-earth tint with wheel ruts (`ROAD_DUST_TINT`, `ROAD_RUT_DARK`), eased in over the first 30 m from the trail's dust, so the fork has no colour seam |
| 7 | The horse could ride through the claim wagon once it had rolled aside | FIXED: solid wagon footprint (`WAGON_HALF`) |
| 8 | The spook's dust gust drawn as flat pale squares | FIXED: soft round puffs that thin out (`dust_puff()`, colour ramp) |
| 9 | Oaks: flat far discs, a pop at 60 m (no fade on the web renderer), crowns half drawn (image6) | FIXED: one tree at every distance (`LOD_FAR` 0, no far meshes) and leaf alpha kept down the mips (`MIP_ALPHA_KEEP` 0.45, `lake_foliage.gdshader mip_alpha_keep`, default 0 = every other material unchanged) |
| 10 | People in the grounds' yard popping in at 60 m on the approach | FIXED: yard folk drawn to 260 m (`YARD_DRAW_FAR`); the hall's people keep 60 m (only seen through the doors) |
| 11 | The claim checkpoint stops the horse at an invisible line across the whole road before the papers | BY DESIGN: the CLAIM beat (the wagon, the clerk and the officer stand across the way; he has to stop and talk) |
| 12 | Continue-from-save onto a fresh trail: no lake copy, so no lake behind | NOTED: the lake copy is a session-path feature (`preview_lake`). That start has the flat plain, no mountain and no trench |
| 13 | A curved pale band left of the road at s ~150 | NOT A FAULT: the town return road (`TownReturnRoad`) curving away from the fork |

## 3. Proof (JPG; the `.png` frames stay in `.farm/f9/`)

| File | What it shows |
|---|---|
| `f9_board_image6_gate_approach.jpg` | image6, before and after at his view: the gate approach, ~40 m, mounted eye, HUD as he sees it |
| `f9_board_before_after.jpg` | each fault before and after, on the real session path (s3 before, s5 after: the final build, road tint included) |
| `f9_oak_by_distance.jpg` | one landmark oak at 30 / 60 / 100 / 150 / 250 m, rendered with and without the tree: share of its box covered |
| `f9_ride_before_sheet.jpg`, `f9_ride_after_sheet.jpg` | the whole rides, a frame every 10 m |

Numbers:
- `f9_ride_frames.py --gate` on the session ride: **before FAIL** (a hole in the far disc at 112 m; the 60 m LOD pop 0.52 -> 0.71),
  **after PASS** (no INSIDE frame, no crown hole or pop from 160 m down to the gate). The final build rides PASS on the centre line
  (s5) and on the left line at the corridor's edge, d -20 (s5_left: he rides over to the clerk for the papers, as a rider would).
- `f9_oak_coverage.tscn` (exact, with and without the tree): coverage of the crown's own box rises from 0.22 (30 m) to 0.50
  (250 m). It never falls with distance, so the crown does not thin out. `mip_alpha_keep` 0.45 adds +0.02..0.03 at range.
- `f9_road_audit.py --gate` (route trail): **PASS** - on the road 0, eye inside 0 m, buried 0 m, the trail under the lake's ground
  0.0 m, no ungated scenery LOD within 250 m (it was 10 scenery + 70 actors; now 14 actors are listed and do not gate).
- `tests/ep2_auction_road_f9_test` (headless, in CI): **28 checks, 0 FAIL**. Each of the fixes was reverted in turn (trail cut, foot,
  foot reach, oak LOD, mip alpha, signpost, branch hidden, light, wagon, dust, road tint): every one makes it fail.
- Regression gates run: `ep2_lake_auction_road` (145), `ep2_ridge_road`, `ep2_lake_trail`, `ep2_river_cover`, `ep2_lake_art`,
  `ep2_shore_trail`, `ep2_signposts`, `ep2_playtest_dude`, `ep2_lake_seamless` - all pass.

Tool fixes found on the way: `f9_ride_frames.py` measured crown boxes in the 1280x720 camera space against 640x360 frames (wrong
pixels in every earlier 640 run; it now scales them by the frame's `view`). Its fill threshold, 0.55, came from those wrong crops.
It is now 0.30, calibrated by the exact coverage probe.

## First audit (2026-12-09 morning, hand-assembled rooms; kept for the record)

| File | What it shows |
|---|---|
| `topdown_trail.jpg` | road (yellow), roam corridor (box), the trail ridden before the fork (cyan), lake ground above the trail (green dots), every footprint (red = in the way) |
| `F9_AUDIT_trail.md` | the audit numbers for the live route |
| `ride_contact_sheet.jpg` + `F9_RIDE.md` | the ride from the trail's start to the gate every 10 m, mounted eye; crown fill per oak (wrong pixel space, see above) |
| `ride_030.jpg`, `ride_045.jpg`, `ride_050.jpg` | ground seam at s 126, far oaks as flat discs, the near oak after the hand-over |
