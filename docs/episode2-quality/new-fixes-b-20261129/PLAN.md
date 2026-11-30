# New Fixes B: remaining plan (written 2026-11-30, after B8 went live)

Live: **B8** (horse drinks in the lake), BUILD `2026-11-30-4dec25a`, not founder-verified.
Work branch: `new-fixes-b-characters` (worktree `~/Documents/GitHub/GM-GAME-charsB`), WIP commits `2e45f843`, `224a646c`.
Every item ships on its own, as B8 did: branch from master, take only that item's files, run its gates plus the full block, then ship.
Never ship the WIP branch whole: it breaks 4 gates (see section 2).

## 1. Runpod (we keep using it for the build)
- Pod `umntorlpwc1rtt` (RTX 2000 Ada SECURE, EUR-IS-1, $0.24/h) is **kept** (founder 2026-11-30). It is stopped and cannot restart until its
  host frees a GPU ("not enough free GPUs on the host"); its 50 GB volume holds the repo and pinned Godot. Retry `start` at each work session.
- If it stays blocked: a second pod of the same shape (RTX 2000 Ada SECURE $0.24/h, 30 GB disk, 50 GB volume, port 22, our
  gm_pod key; stock "Low" on 2026-11-30). It needs the founder's OK: the permission classifier blocked creating it.
  Setup: `POD=gm-pod tools/ep2_runpod/gate_pod.sh setup new-fixes-b-characters` (~10 min import).
- Pod traps: the idle guard stops it after 45 min without Godot; every restart changes the SSH port (read it with MCP `exec-pod`
  `echo $RUNPOD_TCP_PORT_22`, then fix `~/.ssh/config` `gm-pod`); a restart wipes apt (reinstall xvfb for shots); `pkill -f gates.sh` also
  kills your own ssh; the pod's base commit is `185b050d`, so reset its tree (`git reset --hard`) before syncing a different branch.
- Gate runs whose logs live in the pod's `/tmp` are lost when it stops: write the CI log dir under `/workspace`.
- Fallback that always works for the gates (not for captures): push the item branch to `claude/<name>` with a commit that touches
  `tests/` (a manual dispatch fails gitleaks on old history; a push to a new branch alone may not trigger).

## 2. Regressions the WIP introduced (fix before or with its item)
| Gate | Failure | Cause | Item |
|---|---|---|---|
| `ep2_character_motion` | Bull palm 0.75 m off the rifle grip | two-handed hold owns the rifle frame; test measures the old fist-grip route | B1 |
| `ep2_weapons` | right hand not solved onto its grip (16) | same hold change | B1 |
| `ep2_town_grounding` | folk origin 8 cm under the floor | B5 eases the lowest SOLE onto the floor, the old test checks the ORIGIN | B5 |
| `ep2_stable_yard` | "handoff preserves actor places" | probably the B5 per-frame snap moving actors after hand-off | B5 |
Known pod-only failures that also fail on master there: ICP price (offline), `cargo_hill` and `transition_prebuild` timing.

## 3. Items, order and route
1. **B5 floating people** (coded). Decide which measure is right with captures: soles on the floor (new) vs origin on the floor (old).
   If the soles are right, update `ep2_town_grounding` to measure soles with `Ep2SpatialFit` (honestly, not looser) and pin its count.
   Find why stable_yard's hand-off moves people (snap must not run on actors that are parked/hidden). Corpses: torso in contact.
   Ship alone with the spatial_fit B5 section added back (pin moves from 9).
2. **B3 + B4 doorway and lift** (coded: lever stand-off arm, cage corner, straight approach). Spatial-fit B3/B4 sections passed on the
   WIP. Run `door_portal_shot`, `lift_gap_shot`, `ep2_exit_bridge`, `ep2_interlude`, `portal_walk_probe` with player-leads and
   Inferno-leads. Seat sweep (quad, saddles, surrey benches, saloon chairs). Ship alone; add the B3/B4 section back to the gate.
3. **B6 Rich jitter** (coded: deterministic blending + longer held-rifle crossfade). Before/after per-joint numbers from
   `rich_joint_probe.gd` over 10 s, a capture, then ship with the B6 section.
4. **B10 hovering leaves** (not started): snap `woods_quad.gd` foliage with ground contact inside the prebuild budget; the test reads the
   builder's placement records (MultiMesh reads identity headless). Shared file with sessions A/C: merge master first.
5. **B9 Sharps hands** (not started): `ep2_armory_gun_view.gd` `HELD`, hand-contact check on every selector gun;
   `weapon_consistency_shot`, `sharps_scope_shot`, `weapon_grip_shot`.
6. **B1 Inferno's grip** (half-built, blocked): the painted Bull mesh has the rifle sculpted in and the right fist fused to the pouch.
   Re-skin in Blender (remove the sculpted rifle, free the right hand) or regenerate in Tripo (credits: ask first); run it in the
   background while 1-5 proceed. Then finish the two-handed hold and update `ep2_character_motion` and `ep2_weapons` to the new route
   honestly. Captures: `bull_range_demo_shot`, `bull_props_shot`, `bull_close_shot`.
7. **B2 handlebars** (needs B1's free right hand): both hands on the grip markers for the whole ride in `woods_quad.gd` and `ep2_town_quad.gd`.
8. **B7 bartender and duel-man arms**: CC0 Mesh2Motion clips, or write a Flow prompt for the founder to run; contact-gated glass and gun.

## 4. Per-item definition of done
Before/after capture on the montage board in this folder, spatial-fit numbers, its gates plus the full CI block green, STATUS entry,
vault log, `ship-to-master.sh`, master CI green + butler "Pushed to" + `live-itch-probe` PASS before saying live.
When the whole of B is live: the founder decides about each pod (do not terminate without his say-so).
