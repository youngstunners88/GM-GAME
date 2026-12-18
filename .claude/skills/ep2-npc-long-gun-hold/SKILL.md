---
name: ep2-npc-long-gun-hold
description: An NPC's long gun (Hammer men's Sharps and Winchesters on the ridge and the lake trail, any rifle cut into a baked pose by Ep2HammerLoadout.arm_long_gun) sits the right way up in his hands - sights and scope on top, trigger guard and magazine down, stock at the shoulder. Also adding more armed men to a position without stacking them. TRIGGER on "holding the rifle upside down", "gun is flipped / rolled", "scope underneath", "more of Hammer's men", any edit to arm_long_gun, RIFLE_LINE, RIDGE or the ridge posts in river_cover.gd. FIX THE SHIT 7 M3.
---

# NPC long gun: right way up, every caller

## The defect (lead, 2026-12-18)
`src/episode2/actors/ep2_hammer_loadout.gd` `arm_long_gun()`:
```
var x: Vector3 = d.cross(Vector3.UP).normalized()
wrap.transform = Transform3D(Basis(x, d.cross(x), d), ...)
```
With `d` the barrel direction and level, `d x (d x UP) = -UP`. The wrap's +Y (the gun's top) points DOWN: a 180 deg roll about the bore.
It is the same frame for the Winchester and the Sharps, so every ridge man and every lake-trail man (`lake_trail.gd` ~l.579) is affected.

## The fix rule
- Build the frame from UP: `x = UP.cross(d).normalized()`, `y = d.cross(x)` (check `y.dot(UP) > 0` for a level `d`), `z = d`.
  Then the gun's own local up (+Y in `winchester_1886.glb` / the scoped Sharps) is world up. Measure that in the GLBs before trusting it
  (`WIN_BORE_Y` says the Winchester's bore sits +0.072 above its origin, so +Y is up there).
- Keep the muzzle (`muzzle_at`) where it was: the shot origin must not move (`ep2-shot-truth`).
- Never flip by negating scale (it inverts normals and lighting). Rotate.

## The gate (it must fail on the old frame)
For each armed man after `arm_long_gun`: take the held gun node's global basis, assert `basis.y.dot(Vector3.UP) > 0.5` in the Idle
(low ready) and Draw (aimed) poses, and that the scope / rear sight's world point is above the bore line. Run it for `RIDGE` and
`LAKE_TRAIL`. Mutation-check: restore `Basis(x, d.cross(x), d)` -> the gate fails.

## More men "on top" (his ask)
- Posts ON the ridge path around the first overlook (`OVERLOOKS[0]`), Winchester men (`Ep2ArmoryState.WIN`): extend the posts the same
  way G10 did (river_cover.gd ~l.1976-2060), each a fixed spot with cover (rock, stump), facing the river, >= 2 m apart, never in the
  cliff skin or each other (ray the ground under each, `ep2-spatial-fit-proof`), each its own look (`RAFT_LOOKS`-style variety).
- They fight like Hammer's men (`ep2-hammer-pursuit`): fire at him, take cover, fall when shot (`ep2-corpses-lie-down`).
- Count the new men in the ridge gate (update the number; never skip the check).

## Proof
Capture from his framing (image `docs/founder-feedback/2026-12-18_fix_the_shit_7/images/m3_ridge_rifle_upside_down.jpg`) and a close
turntable of one man in Idle and Draw, side by side with his image (`ep2-reference-match-loop`).
