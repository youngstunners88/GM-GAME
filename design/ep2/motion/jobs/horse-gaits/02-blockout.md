# horse-gaits / 02-blockout

Status: built in code, no separate proxy

## Clock and support intervals

One clock, the clip's own; `Ep2HorseGait.drive(anim, speed)` sets its rate from the real ground speed.

| Gait | Ground speed | Stride | Hoof on the ground |
|---|---|---|---|
| Walk (the model's clip) | under 1.1 m/s | 1.04 s | authored |
| Long walk | 1.1 to 2.5 | 0.80 s | 62 % |
| Trot | 2.5 to 4.8 | 0.62 s | 40 % |
| Gallop | over 4.8 | 0.54 s | swept |

## Marker paths

On the ground the sole moves straight back at one speed, 0.40 m either side of the shoulder or hip. In the air it leaves and lands at that same
speed, so there is no scuff at touch-down. The model stands on dead straight legs (0.90 m of leg for a 0.90 m drop), so the body has to ride
10 to 12 cm lower for a stride of this length to reach the ground.

## Comparison

`tools/ep2_shots/horse_gait_shot.tscn` (`old=1` for the former look).
