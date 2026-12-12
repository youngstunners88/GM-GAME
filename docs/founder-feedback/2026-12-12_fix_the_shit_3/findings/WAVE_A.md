# FIX THE SHIT 3, Wave A: what we broke (H8, H3, H6)

Not founder-verified. Boards: `docs/captures/fix-the-shit-3/h8/`, `h3/`, `h6/`.

## H8: "Now I cant leave logan's lake after mounting!!!!"
**Cause (found by riding it, not by reading):** the 2026-12-10 "solid signposts" change (commit `c61a0d9d`) bent the shore path's
edge round every signpost as if each board stood on the water edge, pushing him LEFT of it. The LOGAN'S LAKE board stands on the
cabin edge at z -4, between the shore and the trail mouth. Heading out he was shoved off the path into the cabin yard, whose fence
put him back at z 6: the lake had no way out at all, mounted or on foot, first visit or any revisit. The gate that pinned the bend
(`ep2_cargo_hill`) only walks north of z 17, so it never passed that board.

The prompt's lead (`_can_leave_for_auction()` + the `road_parked` flag) was real but smaller: since C7 (the auction road forks off
the trail) that flag only made the signpost tell a rider in the saddle "Mount your horse first". Removed too.

**Also found while gating every route:**
- A run continued at the lake after day-88 builds the trail at its lake end; riding back down it rebuilt a NEW first-visit lake over
  the real one (Logan's greeting again, the day-88 state gone). The trail now hands him back to the same lake.
- Riding up the overlook path after day-88 ended at an invisible wall (the ridge route was on foot only). The one horse now goes up
  onto the ridge with him and comes back down with him.

**Fix:** `logans_lake.gd` `_collide` bends the edge on the board's own side; `_can_leave_for_auction` has no `road_parked` lock;
`lake_trail.gd` `_lake_in_world`; `world_routes.gd` carries the lake's horse on the ridge revisit.

**Gate:** `tests/ep2_lake_exits_test` (83 checks, pinned in CI): every lake entry (first visit, loaded at the lake, back from the
trail mounted and on foot, back from the auction road, the ridge's day-88 end and its revisit) x every exit (the trail mouth mounted,
on foot and with the horse dead; the ridge road on foot and mounted; the auction road through the trail fork), driven through the
real session; handed on within 60 s, never a teleport, input never locked. Mutation-checked four ways: the old bend (10 FAIL), the
`road_parked` lock (2 FAIL), the lake-end trail rebuild (7 FAIL), the on-foot-only ridge (2 FAIL).

## H3: "Why did you fucking change the bordchart."
**Cause:** our commit `0b55aa41` (2026-12-09) swapped the first-person Borchardt for the held-C93 file while Q-G3 ("which
Borchardt?") was still open. That broke our own "nothing changes until he picks" rule.

**Fix:** the first-person Borchardt is byte-for-byte what it was before `0b55aa41` (the gun file in the Remington's glove, image1
of 12-09); nothing else in that commit was code. Q-G3 stays open (`findings/founder_questions.md`).

**Gate:** `tests/ep2_weapon_consistency_test` (pinned) gains an H3 check; mutation (re-apply `0b55aa41`): 4 FAIL. Board:
`h3/h3_borchardt_before_after.jpg` (his screenshot, master, now, his image1).

## H6: "no pause transitions ... and no changing of weaponary. The player has to make that decision on their own!!!"
**Every forced change found and removed:**
- the ridge put the Sharps up on arrival (`river_cover.gd` `_on_setup`, an old "mountain cover weapon" lock: overridden);
- `Ep2ArmoryState.acquire` took up every Winchester, and any new gun while he held the pick by choice: now only into empty hands;
- a checkpoint retry (ridge gate, lake trail, woods quad) restored the checkpoint's gun: now his rounds come back, his hands stay;
- the cart legs lent the Remington and never gave his own choice back: handed back when the leg ends.

Kept (the only take-up the story does for him): the hideout puts his very first rifle into empty hands.

**Pauses:** the whole lake -> ridge -> river -> dock -> home -> trail -> auction road path has four room hand-overs; each one loses
0 frames of input, with no fade and no card. The only stretch without control on that path is the 7.5 s Shipment push at the lake
(the push, then a cut-away to the outflow). It is not a hand-over; it is reworked with H11 (his arms on the push) in the Logan job.

**Gates:** `tests/ep2_no_forced_swap_test` (12 checks, pinned; a scripted player with his own Remington and a ridge shooter
`tests/ep2_ridge_bot.gd`; 0 weapon changes, worst hand-over 0 frames; mutation: the ridge's forced Sharps fails it at the
hand-over frame). `tests/ep2_weapons_test` gains 8 H6 checks (mutation: 5 FAIL). Gates that pinned the old behaviour were moved to
the new intent, never deleted: `ep2_river_cover_test` (the Sharps is taken up by his own key there), `ep2_personal_armory_test`
(a retry keeps his hands).
