---
name: ep2-talk-starts-inside
description: No prominent character (Sheriff, Mike Dean, Rich, Dude, the assay giant) speaks to Lil Blunt before he is inside the building and in talking distance, and none holds his feet out of reach. Use BEFORE adding or moving any office, shop, jail or room conversation, its trigger depth, its camera turn or its movement hold in Episode 2. TRIGGER on "speaking to him while he's outside", "can't get close enough", "he just stops at the door", "walks off while they talk", "greet him at the door", OFFICE_ENTER_Z, _kept_near, _listen_until.
---

# The talk starts inside

Founder's rule: he enters the building first. Only then is he spoken to, and only then can he not leave. This replaces every older
"greet him in the doorway" instruction.

## The order, for every indoor talk
1. **Outside** (street, porch, side wall, doorway): a silent turn of the head is allowed. No line, no camera turn, no one-shot flag, no hold.
2. **Inside**: the beat starts from a depth in the room's own frame that clears the door by his body and is in talking distance
   (`_in_room(piece, depth)`, office `OFFICE_ENTER_Z`). Voice, camera, flag and hold all start from that one test. Never OR a second, looser test onto it.
3. **While a line plays** his feet are held, except to walk up to the speaker, to `TALK_R` (`_may_walk_up`).
4. **Until the last line** he cannot step out past `OFFICE_KEEP_Z` (`_office_talk`). Looking round is always free.
5. **After it, or if a fight breaks it**: he is free at once.

Anything that holds him further off than `PRESENCE_R` is a fault: a man across the street does not pin his feet.

Which spot in the room counts as standing before a man: `ep2-stand-before-to-talk`.

## Proof
`tests/ep2_kept_in_talk_test` walks both office visits by side wall, porch and doorway, retreats, goes in, and runs for the door through
every line, twice. `ep2_sheriff_greet_test` and `ep2_sheriff_dropoff_greet_test` time the first line from his being inside. A new indoor
talk gets its own `_office_visit`-style case. Mutation: start the beat from the porch again and these must fail.
