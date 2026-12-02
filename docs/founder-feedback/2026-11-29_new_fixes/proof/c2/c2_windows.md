# C2: windows that read as boarded shut (image09)

**Cause (probed, not guessed).** A ray from the image09 viewpoint through the "boarded" windows hit `Gen_Shelves_Bldg_A`: the General
store's wall of goods stood at z -7.6 with 0.42 m depth, so its plank back reached z -8.02, 2 cm PROUD of the back wall's outside face
(-8.0). The red plank panel in image09 was the shelf's back, on the outside of the building, framed by the back windows. The same
fault: the assay shelves (flush, -8.00), the Certificates shelves (-9.02 vs -9.0), the Saloon's back bar (-12.00), the General store's
floor goods (0.15 m through the side wall) and the jail's broom (through its side wall). Other panes had a fitting right behind them
(the Certificates stove, the Hotel stair, the back bar), so their glass showed only a plank back.

**Fix.** The fittings move in to the inner wall faces (ep2_gold_town.gd `_furnish` rows). The General store and the assay office have no
back windows (a wall of goods has none). Every window gets cream curtains gathered to the sides and a red valance (single quads, cheap);
panes with a fitting right behind them get the curtains drawn. Streamed kit total over master: +90 KB.

**Gate.** `tests/ep2_town_roofs_test` now 47 checks (CI pin): every pane has curtains; in the furnished town no fitting shows right behind
a pane unless the curtains are drawn; no fitting pokes out through its walls. Before: 11 curtain fails, 4 panes behind fittings,
5 buildings with fittings through the walls. After: 0.
