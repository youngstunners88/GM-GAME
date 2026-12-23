---
name: ep2-river-run-escort
description: The Day-88 ridge fight as ONE continuous escort (founder 2026-12-14, J10) - bears and Hammer's men are alive and fighting for the whole time the Shipment is in the water, never woken by the player reaching a checkpoint; boulders in the river physically stop the Shipment until he shoots them apart, and one log jam across the river must be shot through. Use for river_cover.gd waves, the director, river obstacles, the Shipment's flow. TRIGGER on "ridge fight", "continuous", "checkpoint activates", "persist while the shipment moves", "rocks block the shipment", "wood across the river", "shoot the rocks".
argument-hint: "audit | director | obstacles | gate"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# The river run is one escort

His words (J10): "The ridge fight is much better but you still dont understand. It needs to be continuous. Right now the bears are
activated by the player arriving at the check point!!! NO!!!! They and hammer's men need to persist while the shipment moving.
Lets actually have it that the rocks that are in the river actually block the shipment from flowing so that the player must shoot
them to brake them and we can have one point where wood has been placed across the river from and needs to be broken by being
shot." History: G10 (12-09), H12 (12-12, `92530c7c`, gate `ep2_ridge_persists_test` - kept bears coming *between* gates, but the
waves are still released per gate).

## Implemented 2026-12-14 (J10, not founder-verified)
- `GATE_AT` + `_gate_start_s(g)`: gate g begins when the CRATE reaches its river point; `gate_log` records [gate, crate s, his position].
  The old `_tick_run` "drop to the next ledge overlook" trigger and the eddy waits are gone; `_hold_s()` = the next standing block, else
  the dock (DOCK still needs the last wave down: Utah does not work the crane under fire).
- `OBSTACLES` [kind, river z, hits]: boulders at z 50 / 166 / 221 (6 hits, two fixed flank rocks close the gap) and the jam at z 107 (8).
  `_build_obstacles`, `damage_obstacle` (Sharps 2), `_obstacle_stage`, `_break_obstacle`, `_restore_obstacles_after` (a retry replays
  its gate), `_obstacle_on_ray` (NOT in `shot_line`: that list is permanent). Sounds `rock_hit` / `rock_break`
  (`tools/ep2_audio/synth_river_hits.py rock_hit rock_break`).
- `attack_log` (per second: bears swimming at / on the crate + hooked rafts + every arrow, round and swipe at him).
- `tests/ep2_ridge_bot.gd` follows the gate's overlook and shoots a pinned block ("block" target).
- Gate `tests/ep2_river_run_escort_test` (13 checks; the overlook-trigger mutation fails 6). Board `docs/captures/fix-the-shit-4/j10/`.
- Q-J10 (default built): the waves stay per stretch of river (released by the Shipment, not all at once at launch: ~20 bears stepping
  from the first second would cost frame time); the director fills between them.

## What was wrong (verify in `src/episode2/chamber/river_cover.gd`)
The structure is gate-indexed: `GATE_NAMES` (LAUNCH POOL, THE BEND, DOCK APPROACH), `WAVES := [4, 7, 6]`, `_tick_activation`,
`_spawn_far_bank_and_rafts(g)`, `_spawn_ridge_bear(g)`. Anything keyed on `g` that is triggered by **the player's** position or
overlook is the fault. Map every spawn/activation trigger first: what fires it (player position, Shipment progress, timer)?

## The design
1. **One clock: the Shipment.** From launch to the dock, the threat is driven by the Shipment's progress along the river spline
   and by time, never by where Lil Blunt stands. Gates stay as places on the river, not as switches.
2. **Everyone is already there.** Bears on both banks and Hammer's men on the ridge are spawned (or streamed in out of sight) at
   launch and act all the way down: they track the Shipment, attack it, attack him, take cover, reposition. A director keeps
   pressure continuous (no stretch longer than ~10 s with nothing attacking him or the Shipment), with peaks at the gates.
3. **River boulders block the flow.** Several rocks across the channel (the existing ones in the river where possible) stop the
   Shipment against them (it bumps, turns, waits - physically, not a scripted halt). Each is shootable: hits crack it (visible
   stages + debris + sound), a set number of hits (Sharps counts more) breaks it, the pieces sink or wash aside, the Shipment
   carries on. Bears and men use the stop to attack: waiting is the danger.
4. **One log jam.** At one point (the bend is the natural place) timbers lie across the river; shots splinter them (stages), the
   last hit breaks the jam and the current pulls the Shipment through.
5. **Readable**: a blocked Shipment is obvious from the ridge (it sits against the rock, water piles up); no HUD instruction text
   beyond the existing style; never a forced weapon (H6), never a pause.
6. The retry rule (`docs/founder-feedback/2026-11-04_day88_river_cover.md`) and Utah at the dock stay.

## Gate (`tests/ep2_river_run_escort_test.gd`)
- With the player **parked at the launch overlook and never moving**, bears and Hammer's men still attack along the whole run
  (assert attacks per 10 s window > 0 for every window until the Shipment stops at an obstacle or reaches the dock).
- No spawn/activation is a function of player position (instrument the spawn calls; assert none fires on a player-entered area).
- The Shipment stops at each boulder and the log jam until broken; breaking it resumes flow; shooting is the only way through.
- Mutation: restore gate-triggered waves -> the parked-player check fails.
Capture a board: the Shipment against a rock, the rock breaking, the log jam before/after, a ridge man firing mid-run.
</content>
</invoke>

## The bears come out of the wood (2026-12-22)
- `Ep2RiverWood` grows both banks (brush hedge 9-12 m from the centre line, firs behind). Every river bear starts at `hide_spot`, never on
  the open bank: `_bear_from_wood` -> `go` = lurk (trees shake, `brush_rustle`, birds) -> wait -> charge -> flank (if the Shipment is far) ->
  leap -> `swim` -> `board` in a hold of his own. Bow bears: lurk -> shift -> stand (side-on, `aim_pitch`) -> loose -> shift again.
- The wind is kept low on purpose so a shake reads; `ridge_bears_film.tscn -- parts=stir` measures it. Firs cast no shadow on the bank (a
  bear in it could not be seen). Never spawn past an unbroken block: a swimmer cannot get through it.
- Gate `tests/ep2_ridge_emerge_test`.
- With the haul (`ep2-shipment-haul-rope`): `_wade` switches a bear between swimming and his own feet at the water's edge, so he hauls in the
  river, walks the crate up the bank, and one killed on land lies there instead of sinking.
