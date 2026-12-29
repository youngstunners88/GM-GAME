---
name: ep2-continuity
description: Continuity and consistency for Episode 2 - build each event from what already happened and from who is what to whom. Use before building or changing any event, line, hand-over between rooms, horse, body, wound, weapon, preview of a place ahead, save or retry, and when the founder says "continuity", "it changed back", "he must acknowledge", "why can't I shoot them from here", "after what just happened".
---

# Continuity: the world remembers, and so do its people

Source: Tim J. Smith, "The Attentional Theory of Cinematic Continuity" (Projections, 2011), which the founder asked to have built in.
Its finding: continuity is not in the set, it is in the viewer. He assumes the world goes on by itself until something he is **attending
to** contradicts it. Then he has to work out what happened, and the illusion is gone.

## What the paper means for this game
| The paper | Here |
|---|---|
| He tracks only 3 or 4 things, those he looks at | List them for the event: what he rides, holds, aims at, who speaks to him. Those must be perfect. Background can slip |
| Place and movement are matched first, looks second | Carry position, facing and speed over a hand-over, then identity: the same horse, man, wound |
| Every cue asks a question and must be answered at once | A glint: a man is there. A shot: something is hit. A sound: its source is that way. No cue without its answer |
| Cut on movement; exits and entrances match | Hand over while he moves, same direction, same side, with sound running across |
| Emotion and story outrank geometry | A person who ignores what just happened breaks more than a rock out of place |

## Before building: the seven questions
Write the answers in the brief (`ship.py job`) in one line each.
1. **What just happened** that he saw or did? What is now different (dead, wounded, taken, paid, owed, burnt, open)?
2. **Whose is it, and what are they to him?** (table below)
3. **Who knows?** Those who saw it or were told react. Nobody else does.
4. **What would he say or do about it?** Lil Blunt is chill and cheeky: one short line that names the thing and its owner.
5. **What can he see from here?** What he can see he can shoot, hear and later reach, and it is still that way when he gets there.
6. **Where does each changed fact go next?** Follow it through every row of the hand-over list.
7. **What would contradict it?** Search the lines, prompts, objectives and toasts of the next rooms for words that are now false.

## Who is what to whom
| | To Lil Blunt | So |
|---|---|---|
| Jack Hammer and his men | enemies who hunt him and the Shipment | taking their things is a joke at Hammer's cost; they never help |
| Dude | sells and cares for horses, a friend | his horse dying matters; it is "Dude's horse" only while it is Dude's |
| Logan | runs the lake, mends horses for a price, wary of guns | he sees the wound and whose horse it is |
| Inferno Bull | his partner | kills for him in plain sight, never takes his credit unseen |
| Rich and Utah | partners in the Shipment and the guns | they ask about the cargo first |
| Sheriff, Mike Dean, townsfolk | the law, the minister, bystanders | they fear shooting and remember it |

Story facts that are locked: `ep2-fort-knox-arc`, `lore/CONTEXT.md`. If this table and a lock differ, the lock wins; fix the table.

## One fact, one home
A fact about him or the world lives in **one** saved place (`Ep2ArmoryState`, or `GameManager` for money), never in a room, a static
variable or a handoff alone. Rooms read it on entry.

**The hand-over list.** A changed fact must survive all of these; each has broken it before or can:
1. a room **built early** (off screen, before the fact changed): apply the fact in `_on_setup`, not only in the build;
2. a room **parked** and visited again: apply it on return (`arrive_from_trail`);
3. a **picture of a place** (`preview_ridge`, `preview_lake`, `preview_road`: copies without scripts): act on the real room, then update the copy;
4. **save and load**: `snapshot()` / `restore()`, with a safe default for older saves;
5. **retry**: back to the state the attempt began in, not to the state at the start of the game;
6. a **film**: `ep2-film-continuity`.

**Lines need facts.** A line that is only true sometimes gets a row in `Ep2WorldFacts.LINE_NEEDS`; choose with `fitting()`, guard with
`allows()`. "Dude's horse needs water" is not said on Hammer's horse.

## Worked example: Hammer's horse (gate `tests/ep2_continuity_test`)
- Happened: Dude's horse was shot dead, he took a rider's horse, itself shot once. Whose: Hammer's. Says: "Hammer's horse, my ride. Thanks,
  Jack! Sorry about the bullet, girl."
- Fact: `armory.take_horse(coat, FROM_HAMMER, wounds)`. Every room with a horse calls `Ep2HorseCoat.wear_his(_horse, armory)`.
- Next: Logan is offered a wounded horse to mend; after Dude's swap it is Dude's again.

## Worked example: the men on the ridge
- From the DAY-88 RIVER sign he sees Hammer's men, so the Sharps must reach them. They were a copy. The round is now tested in the ridge room
  (`man_seen_from_lake`), the real man dies there, the copy is refreshed, and the body is there when he climbs up.
- Proof of "see it = hit it": `tools/ep2_shots/continuity_shot.tscn -- case=ridge` counts each man's visible pixels and compares it with the shot line.

## Gate
- Change the fact **after** the next room is built, then enter it. A test that builds the room afterwards proves nothing.
- Check save, retry and return, and one wrong case (a shot over his head, an older save).
- Put the old behaviour back once: the gate must fail.

Related: `ep2-one-horse-one-world`, `ep2-film-continuity`, `gm-game-location-continuity`, `ep2-npc-reality-awareness`, `ep2-world-common-sense`.
