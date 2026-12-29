# World landmarks

One frame: the **town's**. +x is east, +z is south, metres. The lake trail's frame is the town's less `Ep2LakeRoad.ORIGIN` (-13, 0, 1230); the
auction road's is the trail's less its fork (`AuctionRoadChamber.trail_xform()`); the lake's is `Ep2LakeRoad.lake_xform()`. Change the
constant that owns a place, never a copy of it.

| Place | Where (town frame) | Owner | Drawn by |
|---|---|---|---|
| Street | x -8..8 or so, z 1412..1447 | `LAYOUT` table in `ep2_gold_town.gd` | the town; lent to the trail |
| Donkey trough, farmer's stop | (-25.5, 1453.9) | `Ep2FarmerTrip.PARK` | the town |
| Dude's yard, start of the lake trail | (-13, 1230) | `Ep2LakeRoad.ORIGIN` | the town and the trail |
| Fork to the auction | about (152, 1204) | `Ep2LakeRoad.fork_point()` | the trail |
| Claim office bar | 130 m down the auction road | `AuctionRoadChamber.CLAIM_S` | the trail (early), the auction road |
| Auction house porch | (432.3, 1482.7), facing back up its road (yaw 45 degrees) | `Ep2SharedFacts.AUCTION_PORCH_S` | the auction road (real hall); the trail (`Ep2AuctionEarly`); the town (`Ep2AuctionFar`) |
| Lake, trail mouth | about (483, 1212) | `Ep2LakeRoad.lake_xform()` | the lake; its copy on the trail |
| Mesas | 16 beside the way, 6 to the south | `Ep2GoldTown.mesa_transforms()` | town, trail and woods from the same list |

## What can be seen from where
- Auction house: from the town's open east side (437 m), from the whole trail, from its own road. Buildings hide it inside the street, and
  the hills round the lake hide it at the shore: looked at on 2026-12-29 with the hall in place.
- No mesa stands on the line from the town to the hall (`VIEW_FROM`, `VIEW_CLEAR_M`) or within 24 m of a road.
- See it yourself: `tools/ep2_shots/auction_sightlines_shot.tscn` (`room=town|trail|lake`).
