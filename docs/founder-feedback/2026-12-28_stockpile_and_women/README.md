# Founder notes 2026-12-28: the Stockpile and the women

| Note | What was built | Where | Gate |
|---|---|---|---|
| How this man holds and works the shovel | His hands had no finger bones, so they lay flat on the shaft: he and the barrow man have fingers now and grip. The leading hand slides up the shaft as he drives and down as he lifts, the palms stay on it; dirt flies as grit, not smoke | `tools/ep2_forge/add_finger_bones.py`, `yard_shovel.gd`, `stockpile_hands.gd` | `ep2_stockpile_motion_test` |
| The workers are not working well | Shorter rests, quicker walks loaded and empty | `stockpile_workers.gd`, `stockpile_hands.gd` | same, `ep2_stockpile_*` |
| Barrels through the floor; a skill that prevents it | Every prop is lifted onto what is under it (`on_floor`), 12 were sunk; those half off the boardwalk were moved | `ep2_gold_town.gd` | `ep2_props_on_floor_test`; skill `ep2-props-on-the-floor` |
| The giant needs lip sync; set the skill | His mouth had bones that moved no skin: recut. The gate now fails for any speaker without a working mouth | `tools/ep2_lips/`, `ep2_mouth.gd` | `ep2_mouths_test`; skill `ep2-talking-mouths` |
| Some of his gestures are incoherent | Arms laid out anew, one hand talking at a time, a belly laugh | `ep2_talk_arms.gd` | `ep2_talk_arms_test` |
| The picture is not well placed or large enough | The Bond Factory board is 3.3 m wide instead of 2.4, nearer, lower, lit, and he stands beside it | `ep2_shop_fit.gd` | `ep2_assay_bath_test` (38 degrees of his view, 0 of 45 points hidden) |
| The woman's arms, and her friend's | Upper arms reshaped in the models; standing, talking and greeting arms laid out anew for all five women | `shape_arms.py`, `ep2_talk_arms.gd` | `ep2_talk_arms_test` |
| The blackout is rushed; sounds tangled; he yells over her | Her line ends, the door shuts, the lamps go out, black, his yell, the springs, quiet, light, his line, then hers | `ep2_hotel_night.gd` | `ep2_grand_hotel_test`; skill `ep2-one-voice-and-cause` |

Not built: the green slime on her after the blackout. The hotel stays suggestive, never explicit (`ep2-reserve-hotel`, Tone).
