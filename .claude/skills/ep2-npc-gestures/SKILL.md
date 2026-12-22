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

## Status 2026-12-22: WIP, NOT visually checked, NOT shipped
1. Render every cue under xvfb (see `tools/ep2_shots/town_beats_shot.gd`, `stable_yard_shot.gd`): palm direction, HEAD_* offsets, walls (Sheriff in the jail).
2. Add a test: each cue's words exist in its line, the drawn arm is within ~10 degrees of its marker, arms return, shock precedes kneel. Pin it in export-game.yml.
3. Run `ep2_stable_yard_test`, `ep2_gold_town_test`, `ep2_town_law_test`, then `scripts/ship-to-master.sh`; update STATUS.md; confirm the itch BUILD.
