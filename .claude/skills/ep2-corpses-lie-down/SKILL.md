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
