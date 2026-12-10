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

---

## Round 2b: the hand-over (a parallel session, merged with the above)
The set-down and put-back fixes above did not touch the moment the rifle goes from the case into his hand, which the founder also sees.

Founder, after round 1: "the Armory, the Sharps lesson Was never fixed." Round 1 had fixed a different twitch (Rich's free walk).
This round recorded the whole lesson on real frames at 30 fps and traced each defect to the code that writes it.

Tool: `tools/ep2_shots/sharps_lesson_frames.tscn` (Lil Blunt's own camera, or `cam=side` for a witness camera). Every frame is
stamped with its number and logged: stage, clip, IK weights, inertia, and the per-frame step of every bone and of the rifle.
Frame numbers below are from that log on master (`f`), the same run as the movie frames on the board.

### Defects on master, frame by frame

| Frames | Stage | What the eye sees | Measured | Writer |
|---|---|---|---|---|
| f712-f720 | SHARPS_REACH 2.9-3.2 s | his hands slide off the rifle as he brings it to his chest; the rifle hangs in the air | grip to wrist 0.6 -> 28.5 cm in 9 frames (33.6 cm in the gate) | `Ep2SharpsCase._on_drawn` seated the rifle on the drawn hand, then the 2nd physics tick of the same frame ran `update()` and put it back on the plan; the body clip changed to SharpsCounter at the chest, exactly as the arms let go |
| f721 | SHARPS_REACH 3.22 s | the rifle is gone for one frame | no rifle drawn | `give_to_hand` hid the case rifle before the hand-bone copy had been placed (BoneAttachment3D finds its bone one pass later) |
| f723-f732 | SHARPS_REACH 3.28-3.58 s | the rifle whips up to port arms and back in a third of a second | up to 15.2 deg a frame, ~120 deg in all | the held clip's hand, still 104 deg / 25 cm from the solved one at the cut |
| f570 | SHARPS_SETDOWN | his shoulder steps as he stops at the case | RightArm 3.7 cm, Head 3.9 cm in one frame (4.6 cm in the gate) | walk -> counter stance with no blend (`clip_blend` 0) |
| f1836-f1842 | SHARPS_BACK 0.07-0.27 s | his head jerks and reverses as he turns back to the case | Head 6.1 deg / 3.8 cm a frame, one reversal | a cut to Counter with the pose-inertia spring at full stiffness, then the scrub cut |

### The fix (round 2)

- `ep2_sharps_case.gd`:
  - the seat made on the drawn hand is kept for the whole frame (`_drawn_hand_xf`, reapplied by `update()` while fresh);
  - the held copy is placed on the drawn hand and shown in `give_to_hand`, so the rifle is never missing;
  - the body goes over to SharpsCounter at the grip (1.5 s), not at the chest, so the clip has settled before the arms hand back;
  - the arms hand back over 2.9-3.6 s, with the support hand on the rifle as drawn;
  - the put-back scrubs SharpsOut from its first frame and marks a soft cut (`CUT_EASE` 4.5); BACK timings 0.25 / 1.0 / 3.78 s.
- `ep2_pose_inertia.gd`: `mark_cut(omega)` for a softer spring on a known cut; the look turn eases in (smoothstep).
- `ep2_armory_intro.gd`: Rich's `clip_blend` is at least 0.7 s for the whole beat (the set-down step).
- `ep2_arm_ik.gd`: the hand's held turn moves at most 14 deg a frame against its forearm (when the forearm wrings back to the clip, the
  short way round flipped sides and the hand spun 32-46 deg in one frame at an uneven frame rate; `ep2_spatial_fit_test` B6).

### After (same frames)

- Hand-over: grip 0.0-0.6 cm through the carry, no frame without the rifle, rifle at most 9.7 deg / 4.5 cm a frame.
- Set-down: 2.7 cm (f566). Put-back: Head 0.5 cm a frame, no reversal.
- Every intro bone under the F4 ceilings (Hips 5.2/2.6, Spine2 4.1/2.6, Head 6.5/3.0, LeftHand 8.4/4.6, RightHand 18.9/7.3,
  RightForeArm 16.9/6.5, RightArm 14.9/2.9 deg/cm).

### Gate

`tests/ep2_rich_everywhere_test` no longer exempts the intro (`F4_OWNED` removed) and adds four rifle checks: the rifle is recorded
out, never vanishes, never whips (12 deg / 6 cm a frame), and the hand stays on it while it is seated (5 cm).
Mutation check: on master's three source files it fails 4 checks (RightArm 4.6 cm at SETDOWN, Head reversal at BACK, rifle gone at
94.03 s, grip 33.6 cm); on the fix it passes 21/21. Pinned in CI with `--fixed-fps 30`.

Board: `g2_round2_before_after.jpg`. Not founder-verified yet.
