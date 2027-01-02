# Founder note 2027-01-02: the clay bird, and shadows that vanish and come back

| Note | Cause | Now | Gate |
|---|---|---|---|
| "a bird that flew in the forest ... like a piece of clay" | `Ep2Wildlife` drew a capsule with two flat rectangles in one brown | `Ep2Raven`: feathered, skinned raven (856 triangles) built from a plan-view still by `tools/ep2_wildlife/build_raven.py`; it beats, glides, leans into turns, goes round trunks, falls with drag | `ep2_forest_birds_shadows_test` |
| "the shadow being cast is disappearing, and the closer you get it appears fully" | (1) The sun's near shadow zone only knew trees within about 20 m of it; a low sun throws shadows from 60 m and more, so a bare sunlit patch travelled with the player. (2) Shadows ended 70-90 m out. (3) A hard line between the two zones | `Ep2SunShadows`, one setup for all six outdoor rooms: casters up to 200 m sunward, 160 m reach (lake 90, open trail 120), zones blended | the same test, on drawn frames |
| other things without definition | The hay heap and bales beside the cow were a half ball and plain boxes | `Ep2LooseHay`: mound under separate straws | `ep2_ufo_cow_test` |

Top row old, bottom row new: `shadows_walk_to_dude.jpg`, `shadows_woods_and_desert.jpg`. Then `raven.jpg`, `ravens_in_the_wood_and_hay.jpg`.
Measure again: `tools/ep2_shots/shadow_walk_probe.tscn` (its header says how). Draw calls on the walk to Dude: 516-548 before, 531-729 after.
