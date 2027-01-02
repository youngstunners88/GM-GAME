# The ride after Jack Hammer

Beats by distance along the gang's track (256 m), not by clock. Tests: `tests/ep2_hammer_chase_variety_test.tscn` (49 checks: mounting at once and mounting late), `tests/ep2_heist_film_test.tscn`.

| Beat | Where | What he sees |
|---|---|---|
| A | rail | film ends, he mounts, the gang is already built behind the film |
| B | 55-100 m | the gold Tommy man, a black-suited Tommy man and an outlaw close in round him |
| C | 50-140 m | the black suit with the Winchester comes at him and goes by; a river veteran comes at him, turns and rides along; another comes up from behind |
| D | 137-202 m | the gang's wagon comes in from the range and runs beside him: driver, shotgun-seat man, Sharps man inside |
| E | 158 m on | guns silent past the cemetery until 184 m, last shots before 206 m, then the station |

Pictures: `player_view.jpg` (from the saddle, in order), `cast_close.jpg` (review camera).

Found and repaired: the three guard models have their legs weighted to the hips only, so legs stayed straight on a horse (now re-weighted on the chase's own copies; the shared files are untouched); riders went through a royal carriage (0.97 m) when he mounted at once, and through the cemetery sign; the objective changed to "get to your horse" during the ride.

Measured: saddle contact under 0.05 m, wagon seats and boots 0.000 m, nearest pass between two bodies 0.28 m, nearest roadside object 0.53 m. Draw calls +4 to +14 percent, triangles +9 to +31 percent against the same view without the added men.

Known limits: the player's bullets pass through the riders; existing cast used, no new paid asset; not seen in a browser or on a phone.
