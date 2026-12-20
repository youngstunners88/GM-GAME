---
name: ep2-auction-hall-aesthetic
description: The look the founder wants for the Gold Rush auction hall, from his target still (a candle-warm 1800s frontier hall, church pews either side of a red carpet aisle, a red-velvet proscenium under THIS WEEK'S CLAIM, hanging oil lamps, trusses, sash windows at dusk). Use before changing anything you can see in the hall, when the founder says the hall "looks cheap", or when grading a hall capture against his reference.
---

# The auction hall's aesthetic

**Target:** `artifacts/episode2-gold-mine/references/founder_2026-12-20_auction_hall/REF_auction_hall_target.jpg`
(Drive folder `13Kjw4pfOr3B-Kp9Rar3AQVpnJzK_mIuv`, `Auctioneer_in_1800s_hall_66ed1082_2K.jpg`). It is the TARGET LOOK
(`ep2-founder-intake` step 5): every hall change is graded against it on one board (`ep2-reference-match-loop`).

## What makes the target read as rich, not cheap
Grade each capture against this list. One "no" is a finding, never a pass.

| # | Element | In the target | Where it lives in the game |
|---|---------|---------------|----------------------------|
| 1 | **Seating** | dark-stained church pews with raked backs, scrolled ends, armrest caps, in rows either side of the aisle | `Auc_Pew` (`auction_house_cad.py` `pew()`), placed on the bench spots in `Ep2AuctionHouse._furnish_room` |
| 2 | **Aisle** | one wide, plain deep-red carpet from the doors to the stage | `grand_dress.gd` `AisleRunner` |
| 3 | **Proscenium** | turned posts on plinths, carved corbels, a paneled header carrying a black-and-gold THIS WEEK'S CLAIM board | `auction_house_cad.py` `stage()`; the sign is painted by the game at (0, 6.5, 23.57): keep the header's centre clear |
| 4 | **Drapes** | red velvet: full back drape, swagged valance with gold fringe and tassels, side drapes tied back | `grand_dress.gd` (`_pleated`, `_swag`, `Valance`) |
| 5 | **Emblem** | the GM disc, gold chain rim, centred on the back drape | `spectacle.gd` `LOGOS` |
| 6 | **Fire** | two braziers in iron bowls on tall stands, either side of the stage | `spectacle.gd` `BRAZIERS` |
| 7 | **Lamps** | brass oil lamps with shades hanging on chains; wall lamps with glass chimneys | `Auc_PendantLamp` (scaled `PENDANT_SCALE`), `Auc_Sconce` |
| 8 | **Roof** | exposed king-post trusses, a planked ceiling, a wagon-wheel chandelier, pennant bunting along the header and across the roof | `building()` trusses, `Twn_Chandelier`, `grand_dress.gd` pennants |
| 9 | **Walls** | weathered horizontal planks, dark dado, tall 6-over-6 sash windows glowing with dusk, paneled doors with casings | `building()` (dado, casings, sash bars) |
| 10 | **Light** | low-key and amber: pools from the lamps, braziers and the stage; the room falls off to brown in the corners; no flat fill | the hall's lights (`_light`); budget: no new OmniLight per object on the web renderer |
| 11 | **Palette** | walnut and honey wood, oxblood red, brass and old gold; no saturated green, no grey | materials `DarkWood`, `Trim`, `Planks`, `Brass`, `RedCloth` |
| 12 | **People** | dressed 1880s townsfolk: hats, frock coats, bustles, seated and standing, facing the block | `seated.gd`, `crowd_extras.gd`, the 13 founder GLBs |

## How to make the hall look more like it
1. **Capture first** (`see-it-yourself`): `xvfb-run -a godot --path . --rendering-method gl_compatibility
   res://tools/ep2_shots/auction_house_shot.tscn -- out=<dir> aftermath`. Frames `a00`..`a01f` are the hall as it stands
   (wide from the doors, the seats, the stage, the pews, a window and its lamps, the proscenium, the bleachers).
2. **Board it**: target | before | after, at the same framing (the wide from the doors matches the reference's camera).
3. **Pick the element** from the table that is furthest from the target, and change only that.
4. **Furniture and architecture go through CAD**, never `BoxMesh` in GDScript: add or improve a builder in
   `tools/ep2_cad/auction_house_cad.py`, then
   `AUCTION_CAD_OUT=<new dir> ~/tools/freecad/squashfs-root/AppRun freecadcmd tools/ep2_cad/auction_house_cad.py` and
   `blender -b --factory-startup -P tools/ep2_blender/build_town_interior_kit.py -- --cad <dir> --prefix Auc_ --out src/episode2/extras/town/auction_house.glb`.
   A new piece `foo_bar` becomes `Auc_FooBar`; place it with `_kit_piece`. `freecadcmd` prints nothing: read the
   `auction_house_cad.json` it writes (triangles per piece, `failed`).
5. **Keep the layout.** Footprints, seat heights and collision are mirrored in `Ep2AuctionHouse` (W, D, STAGE_*, RAIL_Z,
   BLEACH) and `seated.gd` (seat 0.45, depth 0.42, two sitters 0.8 m apart). A new seat uses an old seat's footprint, or the
   crowd, the sitters and the panic runners all move. Run the six auction gates after any change.
6. **Budget.** The hall GLB streams in the extras pack (gate 190 MiB). Coarsen small round parts (LOD 2), cap repeats (a chain is
   11 links, not 22). Note the GLB's size before and after.
7. **Re-grade** on the board. Done means each changed row of the table now reads like the target from the doors.

## Not yet like the target (open)
- The target has rows of pews filling both sides; the game has two rows a side plus three-tier bleachers, because the floor
  between the rail (z 12) and the stage is where the standing crowd and the panic lanes are. More pews = a layout change:
  move the standing crowd first.
- The target's aisle carpet is wider and has no gold border.
- The target's stage front is paneled wood; the game's is a pleated red velvet skirt (`grand_dress.gd` `StageSkirt`) over the
  CAD skirt panels.
