---
name: ep2-stand-before-to-talk
description: An NPC starts his scene only when Lil Blunt stands before him inside the room - never from round the outside, behind the building or the floor above - and he stops when Lil Blunt walks out on him. Use for "he talks when I walk around the building", "should only speak when I am in front of him", any new _in_room / distance trigger for a story beat, or a talk that runs on to an empty room.
---

# Stand before him to talk

**The fault it came from:** `gold_town.gd` `_in_room(piece, depth)` tested the front and the sides of a building but not its back, so walking behind the Armory
counted as "inside" and Rich's scene began through the wall.

## Rules
1. A room test has four walls: `lp.z < depth and lp.z > -footprint_depth and absf(lp.x) < half_width`. Use `_in_room`; do not write a new one-sided test.
2. A talk needs its own place, not just the room: `_before_rich()` = in the room, on the right storey (`_player_pos.y`), within reach of the spot before the counter.
3. The same test starts the beat, shows the [E] prompt and opens the trade, so they cannot disagree.
4. He walks out: the sentence in the air ends, the next one waits (`Ep2ArmoryIntro.customer_in_shop`), and it goes on from there when he is back.
   While he waits he does not hold the floor (`has_the_floor()`), or everybody else in town stays silent.
5. Welcome lines carry `skip_if` for "he left".

## Prove it
`tests/ep2_founder_notes_1224_test.tscn -- only=rich`: walk a ring round the building, behind it included, and count beats and lines; stand upstairs over him; step
in front; walk out mid-talk; come back. Take the back wall out of `_in_room` and the first check must fail.
