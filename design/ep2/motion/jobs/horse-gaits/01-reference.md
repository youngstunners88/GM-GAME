# horse-gaits / 01-reference

Status: measured

## Source and replay

`src/episode2/assets/town/horse.glb`, clip `horse_walk` (1.04 s). Every vertex skinned over one stride; the hoof vertices nearest the ground
move back at a median 0.70 m/s (all four legs 0.69 to 0.70). The stable yard already used 0.693; the lake trail, Logan's Lake, the auction
road, the heist wagon and the getaway used 1.9. The getaway also asked for a clip `horse_gallop` that no horse has.

| Where | Horse travels | Legs covered |
|---|---|---|
| Led to the water, Logan's Lake | 2.2 m/s | 0.8 |
| Ridden, trail and road | 7.0 m/s | 2.6 |
| Heist wagon, top speed | 5.6 m/s | 2.0 |

## Timed beats

Walk: four separate hooves, near hind first. Trot: diagonal pairs with a moment off the ground. Gallop: the outlaws' existing one.

## Targets and constraints

A planted hoof slides under 8 % of the horse's pace (gallop 20 %). Ride speeds, routes, steering, hoof sounds and the stable yard do not change.
No new asset files.
