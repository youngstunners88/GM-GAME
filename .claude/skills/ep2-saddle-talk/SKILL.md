---
name: ep2-saddle-talk
description: Dude (or any rider) talks from the saddle - reins in, turns to Lil Blunt, gestures with his right hand while the left keeps the reins - and his ride never blocks Lil Blunt from mounting another horse. Use for "he should talk whether he is on the horse or not", "delay in mounting the horse", "more gestures / more movement for Dude", or any NPC who may be mid-performance when Lil Blunt arrives.
---

# Talking from the saddle

Code: `ep2_stable_yard.gd` (`can_talk`, `_tick_saddle_talk`, `_room_to_turn`, `mount_candidate`), `ep2_dude_rider.gd` (`attend`, `attend_at`),
`ep2_npc_gesture.gd` (`mounted`, `occupied`, `ONE_HANDED`, `SADDLE_ARC`, `CUES`).

## Rules
1. A performance (his ride) is never a reason to ignore Lil Blunt. `can_talk` measures over the ground (`_gap_to_dude`); in the saddle he sits 1.1 m up.
2. In the saddle: the horse stops, chest and head turn (`attend`), and past `SADDLE_TURN` off his chest the horse steps round, only where `_room_to_turn` allows it.
3. The left hand owns the reins. A two-handed gesture has a one-handed twin in `ONE_HANDED`. Getting on or off, gestures wait (`occupied`); the words do not.
4. The chest turns BEFORE the hands are solved, or the rein hand is dragged off the reins.
5. **Mounting:** `mount_candidate` depends on the horse beside Lil Blunt only. It once refused every horse while Dude rode, which is most of a minute, every other
   minute: that was "a delay in the ability to mount". Never gate the player's verb on an NPC's routine.
6. Every line of his has at least two cues on words it really says. Space them by the first one's hold + 0.3 s or the second starts late; hold at least 0.6 s.
7. Look at the model before naming a gesture: he has no hat, so he salutes.

## Prove it
`tests/ep2_founder_notes_1224_test.tscn -- only=dude,mount` (refused frames must be 0), `ep2_npc_gesture_test`, `ep2_stable_physicality_test`, `ep2_dude_stance_test`.
Pictures of each gesture: `founder_notes_1224_shot.tscn -- mode=saddle`.
