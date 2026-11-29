# CLAUDE CODE (cloud) — Auction Heist: upgrade pass

Repo `youngstunners88/GM-GAME` · Godot **4.3** (pinned; `scripts/bootstrap-godot.sh` puts it in `.godot-cache/`) · web export to itch · hard refresh only.
Date 2026-11-29. Base: master at or after `5c837483` (the heist shipped there: commit `b6f9020f`).
Read `CLAUDE.md` → `.claude/context-manifests/default.md` first. Common-sense rule (`.claude/skills/ep2-world-common-sense/SKILL.md`) applies to every change.

## 0. Mission

The heist works end to end. Your job is to make it **look and feel finished**: every motion a person would believe, every beat readable from where the player
actually stands, nothing that costs frame rate on a phone. Improve what exists; do not rebuild it, do not change anything outside the auction grounds, and
prove every change in captures (skill `see-it-yourself`, `ship-visual-proof`).

## 1. What exists (read these, in this order)

| Piece | File | What it does now |
|---|---|---|
| Beat + phases | `src/episode2/chamber/ep2_auction_house.gd` | `"" → calls → jack → steal → flee → after → left`; `_steal()`, `_flee()`, `heist`, `oaks`, `dress` |
| Heist | `src/episode2/extras/auction/heist.gd` (streamed, no class_name) | pot props, 3 crew + driver, contact-gated arm IK grabs (`Hand.live()`), carry, side-door exit, surrey boarding (lerp arc), `RanchRide` seats, runtime wheel split + canopy drop, ride along `ROAD_OUT`, dust, hooves |
| Oaks | `src/episode2/extras/auction/oak/auction_oak.gd` + `oak_leaves.png` (`tools/ep2_town/gen_oak_leaf_card.py`) | two procedural live oaks at the gate (~6.3k tris each) |
| Crowd | `src/episode2/extras/auction/crowd_more.gd` | +20 Tripo townsfolk (tinted), join `_crowd` |
| Dress | `src/episode2/extras/auction/grand_dress.gd` | drapes + valance, stage skirt, aisle runner, pennants |
| Gate | `tests/ep2_lake_auction_road_test.gd` (`_heist_checks`) | 105 checks; CI pin in `.github/workflows/export-game.yml` |
| Captures | `tools/ep2_shots/auction_house_shot.tscn -- out=<dir> heist` (also `grand`, `crowd`, `topdown`) | Compatibility renderer, 960×540 SubViewport |
| Brief + run notes | `prompts/` this file; original brief `PROMPT_EPISODE2_AUCTION_GRAND_HAMMER_STEAL_CARRIAGE_2026-11-29_v2.md` (founder's Downloads) | |

## 2. Upgrades, highest player impact first

Each item: build → gate check (numbers, not vibes) → before/after capture from the same camera.

**U1. Carrying reads as carrying.** Carriers walk with arms IK'd to the hold point; the body still plays Walk/Run, so arms float over a swinging torso.
Use `Ep2RanchPose.install_carry` (`RanchCarry`) for box/chest carriers while they walk, keep the IK for hand-on-handle, and match the prop's orientation to the
hands (box level, long axis across the body). Gate: hand-to-handle gap ≤ 6 cm on posed frames during the carry (measure on `skeleton_updated` with real frames:
add an awaited-frames variant of the steal in the test).

**U2. A real boarding and a real bench sit.** Boarding is a 0.7 s arc; seats use `RanchRide` (a straddle). Use `Ep2RanchPose.install_mount` for the step up
(hand on the rail, foot on the step), and add a bench-sit solve beside `_solve_ride` in `src/episode2/actors/ep2_ranch_pose.gd` (knees together, feet on the
floor boards at `zb+0.6`, hands on the loot in the lap). Gate: no rider bone below the floor boards or inside the body sides; heads under 2.4 m.

**U3. The player sees the getaway.** From inside the hall the surrey is behind the west wall. Options to evaluate in captures (pick one, justify it): (a) the
surrey leaves past the front porch on its way to `ROAD_OUT` so the front doors frame it; (b) a two-second over-the-shoulder look the player triggers by
being at the side door; (c) Lil Blunt's line + objective arrow pulls him to the side door in time. No forced camera cuts (FPS rule). Gate: from the hall
floor marks the player uses, the rig is on screen ≥ 4 s of the ride when he follows the objective.

**U4. Crowd that behaves like people under a robbery.** Steal reaction today: face Jack, `Alert`, one 0.8 m step back. Add: people nearest the block back off
further and crouch/cover (reuse `startle`), a few run for the front doors, the band stops playing, servers drop trays, bidders on the bleachers stand.
Keep paths clear of each other (the test already samples walk-throughs; extend it to the panic). Variety: the 20 new folk reuse 13 Tripo bodies; vary
scale/height ±4 %, hats on/off where the GLB has them, and never put the same body within 3 m of itself (gate).

**U5. Oak quality and cost.** Remove the shell-card bump on the crown top, add a second card size for inner fill, give the far view an impostor/LOD (cards
→ fewer, larger), bake per-card AO into vertex colour from the trunk distance. Gate: ≤ 6k tris near, ≤ 1.5k far; captures from the approach and the gate.

**U6. Hall polish without new lights.** Drapes: real tie-back curve (the pinch reads weak), gold rope with tassel; valance fringe as alpha-scissor strands;
check the pennants against the chandeliers; warm the back wall behind Renegade a little. **No added OmniLights** (Compatibility renderer per-object light
limit and web cost) — use emissive and existing pools.

**U7. Performance budget (web/phone).** About 50 skinned people stand in the hall now. Add animation LOD: `AnimationPlayer` paused or slowed for folk outside
the view frustum or beyond 25 m, `visibility_range_end` on far crowd and oaks' leaf cards, no per-frame `find_children` in hot paths (heist `_set_team` does
this — cache the players). Gate: extend `tests/ep2_stress_soak_test` or add a frame-cost probe for the hall at its busiest (steal) under the 4.3 headless
build; record before/after ms.

**U8. Consequences that make sense.** A carrier shot down drops the prop where he falls; let Lil Blunt pick the dropped piece back up (reuse
`Ep2WeaponDrop`-style interact) and return it to Renegade for a line and a small purse reward (`ep2-crypto-purse`, `goldmine-economy-invariants` — no new
yield asset). If the driver is shot, Jack takes the box (already wired) — capture it. Shooting a rider on the moving surrey: he falls off (ragdoll-free
fall_dead from the seat position), the surrey goes on.

**U9. Captures that do not lie.** `auction_house_shot.gd` steps ~30 s of game time in a few rendered frames, so particle bursts from the calls still burn in the
steal shots. Step particles with the game (pre-roll `CPUParticles3D` by the stepped time, or render a frame every N steps). Add a 10-frame strip export
(PNG sequence → one contact sheet with ffmpeg/ImageMagick) for the grab, the boarding and the departure.

## 3. Not yours to change

Renegade stays the auctioneer · Fort Knox stays downstream · no Logan / lake / ridge / Dude stable edits · the founder-locked front page · no new paid
generations (Tripo/Meshy/Runpod/ElevenLabs) in this pass. **Renegade's outcry line** (`heist.gd OUTCRY_LINE`) needs his locked voice `X0KF3ROqwE8cLCsWuhs6`,
which is on none of the project's ElevenLabs keys: leave it as a caption and list it for the founder.

## 4. Pack and gates

- Extras pck limit 199,229,440 B; it had ~0.8 MB left after the heist. Prefer code over bytes. Any new texture: committed `.import` with `compress/mode=1`
  (`git add -f`). Check the margin from the CI log line `ep2_extras.pck = N bytes`.
- Every slice: `tests/ep2_lake_auction_road_test.tscn` passes on 4.3 and its CI count pin is updated. Before ship: `TMPDIR=$PWD/.tmp bash scripts/ci-gates-local.sh`.
- Traps: test `_advance` steps without frames (skeleton poses never update — use `Hand.live()` style fallbacks, and an awaited-frames test for pose
  numbers); `git add -A src tests` sweeps 4.7 `.uid` files — add explicit paths; a `_ready` parse error makes a test idle to its timeout; Hyprland-style narrow
  windows do not apply in the cloud, but keep captures in a SubViewport.

## 5. Ship

Work on a `claude/auction-heist-upgrade-*` branch, one commit per U-item, merge `origin/master` before shipping, keep both sessions' work on conflicts.
When gates are green, fast-forward master (`scripts/ship-to-master.sh` or `git push origin HEAD:master`), then prove it is live: master CI success,
butler "Pushed to", BUILD tag, `node scripts/live-itch-probe.mjs --expect <BUILD> --extras`. Add **one** STATUS.md bullet. Final report: per U-item
done/partial/skipped with the gate numbers and capture paths, pack delta, and anything the founder must do.
