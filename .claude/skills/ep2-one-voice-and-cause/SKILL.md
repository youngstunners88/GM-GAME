---
name: ep2-one-voice-and-cause
description: Two rules for every scene with sound in Episode 2 - one voice at a time, and nothing happens without its visible cause first (a room goes black because the door shut and the lamps went out). Use when building or changing a blackout, fade, night, cut, cutscene or any beat where two people speak, someone shouts, or sounds follow each other; on "rushed", "sounds on top of each other", "he yells while she talks", "why did it go black".
---
# One voice at a time, and the cause before the effect

## One voice at a time
1. The next voice waits for the last one's **real end**: length from the take, plus 0.35-0.6 s of breath. Never a guessed number of seconds.
2. Ask before speaking: `Ep2GrandHotel.quiet()`, `Ep2LbSays.busy(host)`, `AudioManager.is_voice_playing()`. Hold the others: `Ep2GrandHotel.hold_talk(s)`.
3. `at_once` in `Ep2LbSays.say` cuts in. It is for a cry of surprise, not for an answer: an answer passes the other line's length as `wait`.
4. A shout or a loud effect (springs, a slam, a shot) takes a turn like a voice.
5. A person who still has something to say does not walk away from it.
6. Every wait has a longest time, so a take that never reports its end cannot lock the player in.

## The cause before the effect
Write the beat as a chain and give each link its own time and sound. The hotel night (`Ep2HotelNight.Part`):
last word -> breath -> door swings and latches -> lamps go out -> black -> his yell -> springs -> quiet -> light -> his line -> her line.
- The camera is on the cause while it happens: he watches the door shut.
- A fade is never the first thing. What put the light out?
- If a link cannot be shown, it is heard.
- About 0.4-0.6 s between links. Two things in one frame read as a glitch.

## Prove it
- The sequence keeps a list of what was heard and when (`Ep2HotelNight.heard`: name, from, to). The test asks that each one starts after the one before has ended.
- The test steps through and fails when it is darker than allowed with a door open or a lamp lit: `_night_in_order` in `tests/ep2_grand_hotel_test.gd`. Copy it.
- Look at it: `tools/ep2_shots/hotel_night_shot.tscn -- <dir> a|b`, one picture per link from his eye.
