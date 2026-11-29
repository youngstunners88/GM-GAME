# ADR: Episode 2 forest-road systems (ground obstacles, bear senses, woods horizon, section music)

## Status
Accepted (2026-11-29)

## Context
The founder's 2026-11-29 pass over lift -> forest -> quad -> road / horses found the same kind of fault four times: one system doing
another's job implicitly or not at all. Rocks and fallen snags were drawn but nothing made them solid. Bear sight both perceived and
decided (any glimpse filled the meter to "!"). The road back into the forest lived only in a parked room. Section music changed through a
call that cuts the old song. Root causes per item: `docs/episode2-quality/lift-forest-road-20261129/README.md`.

## Decision
Four small pieces next to their owners (no file moves; `res://` paths, the class cache, the streamed pack and CI's pinned test names stay):
- `Ep2GroundObstacles` (`src/episode2/chamber/ep2_ground_obstacles.gd`): capsule obstacles with a top, in a grid. `resolve()` (solid below
  the top + a step), `ground_at()` (standable top), `crosses()` (build-time corridor test). Collision only; sight lines and bullets keep
  their own trunk test.
- `Ep2BearBrain` senses: sight sets certainty (a clear, close, frontal look can lock; otherwise investigate), `smell()` is a slow downwind
  meter that only ever yields a place to check. Movement and combat are untouched.
- `Ep2WoodsHorizon` (`src/episode2/chamber/ep2_woods_horizon.gd`): draw-only copies of the parked wood's road and forest in the room that
  is active (town, trail). Walking into the wood is still `Ep2WorldRoutes` handing him to the real woods room.
- `Ep2SectionMusic` (`src/episode2/audio/ep2_section_music.gd`): the one rule for a section's bed - an equal-power crossfade through
  `AudioManager.crossfade_music`, never a restart of the bed already playing.

## Consequences
- The woods spend a little build time testing each snag / rock footprint against the road and trail polylines; some snags and rocks
  that reached the road are no longer placed.
- The town draws extra forest slices north of the ranch once the wood is kept (shared meshes, 240 m draw distance).
- Any new section bed should go through `Ep2SectionMusic.enter()`; `play_room_music` stays for rooms entered from silence.

## ADR Dependencies
`adr-gameplay-feel.md` (movement feel), `adr-logans-lake.md` (one-world room hand-overs).

## Engine Compatibility
Godot 4.3: `Geometry2D.get_closest_points_between_segments`, `Light3D.shadow_opacity`, `Environment.background_energy_multiplier`,
`MultiMesh.set_instance_transform`, `angle_difference`. No 4.4+ APIs (`rotate_toward` deliberately avoided).

## GDD Requirements Addressed
Founder 2026-11-29 items 1-7 (see the run doc). Gate: `tests/ep2_lift_forest_road_test.tscn`.
