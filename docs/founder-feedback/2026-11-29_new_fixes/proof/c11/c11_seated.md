# C11: fill the hall and seat people

Founder 2026-11-29: "Seat people in the seats ... dress the empty space: lamps, bunting, a lectern, crates of lots, a clerk's table,
standing spectators at the back. Stay within the web frame budget."

- Before: the hall's eight floor benches and both banks of bleachers were empty; everyone stood.
- After (`src/episode2/extras/auction/seated.gd`, streamed): 13 seated - two to a bench on the floor benches, four on the bleachers'
  lower tiers, and the clerk at his desk. Each sits in the bench pose built from his own skeleton (the heist surrey's
  Ep2RanchPose.install_bench: thighs forward, feet on the boards, hands in the lap), facing the block, each on his own breath.
  Every seat is checked at build time against everyone standing or walking (0.75 m), the servers' walks, Jack's way in and out, and the
  hall's twin rule (no same body within 3 m, seated or stood up).
- When Jack takes the pot the audience stands up where it sat (on the boards in front of the bench, or on its tier) and turns to him.
- Dressing from kit pieces already in the pack (no pack growth): the clerk's desk + captain's chair + oil lamp inside the door ("NUMBERS
  TAKEN AT THE DOOR"), three iron-bound lot boxes upstage behind the XAUt claim. Lamps, bunting, lectern and the standing room at the
  back were already there. No new light (web per-object light budget).
- Gate: ep2_lake_auction_road_test 131 -> 134 (CI pin): >= 10 seated with hips on a seat's boards (within 0.14 m) and nobody within
  0.7 m; the clerk at his desk; nobody still sitting after the robbery.

Board: c11_before_after.jpg (left before, right after: benches from the stage side, benches facing the block, left bleachers, the clerk).
