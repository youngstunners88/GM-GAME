---
name: ep2-one-light-path
description: Why the same place looks brighter, paler or a different colour on the way back in GM Game Episode 2 even though its light settings are identical, and how to hold one look - the web renderer draws a room through its post pass or directly, and the two do not match. TRIGGER on "not the same aesthetic", "the world changes on the way back", a colour or brightness step at the lake, ridge, trail or road, or before switching glow, adjustment or exposure on or off in any room.
---

# One light path

## The fact (measured, Godot 4.3, gl_compatibility)
A viewport draws directly, or through a post pass when its environment has glow or adjustment on. Switching the post pass off does not bring the
direct look back: the same environment comes out about 1.6 times brighter until the window is resized (sky `6c9fb7` direct, `8bc2d6` after).
So the look depended on which rooms he had been through.

## The rules
1. **Rooms that touch each other stay on the same path.** Lake, ridge and trail always keep `adjustment_enabled = true` (neutral values).
   `Ep2SharedFacts.hold_light_path(env)` sets it with `LAKE_EXPOSURE`; the trail blends to it over `GRADE_OFF_AT`.
2. **Never turn glow or adjustment off to save a little time.** Bring the values to neutral and leave the switch on.
3. **A grade carries its exposure.** A blend that leaves out `tonemap_exposure` steps at the end (`auction_road.gd` `_lake_light_from`).
4. **What he came through stands behind him.** `Ep2SessionRoot._stand_trail_behind_lake()` keeps the trail behind the shore after the ridge and on
   a resumed run. A place he can look back at is never absent.
5. **A brighter room must not bleach his hands.** Any room that raises `tonemap_exposure` calls `Ep2Viewmodel.match_scene(env)`, also on each step of a
   blend; it darkens every gun and glove, shine included. Gate: `tests/ep2_gun_light_test.tscn`, run with the exact command in its header
   (960x540: it reads fixed pixels, so another window size fails everywhere).
6. **Shared light numbers live in `Ep2SharedFacts`.** A room that reads another room's constant makes the two load together; the load-step check then
   fails (`python3 tools/freeze_sweep/script_order.py --check`). Run it after any new use of one room's name in another.

## Prove it
Compare the same spot in one running session: riding in, riding back, and on a resumed run. Fresh captures of one room alone cannot show the fault.
`tools/ep2_shots/lake_way_back_shot.tscn -- out=<dir> case=ride|resumed` under xvfb, then read the sky and sand colours off the pictures.
Gate: `tests/ep2_lake_fix_1227_test.tscn -- world`. The rest of a hand-over (ground, people, camera): `ep2-world-is-one-place`.
