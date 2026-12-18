---
name: ep2-held-dialogue-gate
description: When characters address Lil Blunt at a checkpoint (the auction gate guards, the claim clerk, any NPC who "stops" him), he is HALTED until they finish, and every line is clearly heard over the music. One explicit state machine per talk point - APPROACH, HALTED, TALKING, RELEASED - owned by the room, saved for revisits. TRIGGER on "voices too soft", "music is overpowering", "I rode past while they were talking", "player should not proceed until they're done", any edit to _tick_guards / _next_gate_line / GATE_TALK_S, any new checkpoint dialogue. FIX THE SHIT 7 M8.
---

# Held dialogue gate

## The defect (lead, 2026-12-18, auction_road.gd ~l.801-840)
- `GATE_TALK_S` only STARTS the lines; nothing stops the horse. He rides through at mounted speed while they talk.
- Each line is an `AudioStreamPlayer3D` (`unit_size 9.0`) parented to the guard: its level drops as he moves away, and the road music
  is not ducked under it.

## The state machine (one enum, one owner: the room)
```
enum GateTalk { APPROACH, HALTED, TALKING, RELEASED }
APPROACH  -> HALTED    when s >= GATE_TALK_S (or within R of the speaker): ease the horse to a stop (no snap), face the speaker
HALTED    -> TALKING   next frame: play line 0
TALKING   -> TALKING   next line when the current stream FINISHED (signal, not a timer guess) + a short beat
TALKING   -> RELEASED  after the last line finished (or every speaker is down: then release at once)
RELEASED  (terminal)   movement returns; saved so a revisit never replays or re-halts
```
- While HALTED/TALKING: forward input does nothing, look stays free, weapons stay holstered unless he draws (drawing on them is
  allowed and resolves through the existing `_down` handling: a downed guard says nothing, RELEASED when none remain).
- Show the hold without words on touch (`ep2-mobile-touch`): no key names.

## Loud and clear
- Speech sits ABOVE music: duck the music bus while a line plays (`ep2-voice-duck`), restore after.
- Play the line non-positional or with a near-field unit size while he is halted at <= 6 m; measure the result:
  speech RMS at least 8 dB over the music RMS at his ear (render both buses, measure, put the numbers in the gate).
- Read the unmerged `codex/ep2-dec18-hotel-and-handoffs` commit `5591d377` ("give foreground dialogue priority") first and reuse it.

## Gate (fails on the old code)
Scripted ride toward the arch at full mounted speed: assert he stops before the guards, `gate_said` reaches all lines while his
position moves < 0.3 m, music bus ducked during each line, state RELEASED only after the last `finished`, then he can ride on.
Mutation: remove the halt -> the gate fails.

## Implemented (M8, 2026-12-18)
`auction_road.gd`: `enum GateTalk`, `gate_talk`, `GATE_HALT_S = GATE_GUARD_S - 4.5`, `GATE_SLOW_M 12` (ease), `GATE_JUMP_M 3` (a
teleport past the line is not dragged back), `GATE_SAFETY_S 1` (take + 1 s releases a line whose `finished` never comes: the headless
dummy audio driver never fires it, and neither would blocked web audio: never let a lost signal hold him forever). Hold = `walk_speed 0`
+ push back across the line. Duck through `Ep2Speech.play_3d(..., HEARD_M, AudioManager.VOICE_DUCK_DB)`. Gate `tests/ep2_m8_gate_talk_test`
(11, CI). Tests that teleport the player near the arch must start at/behind `GATE_HALT_S` to hear the guards (`ep2_tommy_grip_test`).
