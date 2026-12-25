---
name: ep2-logan-fishing-process
description: Logan's boat-to-fishing process at Logan's Lake (founder 2026-11-28) - oars lift, ship along the gunwales and stay in view, he leans down and takes the rod off the bottom boards, casts over his shoulder with a physical line, waits, gets a bite, strikes, reels and casts again; the reverse chain before he rows again; his walk on planted boots, stepping in and out over the stern, and rowing home when called ashore; and Logan already fishing (never reset to rowing or the shore) when Lil Blunt comes back from the ridge after day-88. TRIGGER on "Logan walks badly", "gets into the boat", "cast his rod", "call Logan ashore", "oars teleport", "oars vanish", "rod pops in", "goldfish mode", "Logan fishing", "Logan's boat", "Logan rowing", "return from the ridge / Hammer's men and Logan", or any edit to src/episode2/actors/ep2_logan_skiff.gd.
---

# Logan's fishing process (no teleports)

Brief: `PROMPT_EPISODE2_LOGAN_FISHING_RETURN_HUGE_FISH_2026-11-28` (founder). Lock still holds: `design/ep2/lake/LOGANS_LAKE_LOCK.md` -
Logan fishing is **ambient flavour**; Lil Blunt investigates liquidity and never casts, catches or carries a fish.
The comedy beat on top of this is `ep2-lake-fish-gag`.

## Where it lives
- `src/episode2/actors/ep2_logan_skiff.gd` (`Ep2LoganSkiff`) - the whole routine. States
  `MOORED -> WALK_TO_BOAT -> BOARD -> ROW -> SETTLE -> FISH -> UNSETTLE -> ROW ...`, and home again `ROW_HOME -> LAND -> WALK_HOME -> MOORED`.
  **Enum order is load-bearing**: append, never insert.
- `src/episode2/chamber/logans_lake.gd` - `_reset_skiff()`, `_skiff.advance(delta, may_depart)`, `call_ashore()` / `release()` in `_tick`.
- Body: every seated, boarding and landing pose goes through `_put_body()` (`Ep2ContactRig`: hips on a point, boots on theirs, palms on
  what they hold). Each is a pure function of one clock, so LAND is BOARD run backwards.

## Walk
`Ep2StrideWalk` (heel, flat, toe-off) at `WALK_SPEED`. His supplied clips only key the bones that move in them, so `_key_whole_body()` adds
rest keys: without them his legs stay frozen in the last stride whenever he stops. `_rest_hands()` turns his palms to his thighs.

## Boarding (`_pose_boarding(c)`, 5.6 s)
Stands at the dock's edge, right boot over the stern, left boot after it, turns round on small steps, hands to the gunwales, sits, takes
the oars. The boat dips and rolls under him.

## Rowing (`_row`, `_glide`)
Only a pulling blade drives or turns the boat; water drag slows her (`DRIVE_PULL`, `GLIDE_DRAG`, `TURN_PULL`, `TURN_DRAG`). She moves where her bow points.
Never set her position toward a waypoint or snap `rotation.y`: change `_way` / `_spin`. Numbers: `tools/ep2_lake/rowing_probe.tscn`;
film: `logan_routine_shot.tscn -- mode=row`; job notes: `design/ep2/motion/jobs/logan-rowing/`.

## Singing (`_tick_song`, `hush`)
Once each time he rows he sings `logan_boat_song`, his own voice on the tune of "Row, Row, Row Your Boat": 11 s, one line to a stroke, the first
word as the blades go in (`SONG_LEAD`). `STROKE_SECONDS` and the take belong together: change one, re-make the other (`tools/ep2_song/README.md`).
He waits while anybody talks (`may_sing`, set by the lake) and breaks off for any spoken line or when called ashore. Film with sound:
`logan_routine_shot.tscn -- mode=sing`.

## Settle (`_apply_settle(t)`, forwards for SETTLE, backwards for UNSETTLE)
| t (s) | step | what must be readable |
|---|---|---|
| 0 - 0.7 | `SETTLE_LIFT_END` | blades come up out of the water, palms still on the oar grips |
| 0.7 - 1.9 | `SETTLE_SHIP_END` | oars swing in (`SHIP_YAW`) and lie along the gunwales - **they stay visible** |
| 1.9 - 3.2 | `SETTLE_HANDS_END` | he leans down, eyes on it, and his right hand closes on the cork; left hand on the gunwale |
| 3.2 - 4.6 | `SETTLE_RAISE_END` | the rod comes up with that hand |
| 4.6 - 5.2 | `SETTLE_SECONDS` | left hand on the reel's crank, the float drops to hang from the tip |

## The fishing cycle (`_fish_c`, 22 s)
Cast (back over the right shoulder, pause, snap, release at `CAST_RELEASE`), wait with nibbles, bite at `BITE_AT` (float goes under), strike,
reel with a turning crank and pumping rod, breathe, cast again. The float is a weight on a line (`_step_line`): it swings, flies
ballistically to `_cast_mark()`, rides the water, comes when he reels. Every second cast has a fish on that throws the hook by the boat.
He fishes `FISH_CYCLES` casts then rows on, or for ever with `hold_fishing`.

## Called ashore
`call_ashore()` from any state: he finishes what his hands are doing, stows the rod, rows to `HOME_BEND`, spins the boat with one oar
forward and one back, backs in to the mooring, steps out and walks to his mark. `is_ashore()` says he is free; `release()` lets him go.

## Return from the ridge
`after_day88` with a sound horse -> `start_fishing_now()` at `FISH_SPOT`, line already out, `hold_fishing = true`. With a shot horse he is
ashore waiting for it (skill `ep2-lake-trail-residuals`, `Ep2HorsePatch`), and rows out to fish once it is mended.

## Rules
1. Never `hide()` an oar or the rod, never `show()` the rod/line in a single frame. Any new pose is another window on the timeline.
2. Oars only come back out via UNSETTLE. Leaving the water is only via `call_ashore()`.
3. No fishing gameplay, no fish item, no LP numbers at the lake (out of scope by lock): the fishing is Logan's.
4. Keep palms on props measured, not asserted: `palm_position()` vs `grips` / `_fish_grips`. The reach is short: moving `ROD_READY` or a
   cast key by 10 cm can take the left hand off the reel. Run the contact probe after any change.

## Proof
- Gates (CI): `tests/ep2_logan_fishing_test.tscn`, `tests/ep2_lake_art_test.tscn`, `tests/ep2_horse_patch_test.tscn` (called ashore).
- Numbers: `tools/ep2_lake/logan_contact_probe.tscn` (contacts second by second), `tools/ep2_lake/logan_home_probe.tscn` (home from every state).
- Pictures: `tools/ep2_shots/logan_routine_shot.tscn -- out=<png> mode=walk|board|settle|cast|reel|gag|lead|horse` (one contact sheet each).
