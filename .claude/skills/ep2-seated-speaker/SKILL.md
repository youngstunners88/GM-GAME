---
name: ep2-seated-speaker
description: An Episode 2 character who sits on a chair by default, stands up to speak, and sits back down when he is done - first case Minister Mike Dean on his platform behind the certificates counter. Use for "always seated and only stands when he speaks", "add a chair", "sits on his chair behind him", or any sit/stand cycle tied to dialogue.
---

# Seated, stands to speak

**Built 2026-12-23** for Mike Dean: `src/episode2/actors/ep2_seat_pose.gd` (clips posed from his own stand; any rig with hips, spine, legs and arms),
`ep2_seated_speaker.gd` (the state machine: `speak(seconds)`, `leave(then)`, `arrive()`), `gold_town.gd` `_build_minister_corner` (one builder for both rooms),
gate `tests/ep2_minister_chair_test.tscn`, pictures `touches_shot.tscn -- mode=office eye=side|player visit=1|2`. Trap: a clip that ends before the next one starts
drops him to his rest pose for a frame, so StandUp and SitDown hold their last pose for a second.

## The place (certificates office, building-local metres)
`MINISTER_DESK` (0.6, 0, -5.7), facing the counter (+z). Platform `MinisterStep`: 1.1 wide, 0.5 high, 0.9 deep, so only 0.45 m behind his mark.
The counter top is 1.125. The shelves stand at z -8.42.
- Founder: "I love the platform. Keep it and add a chair". Keep its height, wood, width and front edge. The chair goes on it, behind him, facing the counter
  (`docs/founder-feedback/2026-12-23_touches/images/n7_chair_sketch_on_platform.jpg`).
- Chair: `Twn_Chair` (tall back, no arms, seat 0.46, sitter faces +z). Not `Twn_DeskChair`: seated, his shoulders are 7 cm over its armrests, so his arms cut through them.
- It is about 0.56 deep and does not fit in 0.45 behind him. Extend the platform's BACK edge only, as far as the chair's back legs need plus 5 cm. All four
  feet on wood, the back clear of the shelves.
- Two builders make this corner: the chamber, and `build_office_stand_ins()` for the woods' view through the open door. Change both, or the
  hand-over shows him pop. Share one function.
- The chair joins the room's blockers; his walk home ends in front of it.

## The motion
His rig has 20 bones named `Thigh.L`, `Shin.L`, `UpperArm.L` ... and no sitting clip. `Ep2DrinkPose` looks for Mixamo names and returns false on him without a word.
Needed: `SitIdle` (loop, small breath), `StandUp`, `SitDown`, each about 0.9-1.2 s, made the way his Run and Kneel were (`tools/ep2_motion/clips_minister.json`,
`retarget_bvh.py`, licensed mocap; `ep2-rest-aware-retargeting`), or posed from his own rest if no take fits.
- Standing up: feet back, lean forward, hips over feet, then up. Sitting: he feels for the seat and lowers; the hips land on the chair, not through it.
- His feet stay on the platform. His coat must not cut through the seat. His hat stays on.
- He is 1.65 m tall. Check from `OFFICE_SPOT` that head and chest show over the counter when he sits.

## The state (one owner, one enum)
`Seat { SEATED, RISING, STANDING, LOWERING }` in the chamber, beside `_minister_task`.
- RISING starts with his line, on the same frame as the voice. The audio never waits for the body.
- STANDING while his run of lines lasts, including the gaps between them and Lil Blunt's replies. He must not bob between sentences.
- LOWERING about 0.8 s after his LAST line, once his arm is down (`Ep2NpcGesture.drawn() == ""`).
- A new line while LOWERING turns it round from where he is. No snap.
- Gestures ride on standing clips only (`Ep2NpcGesture.STANDING`), so a cue during RISING is cancelled. Hold the first cue until he is up.
- He turns his head to follow Lil Blunt while seated; his body stays square to the chair.

Leaving the chair for other reasons, each from any seat state: the panic run after the draw, kneeling by the body, walking home (`"at_desk"` -> LOWERING), the law and
being shot at (`ep2_protected_retaliation.gd`), save and load, revisit. He stands first, then goes. If the streamed rig is missing, the static statue stays
standing and no chair cycle runs.

## Prove it
- Film: walk in, he rises on "Bull sent you", speaks, sits. Then the second visit. From the counter and from the side in the founder's picture.
- Checks: seated on entry before he speaks; up within 1.3 s of the first word; one rise and one sit per run of lines; hips within 4 cm of the seat; feet within 2 cm of the
  platform; no step over 3 cm a frame; panic from SEATED leaves the chair with no clip through the counter; stand-in and chamber copies match in pose and place.
- Existing: `ep2_gold_town_test`, `ep2_npc_gesture_test`, `ep2_sheriff_greet_test`, `ep2_interior_visible_test`, `ep2_protected_retaliation_test`.
