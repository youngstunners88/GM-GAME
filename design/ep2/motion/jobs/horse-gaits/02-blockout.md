# horse-gaits / 02-blockout

Status: built in code, no separate proxy

## Clock and support intervals

One clock, the clip's own; `Ep2HorseGait.drive(anim, speed)` sets its rate from the real ground speed.

| Gait | Ground speed | Stride | Hoof on the ground |
|---|---|---|---|
| Walk (the model's clip) | under 1.1 m/s | 1.04 s | authored |
| Long walk | 1.1 to 2.5 | 0.78 s | 62 % |
| Trot | 2.5 to 4.8 | 0.58 s | 40 % |
| Gallop | over 4.8 | 0.52 s | 21 % |

## Marker paths

On the ground the sole moves straight back at one speed, 0.36 to 0.43 m either side of the shoulder or hip. In the air it leaves and lands at
that same speed. The first version kept the body level: it had to ride 10 cm low and he walked crouched on bent knees. A horse rises over a
straight leg, so each end of the body now goes up over its planted leg, and the builder lowers him only as far as the hooves need.

## Comparison

`tools/ep2_shots/horse_gait_shot.tscn` (`old=1` for the former look).
