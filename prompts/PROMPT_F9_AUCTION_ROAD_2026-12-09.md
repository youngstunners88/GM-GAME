# Session prompt: FIX THE SHIT F9 - the road to the auction grounds (2026-12-09)

Paste this whole file as the first message of the new session.

---

You are building **F9** of the founder's FIX THE SHIT 1 pack for Lil Blunt Adventure (Godot 4.3, Episode 2, a
first-person Western shooter). F9 is **the road to the auction grounds**. Build F9 only.

## Out of scope (hard)
- **The heist film.** The founder is doing it himself. Do not open or edit `src/episode2/cinematic/ep2_heist_film.gd`,
  `film/ep2_heist_film.ogv`, `tools/ep2_film/heist_film.json`, or `auction_road.gd` `_tick_film` / `_on_heist_film_done`.
- The auction hall (F11, LIVE 2026-12-08), the other F-items, and the title screen (founder-locked).

## His words (the whole of F9 - read the source too: `docs/founder-feedback/2026-12-06_fix_the_shit/FIX_THE_SHIT_1.md`)
> "There's a serious problem with the trees concerning the appearance of them when arriving closer to the auction grounds
> as they half appear. The biggest issue is that the player is actually going through mountains to get there. If the
> mountain stays fixed then we can make it a tunnel through the mountain, but if the mountain is misplaced then fix this."
> "The road to the auction ground is a Complete fuck up!!!"

Open `docs/founder-feedback/2026-12-06_fix_the_shit/images/image6.png` before you start.

**He already gave the decision rule.** Do not ask him "tunnel or re-route". Find the mountain, then: it **belongs**
there (a real landform) -> tunnel; it is **misplaced** (a mesh that should not stand there) -> fix the placement. If
`docs/founder-feedback/2026-12-06_fix_the_shit/founder_questions_2026-12-07.md` has an answer by the time you read it,
his answer wins.

## Read first, in this order (and nothing else until you need it)
1. `.claude/context-manifests/default.md`
2. `.claude/skills/ep2-auction-road-f9/SKILL.md` - **the skill for this job**: how the road is really built, what was
   measured, the four tools, the traps, the done-gate.
3. `.claude/skills/ep2-fix-the-shit-1206/SKILL.md` - the pack's router, the repeat method, the done rules.
4. `docs/founder-feedback/2026-12-06_fix_the_shit/f9_findings/README.md` + the JPGs there.
5. `.claude/skills/ep2-ship-gate-traps/SKILL.md` before shipping; `ep2-world-common-sense`, `ship-visual-proof`.

## Start of session
- `git fetch origin master && git merge origin/master` on your branch.
- Godot: `.godot-cache/Godot_v4.3-stable_linux.x86_64` (bootstrap per `ep2-ship-gate-traps` §1 if missing). Never commit
  `.import` churn from an `--import`.
- Run captures with `xvfb-run -a ... --rendering-method gl_compatibility --fixed-fps 30` (the web renderer). Never
  `--headless` for anything that reads MultiMesh instances (trap 1 in the skill).

## What is already known (2026-12-09, measured on the assembled rooms - not yet the founder's session)
- Live path: Logan's Lake (after Day 88) -> lake trail -> fork (`Ep2LakeRoad.FORK_S` 172) -> auction road room (s 0 at
  the fork, `ROAD_YAW` = `FORK_YAW` = PI/4) -> gate s 345 -> porch s 395. At the fork `world_routes` calls
  `road.adopt_trail(trail)`: the trail's visuals, **including `ActualLogansLake` (a full copy of the lake, hills and
  all)**, stand in the road's world. The lake -> road hand-over is dead code (`_on_road_start()` returns false).
- No landform stands on the road or the trail in that build: `Mesas` are 1.1-1.9 km off, the copied lake's hills 291 m
  right of the road. **The mountain is not reproduced yet.** The only "through the ground" finding: the trail is under
  the copied lake's ground for 32 m (0.2-0.77 m) near the lake end.
- Trees: both landmark oaks swap near/far at 60 m with **no fade**; the far crown is a flat disc of big cards; the
  crown pops from 0.44 to 0.97 filled at the hand-over. The banjo and bass have the same unfaded 60 m cut, and so do 70
  actor meshes.
- Road faults seen in `f9_findings/ride_contact_sheet.jpg` (verify each, they are leads): the trail's 150 m
  `AuctionFork` ribbon and the road room's strip overlap from s 0 to 150 (two sets of pale shoulders); a hard
  ground-colour seam where the trail's desert floor meets the road room's ground (around s 126-150, `ride_030.jpg`);
  the ground washes out to flat yellow from about s 146 to the gate (`ride_045.jpg`); the fork signpost board overhangs
  the road edge by about 1.1 m; the claim wagon stands across the road (by design at `CLAIM_S`, but check how the horse
  passes it and the sign on the cart).

## The work, in order

### 1. Reproduce the mountain on the REAL session path (no fix before this)
Write `tools/ep2_shots/f9_session_ride.gd` (+ `.tscn`): `Ep2SessionRoot.new()`, `configure(Episode2Tracks.LEGS, true)`,
`start_playtest(Ep2Playtest.AUCTION)` (pattern: `tools/ep2_shots/auction_handover_shot.gd`), mount the horse, then
drive the player with the rooms' own `step()` along the real route: lake -> trail -> fork -> road -> gate. Let
`world_routes` do every hand-over (`s._drive_prebuild`, `travel`), and do not assemble rooms by hand. Save a frame every
10 m in the same `ride.json` format as `tools/ep2_shots/auction_road_ride.gd`, so `tools/ep2_map/f9_ride_frames.py` reads
it unchanged. Ride it three ways: on the road's centre line; along both corridor edges (d = +/-20); and the shortest
cross-country line from the lake to the grounds, which is how a player who can see the hall rides. Each INSIDE frame
names a mountain: find the node under the camera (the obstacle probe's JSON for that s, d) and record its path, where
it stands, and why it is there (`git log -S`).

If it still does not reproduce, check the build he played (the BUILD tag in his screenshots against `git log`). Then
test candidate (4) in the skill: the mesas and hills the road points at. Write what you found in
`f9_findings/README.md` before any fix.

### 2. Decide by his rule, and write it down
In `f9_findings/README.md`, give the mountain's path and position, say "fixed" or "misplaced" with the evidence (the
map in `tools/ep2_map/build_map.py`, the landform code, the commit that put it there), and state the choice.
- **Tunnel** (fixed landform): a GoldMine-style timbered mine tunnel. It needs a portal at each end, timber sets,
  walls and ceiling with collision, lantern light (watch the Compatibility renderer's per-object light limit: use
  emissive lanterns plus one light), the road surface carried through, the horse's hooves echoing in it, and the map
  still telling the truth. It must be dark enough to read as a tunnel but never black.
- **Fix the placement** (misplaced): move the mesh off the road corridor, or keep the scatter clear of the road with
  the same `also_clear` mechanism `build_desert` uses for the fork. Fix it at the writer, not by hiding the node in
  the road room. The `RoadAhead` copies (`preview_road` in the trail and the lake) must change with it.

### 3. "A complete fuck up": the fault list FIRST
Ride it yourself in captures. List every visual or physical fault with frame and s: seams, floating props, road edges,
the double road, the washed-out ground, the claim wagon, the ambush cover, signs, the buried trail. Then fix each one,
or explain in one line why it stays. Fix causes, not symptoms: if the ground washes out, find the shader or light that
does it (`_tick_light`, `auction_ground.gdshader`, `trail_sand.gdshader`) instead of darkening a texture.

### 4. The trees
In `auction_oak.gd`, the far tree must read as the same oak: same dome silhouette and height, no flat disc. The
hand-over must not be visible: a fade that works in **gl_compatibility** (verify with a capture of the hand-over
frames, skill trap 6), or a far mesh whose silhouette matches, or a hand-over pushed far out (there are only two oaks:
check `triangles` against the scene's budget). Check the leaf card alpha too (scissor vs blend, mip bleed on
`oak_leaves.png`), because "half appear" can also mean the cards lose their alpha with distance. Then apply the same
check to every tree and prop along the road: the ten unfaded scenery hand-overs, and the 70 actor meshes cut at 60 m
(`CROWD_DRAW_FAR` in `ep2_auction_house.gd`).

### 5. Gate it (headless, pinned in CI, mutation-checked)
Add `tests/ep2_auction_road_f9_test.gd` + `.tscn`. CI runs `--headless`, so test functions and plain meshes, never
MultiMesh instance transforms. Check:
- the oak near/far hand-over settings, and the far crown's height against the near crown's;
- nothing taller than 1.2 m and lower than the mounted eye + 0.8 m stands on the road strip (plain MeshInstances in the
  road room and the adopted trail, via the same s/d frame as the probe);
- the scatter placement keeps the road corridor clear (call the placement code's own clearance function);
- the mountain fix itself: the tunnel's collision and light exist, or the moved mesh is out of the corridor;
- the lake copy's ground stays under the trail's surface along `_route_pts`.

Pin `EP2_AUCTION_ROAD_F9: N checks, 0 FAIL` in `.github/workflows/export-game.yml` next to the other EP2 gates. Revert
each fix locally, watch the gate fail, then restore it. Then run `tests/ep2_lake_auction_road_test` (145 checks) and
`tests/ep2_ridge_road_test`: F8 and F9 share one road material.

### 6. Prove it
- The ride on the real session path, after the fix: `f9_ride_frames.py --gate` passes (no INSIDE, no CROWN_HOLE inside
  160 m, no CROWN_POP), and the contact sheet shows the road from the fork to the gate.
- A before/after board beside image6 at his view (gate approach, about 40 m, mounted eye, HUD as he sees it).
- `f9_road_audit.py --gate` passes on the live route, with any IGNORE entry you add explained.
- Commit the JPG proof to `f9_findings/` (it has a `.gdignore`; never commit PNGs that Godot will import).

### 7. Ship
`ep2-ship-gate-traps`, then `always-ship-live`. Write a STATUS.md entry on top, "not founder-verified", saying what
he should now see and where. Update the F9 row in `ep2-fix-the-shit-1206`, add the vault log
`GM Game/Work Log/<date>.md`, and in `founder_questions_2026-12-07.md` record which rule you applied. Say "live" only
after master's "Deploy to itch.io via butler" step succeeds and its log shows `Pushed to https://youngstunners88.itch.io/smokerealm`.

## Rules that bite on this job
- COMMON-SENSE: a road you cannot see is not a road; a horse does not ride through a wagon or a rock; a tunnel has a floor,
  walls, a roof and light.
- One world: no new teleports and no camera resets at the fork. Trail -> road stays a translation only (shared axes).
- Streamed extras (`src/episode2/extras/*`) stay out of the main pack, and the pack stays under 190 MiB.
- Do not put model IDs in commits or PRs. End every reply to the client with a one-line model recommendation.

Recommended model: Opus tier. The mountain is a root cause that hasn't been found yet, and the fix spans the trail,
the road room, the copied lake, LOD and CI.
