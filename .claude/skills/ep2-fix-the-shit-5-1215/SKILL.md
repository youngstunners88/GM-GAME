---
name: ep2-fix-the-shit-5-1215
description: Router for the founder's FIX THE SHIT 5 notes (2026-12-15, doc "Cunt!!!"), K1-K8 - Inferno's texture again, Inferno walking through the box and the horse (no character through another), the world changing after mounting at Dude's, the Sheriff's delayed reaction + the black-and-white UFO cow that moos + its friend watching the sky, Dude's scarred face again, the bricked mountain, Hammer's men's horses / trail controls / hoof sounds / walk-past weapon pickup, the path changing behind him + the drink line without a horse + the pause at Logan. Use when any K-item is named.
---

# FIX THE SHIT 5 (2026-12-15)

Ledger: `docs/founder-feedback/2026-12-15_fix_the_shit_5/FIX_THE_SHIT_5.md` (quotes, images, status per item).
Read `.claude/skills/ep2-world-sanity-guard/SKILL.md` first: it is the skill he asked for, and K2/K4/K8 are its rows.

| K | Where | Gate / probe |
|---|---|---|
| K1 Inferno's texture (repeat of J1) | `src/episode2/actors/ep2_bull_hero.gd`, the Bull GLB textures | OPEN |
| K2 nobody walks through anybody | `src/episode2/actors/ep2_actor.gd` (solid bodies), `smelting_facility.gd` (seat crate), `gold_town.gd`, `ep2_bear_brain.gd` | `tests/ep2_fix5_solid_bodies_test.tscn` |
| K3 the world after mounting at Dude's (repeat of G6/J13) | `lake_trail.gd` `adopt_departure`, `ep2_session_root.gd` | OPEN |
| K4 Sheriff turns to him in the doorway, speaks once he is inside (`ep2-talk-starts-inside`); Holstein cow moos as it is taken; its friend watches the sky | `gold_town.gd` (STREET), `ep2_ufo_abduction.gd`, `tools/ep2_blender/build_ufo_cow.py` | `tests/ep2_sheriff_greet_test.tscn`, `tests/ep2_ufo_cow_test.tscn` |
| K5 Dude's face (repeat of H1) | `tools/ep2_blender/dude_face_repair.py` | OPEN |
| K6 no bricks on the mountains | `ep2_gold_town.gd` (`DESERT_ROCK_TEX`), `tools/ep2_forge/make_desert_rock_tex.py` | capture |
| K7 outlaw horses, trail controls, hoof sounds, walk-past pickup | `lake_trail.gd`, `src/episode2/art/ep2_hoof_sound.gd`, `auction_road.gd` | `tests/ep2_fix5_trail_test.tscn`, `tests/ep2_weapon_drops_test.tscn` |
| K8 the trail stays behind him at the lake; honest arrival line; no pause at Logan | `logans_lake.gd` (`adopt_trail`, `_want_ridge_early`), `src/episode2/session/ep2_ridge_warm.gd`, `world_routes.gd` | `tools/ep2_shots/lake_seamless_probe.tscn`, `tests/ep2_fix5_trail_test.tscn` |
