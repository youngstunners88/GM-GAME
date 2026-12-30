# Continuity (founder, 2026-12-29)

His notes (document "Continuity"):
- When Lil Blunt's horse dies and he takes the bandit's horse, he must acknowledge cheekily that it is one of Hammer's, and at Logan's Lake
  it must not turn back into the horse from Dude.
- A continuity and consistency skill, threaded into future builds, built from the article he linked: Tim J. Smith, "The Attentional Theory of
  Cinematic Continuity" (2011).
- At the DAY-88 RIVER sign with the Sharps: "Why cant I shoot these cunts with the Sharps from here? Fix this!!!!"

| Note | Cause | Now | Proof |
|---|---|---|---|
| Horse at the lake | the lake is built early, wearing the horse he rode then; the wound was wiped when he mounted | `Ep2ArmoryState.horse_coat` / `horse_from` / `horse_wounds` hold his one horse; every room paints it on entry (`Ep2HorseCoat.wear_his`) | `horse_at_lake.jpg` |
| The cheeky line | he said nothing | `trail_lb_take_horse`, `trail_lb_take_horse_hurt` in `lake_trail.gd` and `assets/town-audio.json` | `ep2_continuity_test` |
| Sharps from the sign | the men seen from the lake were a picture of the ridge room, nothing behind it | the round is tested in the ridge room; the real man dies, his picture falls too, he is dead when Lil Blunt arrives | `sharps_from_sign.jpg` |
| The skill | | `.claude/skills/ep2-continuity/SKILL.md` | |

From the sign, 3 of the 21 men stand in the open (99, 123 and 169 m). Rendered with and without each man, exactly those three show, and
exactly those three can be hit. The rest are behind the ridge.

Gate: `tests/ep2_continuity_test.tscn`. Pictures: `tools/ep2_shots/continuity_shot.tscn` (`case=ridge|horse`).
