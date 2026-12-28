---
name: ep2-npc-gestures
description: World-aware speaking gestures for Episode 2 story NPCs (Sheriff, Minister Mike Dean, Dude, the duel stranger, the jailhouse prisoner) - pointing at real places, hands on head, presenting the license wall. Use when an NPC should point, present or react with his hands while talking, or when a gesture aims wrong, clips, or fires on the wrong words.
---
# Ep2 NPC gestures

- `src/episode2/actors/ep2_npc_gesture.gd`: one SkeletonModifier3D over the playing clip. Kinds: point, point_quirky, present, explain, head.
- `CUES`: line id -> gesture, aim, the words it lands on, hold. Timing is estimated from the words' place in the text.
- Aims are `GestureAim_*` Marker3Ds: `GoldTown._build_gestures()` and `Ep2StableYard._build_actor()`.
- Triggers: `GoldTown._speak(id)`, `Ep2StableYard._emit_next_line()`, `GoldTown._minister_shock()` (before the prayer).
- `Ep2TownFolk.gesture_yaw` turns the body when the aim is past the arm's arc. Walking, kneeling, riding or drawing drops the arm.
- Rigs: Sheriff 15 bones and Mike Dean 20 (no fingers); Dude 65 (fingers curl). An unrigged fallback body gets no gesture.

## The arms underneath: `Ep2TalkArms`
A generated model's own Idle/Talk/Greet often puts a hand through the corset, an elbow behind the back or an arm straight up. Do not repaint those clips:
`Ep2TalkArms.install(folk, "clasp" | "side" | "half", girth, clips, stance)` once after `setup()` lays the arms out by where each hand goes, clear of the body, one hand
talking at a time, over the person's own stance. The hotel's five women and the Assay giant use it.
- `stance`: a clip that stands on both feet (the giant's own Idle stands on one leg, so he uses "Observe"). `Shift` is the small change of stand, `Laugh` a belly laugh.
- Gate: `tests/ep2_talk_arms_test.tscn` measures wrists, elbows and speed frame by frame (`-- own` measures the models' own clips: they fail).
- Clip sheet from the front and the side: `tools/ep2_shots/clip_sheet_shot.tscn`.
- Weak upper arms (thin, twisted, doubled mesh) are a mesh fault: `tools/ep2_motion/shape_arms.py`.

## Prove it
- `tests/ep2_npc_gesture_test.tscn` (pinned in CI): words, places, aim error, return to rest, shock before prayer.
- `tools/ep2_shots/npc_gesture_shot.tscn -- out=.farm/gestures only=<line id>` under xvfb: look at every picture. The aim test reads bones; only a picture (or a weight check) shows a mesh that does not follow them.
- An arm that stretches into a sheet is a skin fault: see `tools/ep2_motion/free_sheriff_arms.py` (weights) and `fit_minister_rig.py` (joints and weights).

## Add a gesture
Add a row to `CUES`, a marker if the place is new, re-run both. For a new speaker: `Ep2NpcGesture.install(folk, aims)` and call `play_line(id)` where his line starts.

## Variety (founder 2026-12-23: "more variety in Mike Dean's gestures")
Across both office visits Mike Dean uses only `present`, `explain` and one `point`. `town_cert1_0`, `town_cert1_4` and `town_minister2_10` have no cue.
- **Built 2026-12-23:** `heart`, `weigh`, `refuse`, `steeple`, `tally` (counts on his own palm; the counter is out of his arm's reach, so no `tap_book`), `lean_in`.
  Pictures of every gesture: `touches_shot.tscn -- mode=gestures visit=1|2`.
- Add kinds that fit a preacher selling licenses and that a hand without fingers can show: `heart` (palm on his chest), `tap_book` (taps the open book on the counter),
  `weigh` (two palms up, one rises as the other drops: "useful ... weight"), `refuse` (a slow flat palm: "not enough for a license"), `steeple` (hands together, low),
  `lean_in` (weight on the counter, chest forward). Real motion comes from arms, chest and head together, not a new arm angle.
- Every line of his gets at least one cue on a word that means it. No kind twice in a row, at most two uses of a kind per visit except `present` on the wall.
- Leave still moments: a gesture on every phrase reads as a puppet. Aim for 40-60% of the talking time.
- A new kind needs an `ARC` entry and a branch in `_process_modification`; without the branch it falls through to `_reach_out` and shows nothing.
- He now rises to speak (`ep2-seated-speaker`): the first cue waits until he is standing.
- Check: count kinds per visit (at least 5), no repeats in a row, every id in `CUES` exists in `Ep2TownVoiceBank.LINES`, its words found in the text. Then look at each picture.

## The stranger, the Sheriff's rules and the prisoner
- **Stranger** (`vo_opp_3`): `pound`, `jab`, `slash`, `snatch`, `shoo`, all in `QUICK` (up in 0.2 s). He keeps still on his first two lines so the temper shows.
- **A man who hears a line:** `REACTIONS` (line id -> who, cues): the refusal makes the stranger `fling` his arms; "keep this one" makes the prisoner `plead`.
- **Sheriff** (`vo_sheriff_witness/foul/lose/win`): `halt`, `level`, `apart`, `ear`, `rise`, `eyes`. A walking man drops his gestures, so the saloon scene waits until he stands.
- **Prisoner** (`Ep2PrisonerAtBars`): walks up, `gesture.bars` puts a hand on each bar, `gesture.watch` turns his head to whoever speaks. Hands stay above the
  cross rail (1.25 m) or the rail hides them, and fingertips stay inside the bars. His bar positions copy `build_jailhouse.py`; move both together.
- Lines outside the town voice bank need a row in `VOICED` (text and length).
- Hands at the face go by `_eyes_at` (body height), because rigs put the head joint anywhere from collar to jaw.
- Pictures: `npc_gesture_shot.tscn -- only=vo_opp_3,vo_lb_draw1,vo_sheriff,town_jail`.
