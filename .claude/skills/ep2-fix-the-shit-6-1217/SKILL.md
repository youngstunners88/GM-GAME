---
name: ep2-fix-the-shit-6-1217
description: Router for the founder's FIX THE SHIT 6 notes (2026-12-17, doc "CUNT!!!"), L1-L9 - the Grand Hotel women deformed, remove the town post, the cow is trash, Dude's face still scarred (3rd time), Logan's Lake back to sand (K8 regression), Fort Knox leaning off its plateau, move the CLAIM OFFICE sign off the road, fix the auction oaks + put apples in them, the auction door guard standing in the floor. Use when any L-item is named, or for "lake sand again", "apples", "Fort Knox leaning", "women deformed", "guard in the floor".
---

# FIX THE SHIT 6 (2026-12-17)

Ledger (his words, images, shipped-or-not verdicts): `docs/founder-feedback/2026-12-17_fix_the_shit_6/FIX_THE_SHIT_6.md`.
Session entry: `prompts/PROMPT_FIX_THE_SHIT_6_2026-12-17_CLOUD_SESSION.md`.
Before any item: `ep2-world-sanity-guard`, `ep2-world-common-sense`. Before calling one done: `see-it-yourself` + `ep2-reference-match-loop`
(his image beside your capture of the same moment, on one board).

| L | Carrier (open these first, nothing else) | Existing gate / shot | Component skills |
|---|---|---|---|
| L1 hotel women deformed | `src/episode2/extras/people/hotel_scarlett.glb`, `hotel_daisy.glb` (+ their `_tripo_rgb_*.jpg`), `tools/ep2_motion/rig_onto_town_skeleton.py`, `src/episode2/chamber/ep2_grand_hotel.gd` (`WOMEN`, parlour build) | `tests/ep2_grand_hotel_test.tscn`, `tools/ep2_shots/grand_hotel_shot.tscn`; before: `docs/captures/fix-the-shit-4/j04/j04_parlour_scarlett_daisy.jpg` | `ep2-reserve-hotel`, `ep2-tripo-folk-to-game`, `ep2-tripo-mesh-surgery`, `ep2-rest-aware-retargeting`, `blender-character-rigging` |
| L2 remove the post | `src/episode2/extras/town/posters/town_posters_builder.gd` `_notice_board`, `src/episode2/chamber/ep2_town_posters.gd` (`BOARD_POS`, `BOARD_YAW`, `BOARD_BILLS`) | `tests/ep2_wanted_rebalance_test.tscn` (counts bills: update its count, never skip it) | `ep2-wanted-posters` |
| L3 the cow | `src/episode2/actors/ep2_ufo_abduction.gd` (`COW_MODEL`, `_graze_t`), `src/episode2/assets/ufo/ranch_cow.glb`, `tools/ep2_blender/build_ufo_cow.py`; R2 pasture in `woods_quad.gd` (ride-in preview) | `tests/ep2_ufo_cow_test.tscn` (53 checks after R2), `tools/ep2_shots/r2_ride_in_cows_shot.tscn` | `ep2-inferno-arms-cows-sheriff` (R2), `ep2-meshy-studio`, `meshy-3d-generation`, `ep2-polyhaven-assets` |
| L4 Dude's face | `src/episode2/assets/town/dude_stable_owner.glb` + its `tripo_rgb_*.png`, `src/episode2/actors/ep2_seam_light.gd` + `src/episode2/art/ep2_seam_light.gdshader`, `ep2_stable_yard.gd` `_build_actor`, `tools/ep2_forge/dude_face_k5_mouth.py` | `tests/ep2_dude_face_k5_test.tscn`, `tools/ep2_shots/dude_yard_k5_shot.tscn`, `dude_face_k5_shot.tscn` | `ep2-tripo-mesh-surgery`, `ep2-solid-models`, `see-it-yourself` |
| L5 lake back to sand | `src/episode2/chamber/logans_lake.gd` `adopt_trail` / `return_trail` (~l.1795-1850), `src/episode2/chamber/lake_trail.gd` trail floor (~l.330-350, `_sand_material`) | `tests/ep2_lake_ecotone_test.tscn`, `tests/ep2_fix5_trail_test.tscn`, `tools/ep2_shots/lake_seamless_probe.tscn` | `ep2-world-is-one-place`, `ep2-lake-trail-residuals`, `ep2-logans-lake` |
| L6 Fort Knox leaning | `src/episode2/chamber/ep2_gold_town.gd` ~l.440-470 (`FORT_POS`, `FORT_HILL_H`, the plateau CylinderMesh at `-6` z), `tools/ep2_blender/build_town_kit.py` `Piece("FortKnox")` | `tests/ep2_fort_knox_arc_test.tscn` | `ep2-spatial-fit-proof` |
| L7 move the CLAIM sign | `src/episode2/chamber/auction_road.gd` `_build_wagon` (~l.650-675), `WAGON_MODEL`, `WoodsQuadChamber.CART_SCALE` | `tests/ep2_auction_road_f9_test.tscn`, `tools/ep2_shots/auction_road_ride.tscn` | `ep2-auction-road-f9`, `ep2-spatial-fit-proof` |
| L8 oaks + apples | `src/episode2/extras/auction/oak/auction_oak.gd`, `oak_leaves.png`, `tools/ep2_town/gen_oak_leaf_card.py`, the gate in `src/episode2/chamber/ep2_auction_house.gd` | `tools/ep2_shots/f9_oak_coverage.tscn`, `auction_fork_shot.tscn`, `tests/ep2_auction_road_f9_test.tscn` | `ep2-auction-road-f9`, `ep2-solid-models` |
| L9 guard in the floor | `auction_road.gd` `DOOR_GUARD` (y 0.12), `_build_guards` (~l.704), porch deck height in `src/episode2/chamber/ep2_auction_house.gd`, `src/debug/ep2_spatial_fit.gd` `sole_offset` | `tools/ep2_shots/auction_house_shot.tscn`; reference for soles: `tools/ep2_shots/town_feet_shot.gd` | `ep2-spatial-fit-proof`, `ep2-corpses-lie-down` (same grounding math) |

## Leads (measured 2026-12-17, verify before acting)
- **L5:** K8 lends the trail's whole `_visuals`, its desert floor included, to the lake. Keep the road, firs and bodies behind him (K8
  is also his rule), but never the trail's floor inside the lake's grass: hide or clip the lent floor where the lake's ground is.
  New gate check: with the trail lent, sample the ground colour at the jetty approach and on the grass. It must be green, not sand.
- **L4:** the third try. Capture his exact framing (Dude front-on at ~2.5 m in the stable yard, low sun) on a real **web** export,
  not headless only. Check `Ep2SeamLight` really applies in the Compatibility renderer and the web pack (K1's lesson: a file left out
  of the pack). If the mark is in the mesh itself (a fold or a hole at the lip corner), fix the mesh there, not the light.
- **L6:** put the fort's footprint inside the plateau's top. Either centre the plateau on `FORT_POS` or move the fort to match, then
  measure every wall corner's distance to the top edge (>= 2 m inside) in a gate.
- **L7:** the board belongs on the cart's side, nailed to its body, not on posts in the road. Fasten it to the measured AABB of the
  cart model, not to `_wagon`'s origin.
- **L8:** "fix the trees" is not explained further. Start from his frame: flat, chopped card edges in the crown against the sky.
  Apples = red fruit meshes hung inside the crown (a few dozen, two sizes), plus some on the ground under it. Not floating, not
  through leaves.
- **L9:** the guard's soles must sit on the porch boards (within 3 cm). Ray down from his position for the deck, never a constant.
- **L1:** compare the J4 capture (12-15) with now. If it was fine then, `0377135d` (making the models smaller) broke it. Otherwise the
  weights from `rig_onto_town_skeleton.py` pull the skirt and hair onto the wrong bones. Re-weight in Blender (headless), keep his models.
- **L3:** a code-built box cow cannot pass. Get a real rigged Holstein (Meshy/Tripo image-to-3D + rig, or a CC0 model) with idle,
  graze and walk clips. Keep R2's pasture, friend and solids, and all 53 checks of `ep2_ufo_cow_test`.
