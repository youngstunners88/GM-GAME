---
name: ep2-auction-heist-film
description: The Jack Hammer heist film in the auction hall - it plays the moment Lil Blunt steps through the hall's doors, and play resumes in the hall it left - Renegade's five bullet wounds, the crowd cowering, the shot-up stage, the band silent - while Jack and his crew drive off in the two royal carriages parked out front. Use when changing the heist film, its trigger, the aftermath, Renegade's wounds or the carriage getaway.
---

# The auction heist film

## The film
- Two copies of the founder's `Jack-Hammer-Heist-COMPLETE.mp4` (720p H.264, ~65 s; Drive folder `13Kjw4pfOr3B-Kp9Rar3AQVpnJzK_mIuv`):
  - `film/ep2_heist_film.mp4` (720p, ~34 MB): what web players see. The browser plays it over the canvas (`Ep2HtmlVideo`), so the
    engine decodes nothing. Re-encode a new cut from the original, never from a shipped copy:
    `ffmpeg -i in.mp4 -c:v libx264 -preset veryslow -tune film -crf 19 -g 48 -pix_fmt yuv420p -profile:v high -level 3.1 -c:a aac -b:a 160k -movflags +faststart film/ep2_heist_film.mp4`
  - `film/ep2_heist_film.ogv` (854x480 Theora): desktop runs, headless tests and browsers without H.264:
    `ffmpeg -i in.mp4 -vf scale=854:480 -r 24 -c:v libtheora -b:v 1050k -g 48 -c:a libvorbis -q:a 2 -ac 2 -ar 44100 film/ep2_heist_film.ogv`
  Set `Ep2HeistFilm.SECONDS` to the film's length. `film/` is `.gdignore`d; CI ships both next to the game.
- The overlay covers the canvas: anything drawn by the engine is hidden while it plays, so the skip hint and touch SKIP button are
  the overlay's own. Fullscreen keeps it on top through the popover layer.
- **Trigger:** `AuctionRoadChamber._tick_film` - the hall is built, the auction has not started, and he is `Ep2HeistFilm.STEP_IN`
  (0.6 m) past the front wall. No walk to the stage, no wait.
- **Start:** `Ep2AuctionHouse.film_heist(hammer_men())` stages the aftermath (phase `robbed`). **End:** `_on_heist_film_done`
  stands him on `Ep2HeistAftermath.RESUME_EYE` looking at Renegade, then `film_done()` releases the getaway.
- **It always plays:** while the film is here or on its way and unplayed (`film_owed()`), `Ep2AuctionHouse.film_owed` keeps the auction
  and the robbery from starting, so a shot at the grounds cannot use up its cue, and Renegade cannot be shot. A retry (`_on_setup`) owes
  it again. The download starts with Episode 2 (`ep2_entry.gd`), right after
  the art pack, and is tried again after 1, 2, 4, 8, then every 15 s until it is in (`Ep2HeistFilm.RETRY_AFTER`); the visit holds up to
  `WAIT_MAX` (30 s) for it once he is inside. A missed film prints `[VIDEO] heist film: MISSED` in the browser console.
  A browser with H.264 never waits: a film that has not finished downloading is streamed.
- **Pitfall:** the headless gate and the live playtest never fetch or decode this file: the gate points `force_path` at it and the playtest
  plan calls the aftermath directly. Only `scripts/ep2-heist-film-web-probe.mjs` proves that players see it.
- Only without the film (headless, or the film still missing after the wait) does the visit play the in-engine auction and theft.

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

## The music: "Hammer's Men" carries on
- The film's song is `extras/music/ep2_hammers_men.ogg` (the founder's `Hammer's Men.mp3`, cashmoney, 113 s). It starts
  `Ep2HeistFilm.SONG_AT` = 11.13 s into the film (measured by cross-correlating the song against the film's soundtrack, r 0.6-0.87).
- `_tick_film` sets `continue_track` + `song_video_offset` on the film, so `Ep2VideoFilm` resumes the song where the film's picture
  stopped (53.96 s into the song at the end, earlier on a skip). `_heist_song_on` keeps the hall score from fading it out.

## The chase to the train
- The gang drives for a rail stop north-east of the hall (`Ep2HeistGetaway.STATION`, rail along X at `RAIL_Z`); the train stands
  at the platform with steam up from the start, visible from the porch. Carriages stop there; they never vanish.
- Pace on open ground follows him: 9.5 m/s when he is within 30 m, easing to 5 m/s when he is 110 m back.
- After the film he walks out and mounts at the hitching rail (`Mount up [E]`). **That ends the episode** (founder, 2026-12-22): the
  horse gallops off along the gang's track by itself, round the hall (`_ride_after_gang`), for `CHASE_END_S` (2.5 s), then the room resolves with
  `chase_begun` and the card reads "TO BE CONTINUED... Lil Blunt rides after Jack Hammer." over the last frame.
- The arrival rule "get down at the rail" is off while `_chase_t` >= 0, or he is put back on foot the frame after he mounts.
- If he runs to the train on foot instead (`at_train`, 30 m), the episode ends there the same way.
- Capture: `auction_house_shot.tscn -- out=<dir> chase` (in the saddle, then the ending card).
- Hall phase `robbed` -> `after` once both carriages are past the grounds (`left_yard`), so the after-lines play while he chases.

## The getaway (`Ep2HeistGetaway`)
- Routes (house-local) go forward up the hall's east side and away north-east; no U-turns (lamp posts, tents and the porch).
- Each fused carriage mesh has its wheels split into pivots at release (`_split`), and they turn by distance / radius.
  The team walks the track ahead of the carriage, so it never cuts a corner. Hooves and dust while moving.
- The palace leaves `LEAD_DELAY` (2.6 s) after the film ends, on Jack's "Drive!"; the coach follows `FOLLOW_GAP` behind.
  Either one brakes for anyone standing on the track ahead, Lil Blunt included.
- Phase goes `robbed` -> `after` when both are gone; the after-lines play (Lil Blunt, then Renegade's "Fetch the Sheriff!",
  the founder's own take).

## Gates and proof
- `node scripts/ep2-heist-film-web-probe.mjs <url>` (CI, on the build that ships): real browser, first 4 requests refused, the picture must move.
- `node scripts/ep2-film-cut-web-probe.mjs heist <url>`: freezes over 120 ms at the cut and while it plays.
- `tests/ep2_heist_film_test.tscn` (CI): trigger, staging in slices, facts, wounds, cowering, the getaway (gone, slip, clearance), aftermath, reset.
- Also run the auction gates: hall once, fork, lake road, road F9, new people.
- Captures: `auction_house_shot.tscn -- out=<dir> aftermath` (the hall before, the film's first frame, Renegade's wounds,
  the crowd and band down, the stage, then the carriages leaving from the porch and the yard).

## Nothing heavy at either end of the film
- The hall is staged behind the picture, `FILM_STAGE_MS` a frame (`Ep2AuctionHouse.stage_more`; every loop in `Ep2HeistAftermath.stage`
  and the wheel split pause on `Ep2Slice.due()`). Add new staging work the same way. `film_heist(men)` without `sliced` does it at once.
- At the end the last picture holds while the hall's first view is drawn into a hidden view (`_draw_hall_behind_film`), then the song
  carries on and the picture lifts.

## The hall's five standing extras
- `crowd_extras.gd` loads `extras/people/auction_guest_{bidder,lady,youth,matron,elder}.glb` (Meshy, built by
  `tools/meshy/auction_crowd_batch.py`, each with its own Idle/Talk/Bid/Cheer from the Meshy library on its own rig) and falls
  back to the MPFB figures only when a file is missing. The aftermath cowers them too (`Ep2HeistAftermath._guests()`).

## Open
- Lines added to `assets/town-audio.json` must go in `lines`, not `lines_pending_rerecord`: the generator only records `lines`.
- **The train chapter is postponed (founder, 2026-12-22).** Still his to decide: who attacks the train, Jack Hammer's fate, where the
  stolen gold and Bitcoin end up. Do not build it until he reopens it.
