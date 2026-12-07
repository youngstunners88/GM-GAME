---
name: ep2-spatial-fit-proof
description: Measure, in centimetres, whether an Episode 2 character really touches what it should - hands on a tool/gun/crate grip, feet or hooves on the ground, a body inside a seat/cage/saddle, two bodies not passing through each other - with the shared Ep2SpatialFit probe. Use for any hand-on-prop, floating, sinking, clipping or "not holding it correctly" report (FIX THE SHIT F3 miners' tools, F10 the crate carry, F13 the Tommy guns) and before calling any placement or grip done.
argument-hint: "hands <actor> | ground <actor> | gate"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Spatial-fit proof

One implementation: `src/debug/ep2_spatial_fit.gd` (`Ep2SpatialFit`), shared by the headless gate
(`tests/ep2_spatial_fit_test.gd`), the shot tools and the browser beacon (`window.__gm.spatial` via
`src/debug/harness_hooks.gd`). Founder 2026-11-29: "Create a skill that prevents you from making these stupid spatial
mistakes." (This file was referenced by the probe but missing until 2026-12-07.)

## The four measurements (all in cm, all measured)

| Check | Call | Default tolerance |
|---|---|---|
| hand on a grip | `hand_contact_cm(actor, "left"/"right", grip_world, palm_local_m)` | `HAND_TOL_CM` 3 (the founder packs ask under 2) |
| feet / hooves on the floor | `ground_gap_cm(actor, floor_fn, space)`; lying body: `torso_gap_cm` | `GROUND_TOL_CM` 3 |
| inside an enclosure | `containment_cm(actor, aabb)` or `skinned_containment_cm` | 0 overflow |
| two bodies | `penetration_cm(a, b)` | `PENETRATION_TOL_CM` 0 |

Log through `report(beat, actor, check, cm, ok)`; failures collect in `Ep2SpatialFit.failures`.

## Traps
- **Attach the tap first:** `Ep2SpatialFit.attach_tap(actor)`. Godot 4.3 restores modifier poses after the skeleton
  pass, so without the `Ep2SpatialTap` an IK hand reads where the clip put it, not where IK moved it. Grips "pass"
  in the test and float on screen.
- **Measure every frame of the clip**, not one pose: idle, the talk gesture, a swing, a walk cycle. A grip that holds
  at frame 0 and drifts mid-swing is the founder's "not holding it correctly".
- **The grip point is on the prop**, from a named marker node or a measured local offset on the mesh (pistol grip,
  fore-grip, shaft at two hand spacings), transformed to world each frame. Not a constant world point.
- Two-handed tools (`grip: "two"`): measure both hands; a raised tool with one hand off it is a failure.

## Gate shape
Run the real scene headless, step the beat at 1/30 s, record the worst cm per actor and check, print a table, fail
over tolerance. Mutation-check it (break the IK target, see it fail). Pin it in `export-game.yml`.
