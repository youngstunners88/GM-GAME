# logan-rowing / 02-blockout

Status: done in numbers, no separate proxy scene (the hull is one rigid body)

## Clock and support intervals

One clock, `_time`; one owner of the boat's travel, `_glide()`. Drive is the first 55 % of the 2.7 s stroke. He stays seated and his boots stay on the boards throughout.

## Marker paths

Speed along the bow: `v' = pull - 0.55 v`. Turning: `w' = pull x steer - 0.8 w`. Sideways motion dies at 3 per second. Pull is a half sine over the drive.
Pull 0.68 m/s2 balances the drag at about 0.4 m/s. These are chosen values, not measurements of a real boat.

## Comparison

See 04.
