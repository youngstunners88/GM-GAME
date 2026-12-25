# TOUCHES (founder doc, created 2026-12-23 03:34 UTC)

Source: Google Doc `15IS2BagP1oA2tZzJ_B8xJBXAOnSVB15_WN1Tr7Nbog8` ("Touches"). The Drive reader returns its title only; export it as
`docx` to read it. JPEG copies of his 3 images, same framing, are in `images/`. His blue ink is in the images.

State of each item: `touches_state.json` (the only place a state changes). Router: `.claude/skills/ep2-touches-1223/SKILL.md`.
Session entry: `prompts/PROMPT_TOUCHES_2026-12-23_CLOUD_SESSION.md`.

## His words, verbatim

| Id | Image | His words |
|---|---|---|
| N1 | - | "There is an awkward glitch when speaking with Rich as the player is unable to look around" |
| N2 | - | "also rich should start talking about the Sharps before opening the glass so donty delay it" |
| N3 | `images/n3_bartender_hands.jpg` (both of the barman's hands circled, resting on the bar) | "Lets improve the hands of the bartender. Ithink we might have already addressed this and perhaps it didnt ship." |
| N4 | - | "Also lets improve the way the whisky is drunk so that it moves in the right direction" |
| N5 | - | "and if possible for inferno to put down the rifle on the table and grab the whiskey glass. We need to have the sound of the rifle being placed." |
| N6 | `images/n6_mike_dean_at_counter.jpg` | "Lets have more variety in Mike Dean's gestures" |
| N7 | `images/n7_chair_sketch_on_platform.jpg` (a blue chair drawn on the platform, behind him, facing the counter) | "and Make it that he is always seated and only stands when he speaks so when he is done speaking he sits on his chair behind him." / "I love the platform. Keep it and add a chair" |

## Shipped or not, and the cause (audit 2026-12-23, master `ac4ef100`)

Read from the code, the GLBs and the recorded line lengths. Nothing here was run in the engine: capture the fault first, then fix it.

| Id | Status | Cause / lead |
|---|---|---|
| N1 | NEW | `gold_town.gd` `Beat.ARMORY` calls `look_toward(Rich)` and releases it only after the four welcome lines (12.8 s of voice), while the show runs with `blocks_control = false`. `_apply_look_goal` pulls the view back to Rich every frame, so the mouse loses. The comment on `look_toward` in `interlude_base.gd` forbids exactly this. 11 shows in `gold_town.gd` start this way. |
| N2 | NEW | The Sharps talk waits for: the welcome show to end (12.8 s), Rich's walk, `SETDOWN_S` 2.4 s, `REACH_S` 4.6 s (glass open, rifle out). The first `SHARPS_LINES` line is only said when `SHARPS_REACH` ends. |
| N3 | HALF SHIPPED | He is right that it was touched: the arms and hands were thickened (`tools/ep2_motion/thicken_bartender_arms.py`), live 2026-12-22 15:51 UTC (master `e27a4a54`). The hand SHAPE was never fixed: about 185 triangles a hand and no finger bones, so it is a mitten at any thickness. Which build his picture shows is not known. |
| N4 | NEW | `_tick_drink` turns the glass by `Vector3(-1.05 * lift, 0, 0)` in camera space. That sends the rim to z -0.87: away from the eye. He pours it out forwards. |
| N5 | NEW | `Ep2BullHipFire.hold` is 1 whenever Inferno stands, so his right hand is solved onto the rifle grip on top of the `Stand_and_Drink` clip. The glass is parented to that same hand: it cannot reach his mouth. There is no rest place for the rifle and no placing sound. |
| N6 | PARTLY SHIPPED | Gestures shipped 2026-12-22 (`e283170f`, `b67f3328`, on master). Across his two office visits he only ever uses `present`, `explain` and one `point`; `town_cert1_0`, `town_cert1_4` and `town_minister2_10` have none. |
| N7 | NEW | He stands on `MinisterStep` (1.1 x 0.5 x 0.9 m) all the time. His rig has no sitting clip. |
