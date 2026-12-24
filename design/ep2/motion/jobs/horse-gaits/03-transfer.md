# horse-gaits / 03-transfer

Status: done

## Mapping and motion owner

`src/episode2/actors/ep2_horse_gait.gd` builds the three gaits on the horse's own bones and `drive()` picks and paces them. The rooms own the
movement; the clips never move the horse. Legs subtract the body's pitch before they are solved (left out, the long walk slid 0.4 m/s).

## Contacts and interruptions

A 0.28 s blend at each change of gait, with 0.35 m/s of hold so a wavering pace does not flicker. Hooves are not locked during a blend.

## Patch and rollback

Rooms changed: lake_trail, logans_lake, auction_road, ep2_heist_getaway, extras/auction/heist, world_routes. Revert the one horse commit.
