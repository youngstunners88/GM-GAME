# Inferno's gun goes off (founder, 2026-12-29)

> "If Inferno make the kill the [...] gun needs to actually [...] go off! That didn't occur."

Picture: `before_after.jpg` (the running game, seen by Lil Blunt).

| Cause | Now |
|---|---|
| His timer fired the round, not his gun: a bear that came while he was still alarmed could be shot with the rifle upright in the carry (measured: barrel 87 degrees off the bear) | `Ep2BullHero.gun_on`: the drawn barrel is up and on that bear, or no shot and no kill, on foot and on the quad |
| The flash was a 12 cm dot for 0.05 s, hidden behind his own body, no smoke | `Ep2MuzzleBlast`: flash, light and smoke, bigger the further off he is, always drawn at least once |
| The bear was hit on the same frame as the shot | The bear is hit 0.1 s after it |
| The kick was over in 0.1 s and only his rifle moved | The barrel climbs, his upper body rocks back, about 0.4 s |
| In the browser a 3D sound starts silent and gets its volume a frame later, so on slow frames the crack was lost; it also faded quickly with distance | Two plain players, one per ear: as loud as Lil Blunt's own rifle from the first instant, still clear at 30 m, from Inferno's side |

Gate: `tests/ep2_inferno_gun_fires_test.tscn` (the woods run by themselves; fails on master 9b8ef971). Skill: `ep2-kills-are-seen`.
