---
name: ep2-apple-oaks-read-from-road
description: The auction grounds' landmark trees are HUGE, ROUNDED crowns full of clearly visible RED APPLES, judged from the founder's own viewpoint (riding up the road to the hall at dusk), not from apple counts in code. TRIGGER on "trees" + "apples" at the auction, "huge rounded", "how many times must I tell you", any edit to auction_oak.gd / oak_leaves.png / gen_oak_leaf_card.py. FIX THE SHIT 7 M7 (4th ask: F9 12-09, F9 round 2, L8 12-17, M7 12-18).
---

# Apple oaks that read from the road

## Why L8 failed (measured 2026-12-18)
`auction_oak.gd`: `APPLE_R 0.12`, up to 84 apples hung "from branch joints UNDER the leaf mass" + 14 windfalls. From his frame (road,
30-60 m, dusk backlight) the apples are sub-pixel and hidden inside a dark crown. The crowns are lopsided flat card clusters,
not round. The gate counted apples in code, so it passed while he saw none. **Count what he sees, not what exists.**

## The spec (his words, every time): huge, rounded, red apples
- **Huge:** crown diameter >= 16-20 m, total height >= 14 m, trunk girth to match; they frame the hall gate.
- **Rounded:** a full dome silhouette. Build the crown as a filled volume (layered spherical shells / many overlapping leaf clumps
  around a dome, or a real CC0 apple/oak tree model: `ep2-polyhaven-assets`), no flat card edges against the sky, no gaps that
  show cards edge-on. Rounded from the road AND from the side.
- **Red apples:** many, on the OUTSIDE of the crown, where the eye is: 150-300 per tree, radius 0.10-0.14 m but bright saturated red
  (unshaded-ish or with a little emission so dusk does not turn them brown), clustered so they read as fruit at 40 m. Plus a ring of
  windfalls on the ground under each crown. No apple floating, none inside a branch.
- Keep F9's rule: no LOD pop as he rides up.

## Gate: measured on HIS frame
Render `tools/ep2_shots/f9_oak_coverage.tscn` / a new shot at his framing (image `m7_auction_oaks_apples.jpg`, road, dusk):
- crown silhouette roundness: area / (pi * r^2) of the crown mask >= 0.75, aspect 0.8-1.25;
- crown width in px >= the width in his image x 1.3;
- red pixels (R > 150, R > 1.8 G, R > 1.8 B) inside the crown mask: at least N clusters (count connected blobs >= 3 px), N >= 40 per tree;
- the same three at noon light.
Mutation: the 12-17 oak -> fail. A green apple-count assertion alone is not a gate.

## Proof
Board: his image | our capture, same framing; plus a 20 m close-up showing apples on the outside of the crown.

## Implemented (M7, 2026-12-18)
- `auction_oak.gd`: `_build_crown` = one oblate dome (`CROWN_R 11`, up 9.4, down 6.4, centre 13.6 m), `SHELL_CARDS 470` Fibonacci-even
  + `INNER_CARDS 130`, each card shaded by the dome normal. Crossed card pairs were tried and dropped: the across-card reads edge-on as
  brown streaks. Apples: `APPLE_R 0.18`, `APPLES_MAX 300` in 2-3 clusters on the dome's outside (`_dome_point(dir, 1.0-1.05)`), stems
  to a leaf spur recorded in `_twigs`, emission 0.9 so dusk keeps them red. `crown_floor` is read by the shot to split trunk from crown.
- Shot + gate share `tools/ep2_shots/m7_oak_read_shot.gd measure()`. Masks compare against ONE frame with no oak at all (the leaves sway
  on shader TIME, so "hide one oak" diffs both). Gate `tests/ep2_m7_oak_read_test.tscn` needs xvfb, wired in CI (24 checks).

## Greener, fuller, layered (2026-12-23, "the trees are better but can be improved")
- One dome read as a flat brown ball. `_build_crown` now fills the dome with 21 overlapping boughs (`BOUGHS` tiers), each lit on top and shaded
  underneath, over a dark core. Buried cards are skipped; three-sided last twigs pay for 80 cards a bough inside the 6000 triangle budget.
- Brown at dusk came from a dark leaf card under orange light: brighter card (`tools/ep2_town/gen_oak_leaf_card.py`) plus `keep_green` and
  `through` in `lake_foliage.gdshader` (off for every other tree). `keep_green` also undoes the back-face normal flip that made pale or brown cards.
- Board `docs/captures/auction-road-corrections/oaks_before_after.jpg`.
