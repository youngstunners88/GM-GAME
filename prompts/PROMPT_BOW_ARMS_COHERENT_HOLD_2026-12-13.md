# PROMPT: Lil Blunt holds the bow like an archer (founder 2026-12-13, H11 round 3)

You are a new session on GM-GAME (Godot 4.3, Episode 2 first-person shooter). Start your own branch FROM `origin/claude/bold-allen-bs4cyp`
(his gloves, skin and `Ep2LilBluntArms` exist only there), merge `origin/master` into it, and read these before touching code:

1. `.claude/skills/ep2-lil-blunt-hands-arms/SKILL.md` and `design/ep2/lil_blunt/HANDS_AND_ARMS_design.md` (his gloves and forearms: LOCKED).
2. `.claude/skills/ep2-founder-bow/SKILL.md` (the bow itself, its draw/loose/re-nock cycle).
3. This prompt, end to end. Do not start until you can say in one sentence how a right-handed archer holds a drawn bow.

## What the founder said (verbatim, 2026-12-13)

> "The arrow arems ar totally still fucked even though improved!! Cant you see that they bend in disarray. That's not how a bow and arrow is
> coherently held."
> "The motion is straight up point with the left arm as it braces forward while the right arm extends backward out of frame. I dont understand
> why you dont know this about how an arrow is fired"

Earlier the same day (still binding): one pair of gloves that never changes; no sleeves ever; bare thick leafy vascular forearms from his own
texture; "if you need to expose more of the arm ... it remains consistent with the forearm already produced".

## His references (in the repo; LOOK at them first)

| File | What it shows |
|---|---|
| `design/ep2/lil_blunt/refs/founder_archery_full_draw.jpg` | **THE target frame** (from his video at 3.2 s). |
| `design/ep2/lil_blunt/refs/founder_archery_motion_frames.jpg` | His 10 s video, one frame per second: aim, draw, full draw, loose (green burst), bow lowered, re-nock, draw again. |
| `design/ep2/lil_blunt/refs/founder_bow_hold_still.jpg` | Close-up still: left glove closed round the grip, arrow resting across the top of that fist on the riser's left side, right glove hooking the string at the nock. |
| `design/ep2/lil_blunt/refs/founder_borchardt_glove_forearm.jpg` | His glove + bracer + bare forearm standard (unchanged). |

Video source (Drive): `1BcWJs6txA-_e7WJM2MFALGJGuEpTWhPz` "Archery_motion_aimed_correctly". The still's Drive original is
`146GIpImYaRs7aS4auEtj_bz3zTtke6PN` "Hands_carrying_gun_and_bow_916cbc1f_2K.jpg" (2 MB). Download it with the Drive connector into a fresh
folder and confirm it is the same picture as `founder_bow_hold_still.jpg`. If it is a different picture, add it to `refs/` and to the table above.

## How a bow is held: the target, read off his frames

Right-handed archer, from his own eye:

- **Bow arm (LEFT): STRAIGHT and braced toward the target.** It enters from the BOTTOM-LEFT corner of the frame and runs straight up and
  forward to the grip. No visible elbow bend; the elbow is locked and out of frame, below and behind. What shows is his thick bare leafy forearm
  (lower-left third of the frame), the studded leaf-medallion bracer, and the glove closed round the grip.
- **Bow: nearly upright** (canted only ~10-15 degrees, top toward the right), the grip just left of and below the screen centre, the riser
  with its GM medallion above the fist, the upper limb leaving the top of the frame and the lower limb the bottom.
- **Arrow:** rests across the top of the left fist / arrow shelf on the riser's LEFT side, pointing into the scene along the line of sight.
  The head is just beyond the riser, left of centre; the shaft runs back to the nock at the lower right, near the camera.
- **String hand (RIGHT):** at the nock, close to the camera at the lower RIGHT, its gloved fingers HOOKED round the string (three fingers
  curled on the string, knuckles toward the camera). It is not a fist clamped round the string, and not a pinch. Drawing, it travels straight
  back along the arrow toward his cheek/jaw, which is just below and right of the eye.
- **Draw arm (RIGHT): extends BACKWARD, OUT OF FRAME.** Behind the hand there is only the wrist/bracer leaving the frame at the
  bottom-right edge. No visible elbow, no upper arm, nothing bending across the picture. At full draw the elbow is up behind his head, out of view.
- **Loose:** the string hand flies straight back off the frame edge; the bow arm stays braced; the bow shivers. **Re-nock:** the right hand
  comes up from the lower right with the next arrow, lays it on the left fist and hooks the string (his video frames 8-10).
- **Hip/carry (not aiming):** the bow arm lowered and the bow tilted down-left (his frame 7), still the same gloves and forearm.

## What is on the branch now and why it is wrong

Branch `claude/bold-allen-bs4cyp` (commit `202dfa8`, NOT on master): his gloves and skin are right (keep them), but the arms are posed as
bent tubes:

- `Ep2BowView._his_bow_hand` grows the left arm with `Ep2LilBluntArms.grow_arm(..., BOW_UPPER_ARM_VIEW, BOW_UPPER_LEN)`: an elbow bent
  about 53 degrees in front of the lens. WRONG: the bow arm is straight.
- `Ep2BowView._his_string_hand` grows the right arm with a forced 90-degree elbow (`STRING_ELBOW_MIN_DEG`) and a 1.3 upper arm aimed at
  `STRING_UPPER_ARM_VIEW`: a green elbow and upper arm swinging through the lower right of the frame. WRONG: the draw arm is out of frame
  behind the hand.
- The right glove is the gun hand's pistol fist turned so the string passes through the fist (`_regrip(g, ZERO, FOUNDER_HAND_AXIS,
  string axis)`). WRONG: the fingers hook the string.
- The whole viewmodel is canted ~50 degrees (`hip_rotation` (0, PI+0.75, -0.12), `ads_rotation` (0, PI+0.35, -0.05)), a 2026-10-21 choice.
  His frames show a near-upright bow. His video supersedes the cant.
- `_pose_founder` hides the string hand below 30-50 % draw and scales it with `present`. His video shows the hand on the string from
  the nock onward.
- Board of what he rejected: `docs/captures/audit-2026-12-13/H11/h11_his_gloves_bare_forearms_2026-12-13.jpg`.

Do not throw away: `Ep2LilBluntArms` (`glove`, `skin_material`, `grow_arm`, `arm_mesh`), `_riser_only` (keeps the bow's wood, drops its Tripo
gloves), the `his_own` exclusion in `_tone_founder`, the push arms (`logans_lake`, `CARGO_SHOULDER`), the baked skin tile.

## The work

1. **Bow arm straight.** Pose the bow viewmodel (`make_founder` metas `hip_offset`, `hip_rotation`, `ads_pos`, `ads_rotation`) so the bow is
   near upright, grip left of and below centre, the arrow along the sight line. Then grow the left arm STRAIGHT from the glove's cut
   (`grow_arm` with no bend: a straight forearm continuing into the upper arm, constant radius = the glove's cut radius, long enough to
   leave the BOTTOM-LEFT corner). Measure, don't guess: from the eye, the line from the grip to the left shoulder (about 0.2 m left of and
   0.25 m below the eye, slightly behind it) must leave the frame through the bottom-left corner region. Aim the glove's forearm along
   that line (`_regrip` forearm = shoulder - grip), so the forearm and the upper arm are one straight braced arm.
2. **The arrow on the fist.** The arrow's shaft rests on the top of the left glove at the riser's left side. Use `ep2-spatial-fit-proof`:
   the gap between the shaft and the glove's top is under 1 cm at rest and at full draw, and the shaft never passes through the glove.
3. **String hand hooks the string.** The gun hand is a pistol-grip fist. Either (a) rotate it so the curled fingers wrap the string just
   below the nock with the knuckles toward the camera (check it reads as "fingers on the string" at 1600x900), or (b) if it cannot read as a
   hook, make a hook-fingers variant of HIS SAME glove in Blender (same mesh topology/material, fingers bent: `ep2-blender-handling-clips`,
   `blender-headless-render-safety`), never a different glove. No grown arm from the string hand except at most the bracer + a short
   forearm leaving the frame edge behind it; nothing that bends in view.
4. **The cycle follows his video.** Aim/draw: the hand at the nock from the start of the draw (no pop-in at 30-50 %), moving straight back
   along the arrow to the cheek. Loose: the hand flies back out of frame. Re-nock: it comes up from the lower right with an arrow. Carry: the
   bow lowered as his frame 7. Keep the existing `Ep2Bow` timings unless the pose needs more frames.
5. **Gate.** Update `tests/ep2_arm_elbow_test.gd`. Keep every glove/skin/no-cloth/thickness check. Replace the bow's "bends >= 40 deg"
   with: the bow arm's bend is <= 8 degrees (straight braced); no part of either grown arm projects inside the frame except the bow forearm
   in the lower-left third; the string hand's grown arm (if any) projects outside the frame beyond the wrist. Test the projections with
   the real viewmodel camera at hip, every 10 % of the draw, loose and re-nock. The push arms keep their elbow checks.
6. **Prove it.** Capture `tools/ep2_shots/bow_vm_shot.tscn` (all ten frames) on the real renderer (xvfb + opengl3 / gl_compatibility,
   recipe in the skill) and put 4_full next to `refs/founder_archery_full_draw.jpg`, and the hip/draw/loose/re-nock frames next to the
   matching frames of `refs/founder_archery_motion_frames.jpg`, on ONE board. Look at it yourself, frame by frame, before showing anyone:
   is the left arm straight from the corner? Is the right arm gone behind the hand? Is the arrow on the fist? Send the founder the board.
   **Do not ship to master until he says yes** (he has rejected four rounds of these arms).
7. Update the design doc rule 4 (the bow arm is straight; "arms bend" applies to arms that bend in life, such as the push), the skill,
   STATUS.md, the vault log, and this prompt's status line.

## Traps already paid for

- Headless Godot with a script error waits on stdin forever: always run tests with `< /dev/null`.
- A new `class_name` is not visible to tests until `--headless --import` refreshes `.godot/global_script_class_cache.cfg`.
- `.import` files are git-ignored: force-add the ones you change (`git add -f`), and restore any unrelated `.import` churn after `--import`
  (`git checkout -- src/episode2/extras/auction/`).
- `find_child` defaults to owned nodes only. Instanced glove meshes are unowned, and the glove's inner mesh is also named "GunHand".
- An elbow turn radius tighter than the arm's radius folds the inside of the elbow through itself.
- Any arm aimed near the lens smears across the frame; an arm ended in front of the eye shows its open end.
- Only master deploys. Master CI must be green before you ship (`scripts/ship-to-master.sh`); say "live" only after the deploy and BUILD tag.

Status: OPEN (written 2026-12-13 by the session that built `202dfa8`).
Status 2026-12-14: DONE as FIX THE SHIT 4 J16 (merged with master's push; steps 1, 3 (option a: the fist on the string, knuckles to the camera),
4, 5, 6 built; board `docs/captures/fix-the-shit-4/j16/j16_arms_before_after.jpg`). Shipped under the founder's 12-14 "never ask to ship"
rule; not founder-verified. Not done: a hook-fingers variant of his glove (step 3b) and the arrow-on-fist fit measurement (step 2).
