---
name: ep2-shot-truth
description: A round goes where it is aimed, stops at the first solid thing, and the thing it hits reacts at once at any range the gun reaches (founder 2026-12-09, FIX THE SHIT 2 G8 + G10). Use for "you can shoot them through the rock", "a bear shot from a distance only dies when you get closer", hits that do nothing, or any edit to an `_on_ray` / `_hit_along` / `_ray_capsule` / `shot_reach` function in Episode 2.
argument-hint: "audit | occlusion | far-hit | gate"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Shot truth

His words (`docs/founder-feedback/2026-12-09_fix_the_shit_2/FIX_THE_SHIT_2.md`):
> "There is also a glitch on the way to the forest when shooting one of the bears from a distance. It only dies when
> you get closer!!! What the fuck. If a bear is shot it should react period."
> "You shouldnt be able to shoot them through the rock. What would be the point of hiding there."

## How shots resolve now (master d40a60b)

Hits are **analytic**: a ray against capsules, per room. There is no physics raycast (`intersect_ray` appears nowhere in
`src/episode2`), so nothing solid stops a round unless the room checks for it by hand.
- Shared math: `WoodsQuadChamber._ray_capsule` (`src/episode2/chamber/woods_quad.gd` 2704), a copy in
  `ep2_town_law.gd` 346.
- Reach: `interlude_base.gd` 439 `shot_reach(gun_range)` (the pick's reach when melee).
- Lake trail (the ambushes, the rider): `lake_trail.gd` 1366 `_hit_along` -> `_bandit_ray_hit` (1508),
  `_creature_on_ray` (1417), `_hit_creature` (1451). **No rock check**: the holdouts' cover is a scaled sphere
  (`_build_ambush_cover` 467-480) that rounds pass straight through.
- Day-88 river: `river_cover.gd` `_watcher_on_ray` (2007), `_raider_on_ray` (2405), `_bear_on_ray` (2387),
  `_raft_on_ray` (2421), `shoot()` (3492). No rock or ridge check.
- The woods: `woods_quad.gd` `_bear_hit_on_ray` (2650+) has `_ray_tree_blocked` (trees only), and skips bears whose
  `actor.visible` is false and those past `max_distance` (170).

## Leads for the far bear (G8), verify each

1. A bear hidden by a visibility range or LOD (`actor.visible` false, or a far stand-in) is skipped by the ray: it
   cannot be hit until he is close enough for the near body to show.
2. The capsules come from `_bear_shapes(br)`: if they are built from `actor.position` (local) while the ray is world,
   they only line up near the room's origin.
3. A per-gun range or damage fall-off shorter than what the sight lets him aim at (`Ep2ArmoryState`, the HUD's
   `aim_on_target` uses 170).
4. The hit lands but the reaction waits on an animation or `aware` state that only runs near him.
Find where he was: "on the way to the forest" (the town -> woods road, or the woods themselves). Reproduce with a probe
that fires at a bear at 10, 25, 50, 100, 150 m and logs frame-by-frame what the bear does.

## The bars (be-delusional)

- **Occlusion, systematized.** Target: **0 rounds pass through any solid** (rock, cover, ridge, wall, tree, wagon,
  raft) in every Episode 2 room. One shared `Ep2ShotLine` (or extend the existing math) that every `_on_ray` calls:
  the nearest of target capsules AND the room's solids. Not a per-room patch: sweep every `_on_ray`/`_hit_along` in
  `src/episode2` (`grep -rn "_on_ray\|_hit_along\|_ray_capsule" src/episode2`). The same line serves the enemies'
  shots at him, so hiding behind a rock works both ways.
- **Far hit.** Target: **every hit inside the gun's reach reacts on the same frame at every range**: 1000 seeded
  shots from 5 to 170 m, 0 delayed or missing reactions.
- Invariant: the scoped Sharps range (F10, `ep2_day88_range_test`), F14 kill lines, the bear-attack gate
  (`ep2_bear_attacks_test`), and frame time on the web build (keep the solids list small: rocks and cover as capsules
  or boxes, not mesh tris).
- Proof: a property test with random rays through each room's cover (a target fully behind a solid is never hit, one
  in the open always is), the range sweep log, and a capture of a holdout surviving a round into his rock.

## Gate

`tests/ep2_shot_truth_test.gd` + `.tscn`, pinned in `.github/workflows/export-game.yml`. Mutation-check: remove the
solid from the line, watch it fail.
