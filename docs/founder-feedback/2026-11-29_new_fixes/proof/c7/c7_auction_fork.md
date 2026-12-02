# C7: the auction where the map says it is, and seen from far off

**Map vs world (measured, tests/ep2_auction_fork_test).** World north is -z (the town inset). Before: Dude's -> Logan's Lake 40 deg
(map 88), town -> lake 27 deg (map 71), and the auction road left the LAKE due west (lake -> hall 269 deg, map 198) - on the map it forks
off the lake trail a third of the way from Dude's and runs south-east.

**Founder's call (2026-12-02):** the map is right; fix the world (option a: the fork) and the town -> lake bearing too.

**Fix.**
- The lake trail's survey is turned 50.7 deg about the ranch yard's gate (the gate and yard unchanged): Dude's -> lake 88 (map 88),
  town -> lake 65 (map 71). Ambushes and the green band are placed by distance along the road, so it is the same ride.
- The auction road forks off the trail at s 172 (34% of the way; the map 27-34%), bearing 135 (map 133), signposted "AUCTION GROUNDS >";
  the branch is drawn in the trail and the town. The road room shares the trail's axes (a translation only): riding onto the branch is one
  cut, same place, same gaze; walking back off it arrives on the trail at the fork. Lake -> hall 191 (map 198), town -> hall 96 (map 100).
- The lake no longer has a road (no hand-over, no terrain cut); its post reads "< AUCTION: TRAIL FORK"; Logan, re-recorded in his own
  voice: "The auction's back down the trail - take the fork south, you'll see their smoke." A run loaded at the lake builds the trail when
  he rides off the shore (no dead end).
- Seen from far off: two cook-fire smoke plumes (46 m, shader-driven, their own gentle aerial haze instead of the desert fog that hides
  everything at 400 m), four gold/red pennant poles, two lamp globes at the gate. From the fork the grounds are already in view (the
  trail shows the built road ahead, as the lake used to). Firs, desert scrub, an ambush man's cover and the road's own scatter keep off
  the branch and the trail.

**Gates.** ep2_auction_fork_test 15 (CI pin); ep2_world_routes_test (40, rewritten for the fork); ep2_playtest_dude_test (71, the
auction preset now rides lake -> trail -> fork -> road). Board: c7_auction_from_far_off.jpg (from the fork, then every 100 m).
