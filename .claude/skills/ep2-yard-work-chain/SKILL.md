---
name: ep2-yard-work-chain
description: The Stockpile ore line as real work: the pickaxe man chips dirt off a gold rock, the sledge man lifts THAT rock and breaks it, pieces go to barrow, scale, bin. Use for "the interaction is too fake", "he needs a pickax", "he should lift the gold rock", a tool that lands on its side or misses, a new job in the yard, or a man of the yard who gets stuck.
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# One man's work is the next man's material

| Step | Who (job id) | Code |
|---|---|---|
| Rock rolls to the foot of the heap, caked in 8 lumps of dirt | - | `yard_rock.gd` `roll_in` |
| One lump off per blow of the pick | `stacker` (the job id is old; he is the pickaxe man) | `yard_pick.gd`, `stockpile_hands.gd _stacker` |
| Calls him over; he walks to it, lifts the same rock, carries it to the block | `breaker` | `stockpile_workers.gd` `to_heap`, `lift`, `to_block`, `_rock_ready` |
| Five blows, four pieces | `breaker` | `swing`, `_blow` |
| Pieces to barrow, scale, bin | `loader`, `hauler`, `weighmaster`, `carrier` | `stockpile_workers.gd`, `stockpile_ore.gd` |

## Rules
1. **A step starts on the last step's result**, never on a timer. If a man is down, say what happens without him (`_rock_ready`).
2. **Aim the tool, do not place it.** `yard_swing.gd` reads both palms along the man's own Sledge clip and finds when the tool's `tip`
   reaches `crown`; he then stands where that point meets the work. A new swung tool = a new `tip` in the tool's frame. The striking side
   is the tool's +z. A sledge head modelled along x needs the quarter turn in `_sledge_at`, or it lands on its cheek.
3. **Keep the same node** from hand to hand (copy the basis too), so nothing swaps or jumps.
4. **Room:** no path node within 1.1 m of a swung tool; the swing waits while Lil Blunt is near (`way.too_near`).
5. **Tempo:** measure who waits with the way gate (`only=work`); each man under 50%, five boxes banked in five minutes.
6. A man held up for 5 s plans again (`_other_way`). Do not cure a stuck man with a longer test limit.
7. On an alarm the tool comes down in his hands (`keep`) and his body belongs to `yard_fright.gd`.

## Gates (run four at a time)
`ep2_stockpile_pick_smoke_test`, `ep2_stockpile_test`, `ep2_stockpile_life_test`, `ep2_stockpile_way_test`, `ep2_stockpile_fright_test`,
`ep2_stockpile_wounds_test` (`only=hits|held|errand|jail|rollback|voice`, `only=work part=0/4..3/4`).
Look: `tools/ep2_shots/stockpile_crew_shot.tscn -- <dir> founder,pick,smoke,push 22,30,62` (`founder` is his own angle).

## Hands on tools
A body with 24 or 28 bones has no fingers: its hand stays flat on the tool whatever `reach(..., hold)` asks for. Before giving a man a tool, run
`python3 tools/ep2_forge/add_finger_bones.py <body>.glb` (`--check` shows what it finds), import, and look at the hand close up. Gate: `ep2_stockpile_motion_test`.
