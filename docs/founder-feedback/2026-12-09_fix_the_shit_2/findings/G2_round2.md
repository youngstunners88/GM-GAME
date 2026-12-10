# G2 round 2: the Armory Sharps lesson ("Was never fixed")

Founder, after round 1: "the Armory, the Sharps lesson Was never fixed." Round 1 had fixed a different twitch (Rich's free walk).
This round recorded the whole lesson on real frames at 30 fps and traced each defect to the code that writes it.

Tool: `tools/ep2_shots/sharps_lesson_frames.tscn` (Lil Blunt's own camera, or `cam=side` for a witness camera). Every frame is
stamped with its number and logged: stage, clip, IK weights, inertia, and the per-frame step of every bone and of the rifle.
Frame numbers below are from that log on master (`f`), the same run as the movie frames on the board.

## Defects on master, frame by frame

| Frames | Stage | What the eye sees | Measured | Writer |
|---|---|---|---|---|
| f712-f720 | SHARPS_REACH 2.9-3.2 s | his hands slide off the rifle as he brings it to his chest; the rifle hangs in the air | grip to wrist 0.6 -> 28.5 cm in 9 frames (33.6 cm in the gate) | `Ep2SharpsCase._on_drawn` seated the rifle on the drawn hand, then the 2nd physics tick of the same frame ran `update()` and put it back on the plan; the body clip changed to SharpsCounter at the chest, exactly as the arms let go |
| f721 | SHARPS_REACH 3.22 s | the rifle is gone for one frame | no rifle drawn | `give_to_hand` hid the case rifle before the hand-bone copy had been placed (BoneAttachment3D finds its bone one pass later) |
| f723-f732 | SHARPS_REACH 3.28-3.58 s | the rifle whips up to port arms and back in a third of a second | up to 15.2 deg a frame, ~120 deg in all | the held clip's hand, still 104 deg / 25 cm from the solved one at the cut |
| f570 | SHARPS_SETDOWN | his shoulder steps as he stops at the case | RightArm 3.7 cm, Head 3.9 cm in one frame (4.6 cm in the gate) | walk -> counter stance with no blend (`clip_blend` 0) |
| f1836-f1842 | SHARPS_BACK 0.07-0.27 s | his head jerks and reverses as he turns back to the case | Head 6.1 deg / 3.8 cm a frame, one reversal | a cut to Counter with the pose-inertia spring at full stiffness, then the scrub cut |

## The fix (round 2)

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

## After (same frames)

- Hand-over: grip 0.0-0.6 cm through the carry, no frame without the rifle, rifle at most 9.7 deg / 4.5 cm a frame.
- Set-down: 2.7 cm (f566). Put-back: Head 0.5 cm a frame, no reversal.
- Every intro bone under the F4 ceilings (Hips 5.2/2.6, Spine2 4.1/2.6, Head 6.5/3.0, LeftHand 8.4/4.6, RightHand 18.9/7.3,
  RightForeArm 16.9/6.5, RightArm 14.9/2.9 deg/cm).

## Gate

`tests/ep2_rich_everywhere_test` no longer exempts the intro (`F4_OWNED` removed) and adds four rifle checks: the rifle is recorded
out, never vanishes, never whips (12 deg / 6 cm a frame), and the hand stays on it while it is seated (5 cm).
Mutation check: on master's three source files it fails 4 checks (RightArm 4.6 cm at SETDOWN, Head reversal at BACK, rifle gone at
94.03 s, grip 33.6 cm); on the fix it passes 21/21. Pinned in CI with `--fixed-fps 30`.

Board: `g2_round2_before_after.jpg`. Not founder-verified yet.
