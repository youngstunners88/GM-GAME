# Founder notes 2026-12-27: the ladies, the bathhouse, the Assay Office, the Stockpile

| Note | What was built | Where | Gate |
|---|---|---|---|
| She sits through the bed | The bed is 13% lower, seats moved off the foot rail and up onto the quilt; a cloth shader lays skirts over the mattress | `ep2_hotel_guest.gd`, `bed_cloth.gdshader` | `ep2_grand_hotel_test` (hip joints 0.11-0.14 m over the quilt) |
| She taps the bed, "don't be shy"; he approaches: blackout, his yell, bed springs | `PatBed` clip and three lines; the night starts when he comes to the bed; 7.2 s, ends by itself | `ep2_seat_pose.gd`, `ep2_hotel_night.gd` | same |
| One, two or all three | Works for any number; the third seat no longer sits on the foot rail | `ep2_grand_hotel.gd` | same |
| The 0.5 BTC girls: same blackout, then one goes to wash | Daisy walks down, over the street, washes, comes back | `ep2_bath_trip.gd` | same |
| The other hotel becomes a wash station (FreeCAD) | BATHHOUSE: tubs, screens, boiler, basins, towels, steam | `tools/ep2_cad/bath_assay_cad.py`, `ep2_shop_fit.gd` | `ep2_assay_bath_test` |
| A giant in the Assay office, Gold Bonds, pictures, no way behind | 2.5 m assayer, nine recorded lines, wall-to-wall caged counter, his three pictures | `ep2_assay_office.gd` | same |
| The shovel man | Legs, hips and grips rebuilt; palm to shaft 25 cm before, under 8 cm now | `yard_shovel.gd`, `crew_man.gd` (`brace`) | `ep2_stockpile_motion_test` |
| The smoker and the others | Weight shifts over still feet, ash taps, a free hand that does things | `yard_smoke.gd`, `crew_man.gd` (`_stand`) | same |
| The foreman pushes him | Two warnings, then both hands; one warning after that, harder each time; no health lost | `yard_way.gd` | `ep2_stockpile_way_test -- only=shove` |
| Lil Blunt reacts | 14 new lines | `ep2_lb_says.gd` | all of the above |

Not built: the girl's face covered in green slime. The game's hotel stays suggestive, never explicit (`ep2-reserve-hotel`, Tone).
Bond facts come only from the founder's "Gold Bonds, the Bond Factory and community burns" sheet; no payout is promised.
