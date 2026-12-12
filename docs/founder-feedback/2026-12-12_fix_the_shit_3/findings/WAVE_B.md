# FIX THE SHIT 3, Wave B: the repeats (H13, H10, H2)

Not founder-verified. Boards: `docs/captures/fix-the-shit-3/h13/`.

## H13: "some of hammers men on top of the ridge need to have winchesters. i stated this before so if it didnt ship make sure!!!"
**What was live:** G10 (12-09, LIVE in build 2026-12-09-0bcece1) did put six men on the ridge top, Sharps and Winchester in turn
(`Ep2HammerLoadout.RIDGE`). Captured on the real session path (`tools/ep2_shots/fts3_capture.gd mode=h13`): all six stand there,
three with the rifleman's baked lever rifle.

**Why he does not get Winchesters (found by playing it, not by reading):** an idle run on the ridge, logged every 10 s
(`tests/ep2_ridge_winchesters_test`): through the whole run only ridge:0 (a Sharps man) ever fired. The Winchester man 63-69 m away
(inside his 75 m reach) and a Sharps man 6-12 m from Lil Blunt stayed in "watch" for 150 s. `_step_watchers` gives the "guns on him
at once" slot (`shooters_at_once`, 1 at the first gate) to the first ready man in list order, and ridge:0 was always ready first when
the shared gap ran out. So the Winchester men were there but never shot at him.

**Also:** the Winchester they held is the stick baked into `hammer_rifleman.glb`: thin, dark, short, reads as a pistol through the scope.

**Fix:**
- `river_cover.gd` `_step_watchers`: the man who has waited longest with a round ready takes the next turn (`wait`, `next_up`); the
  G10 "one gun at a time early, more by gate" cap is unchanged.
- `ep2_hammer_loadout.gd` `arm_long_gun`: a Winchester man holds the real 1886 (`assets/winchester_1886.glb`, main pack) on the baked
  rifle's line, butt on the butt plate, as the Sharps men hold the Sharps; the baked stick is cut out of both poses. A dead man drops it.
- `river_cover.gd` `_tick`: a ridge built before the streamed rifleman mounted gets its men on the next step.

**Honest note on the look:** at low ready, seen from 22 m, the 1886 is still a thin line on screen (board). The difference he will
feel is that they now shoot at him.

**Gate:** `tests/ep2_ridge_winchesters_test` (8 checks, pinned). Mutation-checked: list-order turns (2 FAIL), the baked stick
(3 FAIL), no late spawn (1 FAIL). The other ridge gates stay green (day88_range, newshit_p3, hammer_pursuit, river_cover,
no_forced_swap, lake_auction_road, lake_exits: 472 checks).
