# G2 round 2: the Armory Sharps lesson (founder 2026-12-09: "the Armory, the Sharps lesson Was never fixed")

Round 1 fixed a different twitch (Rich flashing his wave at walk waypoints). The lesson itself still twitched on master; F4's gate
(`ep2_rich_jitter_test`) passed and `ep2_rich_everywhere_test` only printed it (intro exempt as `F4_OWNED`).

## Seen (real frames, --fixed-fps 30, `RICH_DUMP=1 RICH_CHAIN=1 tests/ep2_rich_everywhere_test`)
Master, two defects at the same moment every run:
1. **SHARPS_SETDOWN, stage 0.28 s (88.97 s):** his spine turned 3.9 -> **7.2** -> 3.8 deg in three frames; shoulder **4.6 cm** in one frame,
   head 4.3 deg/frame dropping to 1.8 (it stops and goes the other way).
2. **SHARPS_BACK, stage 0.28 s (131.40 s):** his whole upper body (hips to shoulder) turned **5.3 deg** in one frame, shoulder 4.0-4.3 cm,
   then his **head turned back** (the "head reversal", 131.47 s).

## Writers traced (per frame: clip + position, arm-solve weights, Ep2PoseInertia hold / offset)
- **Set-down.** He walked to the case in "Idle" and the intro cut him to "Counter" a frame later; both are 0.25 s crossfades. Rich's
  `Ep2PoseInertia` (installed by `Ep2SharpsCase`) treats any bone more than 4 deg a frame off its own path as a cut and HOLDS it for as
  long as that lasts. A 0.25 s crossfade is exactly that for 8 frames: the spine was held while the clip moved on (offset grew to 27 deg)
  and was let go in one frame. That release is the step.
- **Put-back.** Entering SHARPS_BACK the intro re-held "Counter" (a 0.25 s fade from the talk gesture, his body turning 3.5 deg a frame),
  and 0.28 s later `Ep2SharpsCase._back` cut him to the scrubbed lift take (`_scrub_body`, speed 0: no crossfade at all). The turn toward
  Counter was cut off mid-way and reversed: the 5.3 deg body step and the head going back.

## Fix (at the writers)
- `ep2_armory_intro.gd`: he walks to the case in **Counter** (no Idle -> Counter double change) and that one arrival fade is **0.8 s**
  (`ARRIVE_BLEND`; each frame's change stays under the inertia's hold; restored on arrival and on every exit).
- `ep2_armory_intro.gd`: the last line (the price) is said **in the Counter stance**, so the put-back starts from a still body with his
  hand on the grip and the Counter re-hold changes nothing; one clip change only (into the lift take).
- `ep2_sharps_case.gd`: the reach to the lid 0.6 -> 0.7 s and the lowering into the case 0.6 -> 0.65 s: with the snaps gone, these two
  smooth reaches peaked at 16.5 and 15.1 deg a frame on the upper arm (ceiling 15).
- `ep2_pose_inertia.gd`: probe fields only (`dbg_cut`, `dbg_own`, `dbg_off_deg`, `dbg_off_bone`), no behaviour change.

Tried and dropped (measured): changing the inertia layer itself (velocity hand-off on release, a 2-frame cap on a lone bone's hold,
holding only on spikes): each cleared the lesson but broke the greet/after phases (hips 9-10 deg/frame, hand 36 deg). A 0.8 s
crossfade into the scrubbed put-back take, the take from the stage's first frame, a later hand-off (OUT_OF_HAND_AT 0.45/0.55), the body
change after the arm solve owns the arm: 20-43 deg arm swings. A 0.8 s blend for the whole beat: 18 deg at the put-back.

## Numbers (worst per-frame step over the whole intro, deg / cm)
| | Spine2 | Head | RightArm | RightHand | shakes |
|---|---|---|---|---|---|
| master | 5.6 / 2.4 (set-down) | 4.4 / 5.2 | 15 / **4.6** (set-down) | | **Head 1** (put-back) |
| fix | 4.6 / 2.6 | 5.4 / 2.7 | 14.9 / 2.9 | 18.5 / 7.3 | none |
Ceilings (F4): Spine2 8/5, Head 12/6, RightArm 15/4, hands 20/10.

## Gate
`tests/ep2_rich_everywhere_test` is strict on the intro now (`F4_OWNED` emptied): 17 checks.
Mutation: master's `src/` -> `2 FAIL` (RightArm 4.6 cm at SHARPS_SETDOWN; Head shake at SHARPS_BACK); this fix -> `0 FAIL`.
Sweep (CI flags): rich_jitter, armory_guns, armory_chain, rich_grip, armory_real_weapons, armory_two_story, personal_armory, gold_town,
spatial_fit, fix_pack_1115, founder_residuals_1101, fort_knox_arc: ALL PASS.

## Board
`g2r2_sharps_lesson_before_after.jpg`: Lil Blunt's eye at the counter, every frame 133-500 ms into each window, master over fix, with the
pixel motion per frame. Master's put-back climbs to 5.1, drops to 2.9 and climbs again (the step and the head going back); the fix holds
3.1-3.7. Shot: `tools/ep2_shots/g2_sharps_lesson_frames.tscn` (`xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 30`).

Status: IN CODE + gated. Not founder-verified.
