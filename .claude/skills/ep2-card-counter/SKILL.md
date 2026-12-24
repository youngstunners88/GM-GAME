---
name: ep2-card-counter
description: The trade panel (Rich & Utah, and Dude's Chill Bud patch) shows everything for sale at once as picture cards that are bought with one tap - no scrolling, on a phone too - and wall prices always equal the counter. Use for "scrolling to buy is not smooth", "make each weapon visible and clickable", "prices on the wall are false", adding an item to Ep2ArmoryState.SHOP, or any edit to ep2_armory_shop.gd.
---

# The card counter

Code: `src/episode2/chamber/ep2_armory_shop.gd` (`cards`, `card_rect`, `row_rect`, `_draw_item`, `move_highlight`), `ep2_bud_patch_shop.gd` (same panel, own stock),
`ep2_armory_upstairs.gd` (`price_words`, `refresh`). Prices live in `Ep2ArmoryState.SHOP` and nowhere else.

## Rules
- One card a weapon: name, picture, price; its cartridges are the strip under it. `cards()` pairs them from `SHOP_AMMO`, so a new gun plus its ammunition row makes its own card.
- Nothing scrolls. Three columns, or five on a short screen. Before adding a tenth card look at 667x375: a tap target stays at least 34 units tall.
- A price is always shown. A locked item shows its price AND the reason; an owned gun shows OWNED.
- The turning case and the tabs show only where there is room (`case_shown()`); on a phone the cards' pictures do that job.
- One click buys (`_choose` -> `_buy`); a locked or owned card answers with words and never charges.
- Wall plates: `refresh()` runs while he is inside. A gun he has says YOURS; the rest say what he would pay, in BTC or WBTC.
- A texture drawn with `draw_texture_rect` must be held by a member (`_kept`). `load()` inside `_draw` is freed at once and draws a white box.
- A new card needs a picture: `Ep2WeaponSelector.ICONS`, or a transparent PNG by `founder_notes_1224_shot.tscn -- mode=crate`.

## Prove it
`tests/ep2_founder_notes_1224_test.tscn -- only=prices,counter` (six screens, real mouse clicks on every card), `ep2_armory_chain_test`, `ep2_armory_showroom_test`.
Then LOOK: `tools/ep2_shots/founder_notes_1224_shot.tscn -- mode=counter` at 1280x720, 844x390, 390x844, and `mode=walls`.
