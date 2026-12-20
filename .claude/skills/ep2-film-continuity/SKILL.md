---
name: ep2-film-continuity
description: The logic for handing a pre-rendered film back to the game so the world is the one the film left behind - wounds, damage, fear, where everyone is, what was taken, who is leaving and how. Use when a film (heist, cutscene, founder video) starts or ends in a playable room, when the founder says "for continuity" / "must still be frightened" / "should have the bullet holes", or when a character's state differs between a film and the game.
---

# Film -> game continuity

A film is a promise about the world. When play resumes, every fact the film showed is still true, and every fact it did not
show behaves as it would in the real world (`ep2-world-common-sense`). The player must never see the world "reset" behind the film.

## The five questions (answer each in code, then in a gate)
1. **What did the film change that he can SEE?** Wounds, holes, smoke, broken or missing props, open doors.
   Put each on the thing itself: wounds on the person's bones (`Ep2BulletWounds`), holes on the surface that was hit.
2. **How does everyone FEEL?** Fear does not stop when the film does. Nobody stands easy, chats or plays music after a shooting.
   Frightened people crouch, cover their heads and tremble (`Ep2CowerPose`); the seated stand up first; servers drop their trays;
   musicians set their instruments down (`band_play.gd` `set_down`).
3. **WHERE is everyone?** Each character is where the film's last shot put him, or somewhere he could have walked to in the
   film's running time, never back at his pre-film spot. Characters the film sent out of the room are not in it.
4. **What was TAKEN or MOVED?** Props the film removed are gone (hidden and marked away), and their glints and keys too.
5. **What HAPPENS NEXT?** The film's last action carries on in the engine at the same pace: a getaway drives off for real
   (`ep2-vehicles-move-real`: wheels turn with the ground, teams lead, nobody is run through), a wounded man points and calls out.

## The pattern
- **Stage at the film's START, not its end.** While the film covers the screen, set the whole room to the film's final state:
  one `stage()` call (`Ep2HeistAftermath.stage`). When the film ends, `release()` only starts what moves. Nothing pops in
  when the black lifts.
- **One table of facts.** Keep a `FILM_FACTS` dictionary (fact -> what the film shows) and a `facts()` that measures each one
  in the live room. The gate asserts every fact; a new film adds its rows.
- **Snapshot and restore.** `stage()` records every person's spot, yaw and clip; `reset()` puts them, the props, the holes,
  the wounds and the instruments back (a retry replays the room).
- **Hand the player back on the film's last frame:** stand him where its last shot looked from, looking where it looked; the
  room holds still while the black fades (`_film_fade`).
- **Headless gates never wait on the film** (`Ep2HeistFilm.path()` is `""`): the gate calls the film's start and end hooks itself.
- **Voices** for the after-lines go in `assets/town-audio.json`; a founder-supplied take goes in as a recording
  (`work/town-voices/recordings/<id>.mp3` + `.source.json`), never re-voiced.

## Gate checklist
- every `FILM_FACTS` row true right after staging;
- the wounded carry the film's wound count, at the film's spots;
- >= 90 % of the room's guests are cowering, and still cowering while the next action plays;
- the moving thing moves for real (slip < 15 deg, clearance >= 0.6 m from anyone standing) and finishes;
- a reset clears every change.

Worked example: `ep2-auction-heist-film`.
