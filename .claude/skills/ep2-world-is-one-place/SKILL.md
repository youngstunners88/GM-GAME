---
name: ep2-world-is-one-place
description: The world of Episode 2 is ONE place, not rooms that swap. Nothing he can see changes when a room hands over, a horse is mounted, a talk ends or a checkpoint fires - no teleport, no path vanishing, no person who was sitting now standing, no mountain appearing in a road. The skill the founder demanded on 2026-12-14 (J13, "build a skill that lets you understand that the world is unified"). Use before building or calling done ANY hand-over, mount, route, room boundary, LOD/stream change or NPC that persists across rooms. TRIGGER on "teleport", "shift", "different realities", "path not visible", "sectioned off", "one world", "unified", "was sitting now standing", any edit to world_routes.gd or a room's build/teardown.
argument-hint: "probe | audit | fix"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# The world is one place

His words, the fourth time (2026-12-14, J13): "The path is not visible and we teleport into the previous way its supposed to be
and then Logan is standing when we turn around!!! How many fucking times must I tell you to build a skill that lets you
understand that they world is unified and that its not sectioned off in that everything shift and we are teleported into
different realities." Earlier: G5/G6 (12-09), H2/H8 (12-12). Image: `docs/founder-feedback/2026-12-14_fix_the_shit_4/images/j13_after_mount_trail_fork.png`.

Why it keeps coming back: the game IS built as rooms (`Ep2Interlude` chambers handed over by
`src/episode2/session/world_routes.gd`). Each room rebuilds its own copy of the ground, the paths and the people near its edge.
Every past fix patched one hand-over and wrote a gate that checked **that the hand-over happened** (room changed, player can
move). None checked **that nothing he could see changed**. That is the only thing he cares about.

## The five invariants (a hand-over, mount, dismount, talk end, checkpoint or LOD step must keep all five)
1. **His body does not jump.** Camera position delta across the swap frame <= the normal per-frame motion at his speed
   (walking ~0.06 m, galloping ~0.4 m at 30 fps); yaw/pitch delta <= normal turn rate. Eye height steady.
2. **The ground and the path under and ahead of him are the same.** The path he is on stays drawn and rideable, the same
   width, material and line, on both sides of the swap. No "previous version" of a road is drawn.
3. **Everything he saw is still there, where it was.** Landmarks, signs, trees, rocks within his view do not pop, move or
   change model. Nothing new appears in a road (J14: the mountain).
4. **People keep doing what they were doing.** An NPC exists once in the world (J15: duplicates). If Logan was sitting fishing
   in the skiff when Lil Blunt mounted, Logan is sitting fishing when he turns round. Each persistent NPC's state (pose, place,
   activity) is owned by ONE place (the session / a world-state singleton), and every room that shows him reads it - never a
   room's own default.
5. **Look back and it is the same world.** Turning 180 degrees after a hand-over shows what was behind him before it.

## The probe (build it once, run it on every hand-over)
A tool scene in `tools/ep2_shots/` that drives the real session (`Ep2SessionRoot.new()`, `configure(...)`,
`start_playtest(...)`, rooms' own `step()`, `world_routes.gd` doing the hand-over) and, for N frames before and after the swap:
- logs camera transform per frame -> asserts invariant 1;
- raycasts down at his feet and at 5/10/20/40 m ahead along his heading -> hit position + collider owner + material: asserts 2;
- records the set of visible MeshInstance3D world AABBs within 120 m (name-independent: position + size buckets) -> diff
  across the swap: asserts 3;
- records every persistent NPC's id, global position and current animation -> asserts 4 and counts instances per id (must be 1);
- captures 4 frames on the web renderer (`xvfb-run -a <godot> --rendering-method gl_compatibility --fixed-fps 30`): ahead and
  behind, 10 frames before and after -> a board for invariants 3 and 5.
Run it for: every room pair in `world_routes.gd` both ways, each mount/dismount point (stables, lake shore, trail), the lake
arrivals (J7), the ridge return, and the auction road legs. Write a gate (`tests/ep2_world_is_one_place_test.gd`) from the
numeric parts so CI holds it; mutation-check it against today's J13 bug before fixing.

## Implemented (J13, 2026-12-14)
- Probe: `tools/ep2_shots/world_one_place_probe.tscn` (`case=lake_mount`: the founder's moment, frames + `HANDOVER` lines with the
  jump measured in the LAKE's frame; `case=auction_hall`: the J15 hall view reached the way he rides it).
- Gate: `tests/ep2_world_is_one_place_test.tscn` (in CI). Rides lake -> fresh trail -> lake -> retained trail (with an approach copy)
  -> auction road at the fork -> trail, and asserts per hand-over: no jump (<= one frame of his pace, in the lake frame), no turn,
  one Logan and it is the lake's own node in the same pose, the objective carries on, the drawn road under him for 8 s, the lake's
  visuals behind him. Mutation: today's master fails 17 of 28.
- What was wrong, so it is never rebuilt: (1) a trail built fresh at its lake end left the lake parked in its own world - nothing
  behind him; the trail now BORROWS the lake's real visuals (`LakeTrailChamber.adopt_lake/return_lake`, wired in
  `Ep2SessionRoot._enter_chamber_chained` and `Ep2WorldRoutes.travel`) and hides its approach copy (`preview_lake`) while it does -
  Logan is owned by the lake room alone; (2) the trail's road stopped 82 m short of the lake, and the lake's ground path ran
  straight south while the trail bends west: the road now runs to the mouth and `lake_ground.gdshader` follows `trail_cx`;
  (3) every placement snapped him (2 m from the trail's end, the fork's centre line): `LakeTrailChamber._place_on_route` lays his
  real position onto the route instead; (4) the ride-in's "Bandits!" objective and "Logan waits at the shore" fired on a ride OUT
  / a second ride in.
- Not yet probed (do these next with the same probe): town <-> trail (Dude's), woods <-> town, lake <-> ridge (both ways, mounted),
  the stable mount point.

## Fix patterns (in order of preference)
1. **Do not swap what he can see.** Build the next room behind the current one (`ep2-no-blackouts`) and keep shared things
   (the road, the trail fork, Logan, the skiff) as ONE node owned by the session, re-parented, never rebuilt.
2. If a room must rebuild near him, build it **identically** (same seeded generator, same transforms) and prove it with the probe.
3. Never fix with a fade, a cut, a camera snap or a "press E" (`ep2-one-world-no-e-teleport`).

## Related
`ep2-one-world-no-e-teleport` (no E-to-enter), `ep2-one-horse-one-world` (the horse and the mount), `ep2-revisit-route-integrity`
(going back), `ep2-no-blackouts`, `ep2-world-common-sense`. This skill is the umbrella: when they disagree, the five invariants win.
The same place in a different light on the way back is not a hand-over fault: see `ep2-one-light-path`.

Something that should be on the horizon and is not (forest, mesas, auction), above all after Continue: see `ep2-world-always-complete`.

## Landmarks: the permanent rules (GM-002, 2026-12-29)
Table of places, owners and sightlines: `docs/repository-intelligence/WORLD-LANDMARKS.md`.
1. The world is one coherent place; every room is a window on it.
2. A landmark has one authoritative position, a constant in the file that owns it. Other rooms compute from it, never copy numbers.
3. Its orientation is the same from every room.
4. A landmark that stands in open sight is drawn in the distance too. A room that lacks it gets a far shell at the true place (`Ep2AuctionFar`).
5. A transition never contradicts the geography he has just seen, and never draws the same landmark twice: a lent copy hides itself.
6. Distant geometry is cheap: outside only, no shadows, built inside an `Ep2Slice`.
7. Judge from several viewpoints with pictures (`tools/ep2_shots/auction_sightlines_shot.tscn`), not from the code. If land or a building truly
   hides it, leave it hidden and write that down; do not lift it into view.
8. Every world audit includes this continuity. Moving a mesa, wood or building: check the sightlines as well as the roads (`ep2_mountain_off_road_test`).
