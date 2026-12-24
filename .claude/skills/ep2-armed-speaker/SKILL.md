---
name: ep2-armed-speaker
description: Inferno (or any man with a long gun) standing and talking reads as a person - rifle down at his side in one hand, face clear, free hand gesturing, eyes on Lil Blunt - and his raised arm shows no bright patch. Use for "he looks incoherent when he stands and speaks", "improve how Inferno drinks", a rifle across a speaker's face, a statue who talks, or a pale / tan patch on a bent limb that is not in the texture.
---

# The armed speaker

Code: `ep2_bull_speak.gd` (gestures, head), `ep2_bull_hip_fire.gd` (`easy`), `ep2_bull_hero.gd` (`at_ease`, `_hide`), `ep2_bull_bar.gd`, `gold_town.gd` (`_bull_speaks`, `_tick_bull_route`).

## Standing and talking
- `at_ease` + standing still -> `easy` runs 0..1: the rifle swings to his left side, the right hand comes off it. Walking, aiming, riding or the bar takes it back.
- At the bar he keeps both hands on the rifle until it is laid down; at ease again only after he has drunk and picked it up.
- `Ep2BullSpeak.CUES`: line id -> gesture, aim, the words it lands on, hold. His hand must be free (`hand_free`), otherwise the gesture is dropped, never late.
- Rooms opt in with `hero.at_ease = true` each tick and set `speak.listener`. The hideout and the lift do not yet: their gates pin the two-handed carry.

## The patch on a raised arm
A bright, hard-edged patch that is black when drawn unshaded is LIGHT, not paint. Do not touch the texture. Draw three pictures: unshaded, normals as colour, facets as
colour. On Inferno the underarm folds when the arm comes up, its bone-blended normal faces away from the viewer, and a lamp behind him flares on it.
`ep2_bull_hide.gdshader` turns such a normal back to the visible side. Lowering the specular only hides it and flattens his sleeves to pure black.

## Prove it
`tests/ep2_founder_notes_1224_test.tscn -- only=inferno`, `ep2_bar_drink_test` (`--fixed-fps 60`), `ep2_inferno_grip_test`.
LOOK: `founder_notes_1224_shot.tscn -- mode=stand|sleeve`, `touches_shot.tscn -- mode=drink eye=player`.
