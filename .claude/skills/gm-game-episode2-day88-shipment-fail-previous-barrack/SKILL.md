---
name: gm-game-episode2-day88-shipment-fail-previous-barrack
description: When bears/Hammer fully take or tip the day-88 shipment past recovery, restore Lil Blunt to the previous ridge barrack checkpoint so the player is never left downstream of a stolen crate.
---

# Shipment lost: back to the barrack before

| Lost in | He is put at | Crate |
|---|---|---|
| Gate 1 | barrack 1 | abreast of him or just past |
| Gate 2 | barrack 1 | same |
| Gate 3 (up to the dock) | barrack 2 | same |

- **Code:** `src/episode2/chamber/river_cover.gd`: `_package_lost` -> `barrack_before(g)` -> `_retry_gate(fallback_crate_s(g))`.
- **He gets back** three hearts and the rounds, wear and purse he had when that barrack's gate opened (`_gate_marks`).
- **The crate** is never upstream of him: `fallback_crate_s` takes the gate's start or his overlook, whichever is farther down.
- A lost Shipment is the only thing that lowers the gate. **His own death replays the gate he is in** (`_downed`).
- A tipped crate he can still haul back with the rope is not lost.
- Gate: `tests/ep2_day88_fallback_test.tscn`. It also holds the raft and ridge men's stances.

## The men (same test)
`RAFT_ROLES` gives each raft man a role; `PRONE_POSTS` names the ridge men on their bellies. Poses: `src/episode2/actors/ep2_rifle_stance.gd`.
A bullet tests `stance_capsule`, so a new stance needs a row in `BODY` and in `CHEST`.
