---
name: ep2-npc-gestures
description: World-aware speaking gestures for Episode 2 story NPCs (Sheriff, Minister Mike Dean, Dude) - pointing at real places, hands on head, presenting the license wall. Use when an NPC should point, present or react with his hands while talking, or when a gesture aims wrong, clips, or fires on the wrong words.
---
# Ep2 NPC gestures

- `src/episode2/actors/ep2_npc_gesture.gd`: one SkeletonModifier3D over the playing clip. Kinds: point, point_quirky, present, explain, head.
- `CUES`: line id -> gesture, aim, the words it lands on, hold. Timing is estimated from the words' place in the text.
- Aims are `GestureAim_*` Marker3Ds: `GoldTown._build_gestures()` and `Ep2StableYard._build_actor()`.
- Triggers: `GoldTown._speak(id)`, `Ep2StableYard._emit_next_line()`, `GoldTown._minister_shock()` (before the prayer).
- `Ep2TownFolk.gesture_yaw` turns the body when the aim is past the arm's arc. Walking, kneeling, riding or drawing drops the arm.
- Rigs: Sheriff 15 bones and Mike Dean 20 (no fingers); Dude 65 (fingers curl). An unrigged fallback body gets no gesture.

## Prove it
- `tests/ep2_npc_gesture_test.tscn` (pinned in CI): words, places, aim error, return to rest, shock before prayer.
- `tools/ep2_shots/npc_gesture_shot.tscn -- out=.farm/gestures only=<line id>` under xvfb: look at every picture. The aim test reads bones; only a picture (or a weight check) shows a mesh that does not follow them.
- An arm that stretches into a sheet is a skin fault: see `tools/ep2_motion/free_sheriff_arms.py` (weights) and `fit_minister_rig.py` (joints and weights).

## Add a gesture
Add a row to `CUES`, a marker if the place is new, re-run both. For a new speaker: `Ep2NpcGesture.install(folk, aims)` and call `play_line(id)` where his line starts.
