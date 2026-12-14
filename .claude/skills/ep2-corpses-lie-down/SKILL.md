---
name: ep2-corpses-lie-down
description: Every dead body in Episode 2 (bears, Hammer's men, riders, horses, vultures, bison, townsfolk) lies flat on the real ground under it, with blood, and stays there - never floating, never hanging in the air, never sunk into the ground (founder 2026-12-14, J9, a repeat). Use for any death, ragdoll, corpse pose, corpse barrier, blood decal. TRIGGER on "floating", "dead", "corpse", "body in the air", "blood on them", "level with the ground".
argument-hint: "audit | fix | gate"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Corpses lie down

His words (J9): "I told you that the dead cunts must not be floating. They must have blood on them and they must be level with
the ground!!!" Image `docs/founder-feedback/2026-12-14_fix_the_shit_4/images/j09_floating_corpse_ridge.png`: a body in mid-air at
the end of the ridge road.

## Why they float (check each; usually several)
- The corpse keeps the **alive actor's height** (its origin was on a path/nav height or the rider's saddle height) after the ground
  under it changed (slope, river bank, road crown, a rock).
- The death pose is placed by the **origin**, but the mesh's lowest point is offset (a lying clip whose root is at hip height).
- The actor died **in the air** (mid-leap bear, a rider falling from a horse, a man on a ridge edge) and nothing ever settled it.
- The ground under it is a **different room's** collider that is not loaded yet / was torn down (see `ep2-world-is-one-place`).

## The rule, one helper for every death
One shared function (e.g. `Ep2CorpseSettle.settle(body: Node3D)`), called by every death path (`ep2_creature_health.gd`,
bear brain, ridge men, riders, horses, vultures, bison, `ep2_stampede.gd`):
1. Fall: if airborne, it falls with gravity (a short tumble, not a teleport) until it lands.
2. Land: raycast down from several points of the body's footprint (not just the origin); place so the lowest mesh point touches
   the ground; align to the ground normal (lie on a slope, not sticking out of it). In water: it floats on the surface or sinks by
   the existing river rules, never in the air above the bank.
3. Blood: a blood pool decal under it (grows over ~2 s) and blood on the body at the wound (a decal or vertex-colour patch at
   the hit point). Keep it within the game's tone (dark red, no gore models).
4. Stay: the body persists and stays a barrier where the existing rules say (`WILDLIFE_COMBAT.md`), and does not jitter.

## Gate
`tests/ep2_corpses_lie_down_test.gd`: kill each creature/man type on flat ground, a slope, a ridge edge, mid-air, and beside the
river; after settle assert lowest-mesh-point-to-ground gap <= 3 cm, tilt matches the normal within 10 deg, a blood decal exists,
and the body is still there 30 s later. Mutation: skip the settle -> it must fail. Capture the ridge-road body in his image's spot.
</content>
</invoke>

## Implemented (J9, 2026-12-14)
- `src/episode2/actors/ep2_corpse_settle.gd` (`Ep2CorpseSettle`): `flat_mesh()` presses a static (unrigged) body's front-to-back depth
  to 0.3 (the Tripo statues keep their stride and held-out hands: laid on the back that stood 0.97-1.3 m up); `lie()` picks the fall line,
  turned only as far as needed for even ground under the whole length, with pitch, roll and a hump lift.
- `Ep2TownFolk._settle_dead()` / `_lay_out()` / `_bleed()`: every man's death goes through it (ridge, raft, trail, town law, the draw,
  auction road). Ground: `corpse_ground_fn` (the ridge: `RiverCoverChamber.ground_at`, the drawn ridge triangles in 4 m cells), else
  `ground_fn`, else the floor he died on. Dropped with gravity if he died above it. Blood is the game's own `Ep2BloodFx` (pool + stain);
  `corpse_pool = false` where a room pours its own (the draw, the town law).
- Bears shot on the ridge skin lie on it and get a pool (`RiverCoverChamber.damage_bear`).
- Gate `tests/ep2_corpses_lie_down_test.gd` (CI): six ridge riflemen (one on the lip, back to the river) + a man shot 2.2 m above a 12 deg
  slope. Lowest point within 3 cm, top <= 45 cm, every quarter of the length within 12 cm, tilt within 10 deg, pool + stain, unmoved 30 s.
  Mutation (skip `_lay_out`): 26 of 37 FAIL (top 1.3 m; the lip man's head 3 m out over the cliff). Board
  `docs/captures/fix-the-shit-4/j09/j09_corpses_before_after.jpg`, capture tool `tools/ep2_shots/corpse_ridge_shot.tscn`.
- NOT yet measured: rigged corpses' skinned vertices (bears, rigged townsfolk - the root is on the ground but the clip pose is not
  measured headless), horses / bison / vultures (`Ep2CreatureHealth.topple`), the trail's bandits on their own ground.
