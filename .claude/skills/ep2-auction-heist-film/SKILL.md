---
name: ep2-auction-heist-film
description: The Jack Hammer heist film in the auction hall - it plays the moment Lil Blunt steps through the hall's doors, and play resumes in the hall it left - Renegade's five bullet wounds, the crowd cowering, the shot-up stage, the band silent - while Jack and his crew drive off in the two royal carriages parked out front. Use when changing the heist film, its trigger, the aftermath, Renegade's wounds or the carriage getaway.
---

# The auction heist film

## The film
- `film/ep2_heist_film.ogv` (Theora 854x480 24 fps, Vorbis stereo, ~65 s, ~9 MB): the founder's `Jack-Hammer-Heist-COMPLETE.mp4`
  (Drive folder `13Kjw4pfOr3B-Kp9Rar3AQVpnJzK_mIuv`). Re-encode a new cut with
  `ffmpeg -i in.mp4 -vf scale=854:480 -r 24 -c:v libtheora -b:v 1050k -g 48 -c:a libvorbis -q:a 2 -ac 2 -ar 44100 film/ep2_heist_film.ogv`
  and set `Ep2HeistFilm.SECONDS` to its length. `film/` is `.gdignore`d; CI ships it next to the game and the web build fetches it.
- **Trigger:** `AuctionRoadChamber._tick_film` - the hall is built, the auction has not started, and he is `Ep2HeistFilm.STEP_IN`
  (0.6 m) past the front wall. No walk to the stage, no wait.
- **Start:** `Ep2AuctionHouse.film_heist(hammer_men())` stages the aftermath (phase `robbed`). **End:** `_on_heist_film_done`
  stands him on `Ep2HeistAftermath.RESUME_EYE` looking at Renegade, then `film_done()` releases the getaway.
- If the film is not there (headless, or not fetched yet), the visit plays the in-engine auction and theft as before.

## What the film leaves (`Ep2HeistAftermath`, `FILM_FACTS`)
- **Renegade:** at `RENEGADE_MARK`, five wounds (`Ep2BulletWounds.RENEGADE`: right shoulder, left shoulder, left chest under the
  lapel, right lower chest, left belly; film frames ~0:52-1:05). He points at the doors and shouts the wound line, then
  keeps pointing every 7 s until the carriages are gone, then faces Lil Blunt.
- **Crowd:** everyone in `_folk` but the gang and Renegade cowers away from `THREAT` (the aisle, where the gang fired from);
  the band sets its instruments down and cowers too.
- **Hall:** bullet holes in the stage front, the THIS WEEK board, the back wall and the lectern (`HOLE_PATCHES`); gunsmoke under
  the roof for 45 s; the pot (gold box, Bitcoin chest, sack) gone.
- **Gang:** Jack, his driver, the crew and the three men who stood guard outside board the royal palace coach and the state
  coach (`_board_gang`). Two crew run out of the hall to the coach so the player sees them go.

## The getaway (`Ep2HeistGetaway`)
- Routes (house-local) go forward up the hall's east side and away north-east; no U-turns (lamp posts, tents and the porch).
- Each fused carriage mesh has its wheels split into pivots at release (`_split`), and they turn by distance / radius.
  The team walks the track ahead of the carriage, so it never cuts a corner. Hooves and dust while moving.
- The palace leaves `LEAD_DELAY` (2.6 s) after the film ends, on Jack's "Drive!"; the coach follows `FOLLOW_GAP` behind.
  Either one brakes for anyone standing on the track ahead, Lil Blunt included.
- Phase goes `robbed` -> `after` when both are gone; the after-lines play (Lil Blunt, then Renegade's "Fetch the Sheriff!",
  the founder's own take).

## Gates and proof
- `tests/ep2_heist_film_test.tscn` (CI): trigger, facts, wounds, cowering, the getaway (gone, slip, clearance), aftermath, reset.
- Also run the auction gates: hall once, fork, lake road, road F9, new people.
- Captures: `auction_house_shot.tscn -- out=<dir> aftermath` (the hall before, the film's first frame, Renegade's wounds,
  the crowd and band down, the stage, then the carriages leaving from the porch and the yard).

## Open
- Renegade's wound line and Jack's "Drive!" have no recorded take yet (the ElevenLabs keys in this environment were refused);
  they are silent until `node scripts/generate-town-audio.mjs --generate --speakers renegade,jack_hammer` runs with a working key.
