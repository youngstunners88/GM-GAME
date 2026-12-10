---
name: game-film-proof
description: Prove a moving thing in the game with your own eyes before saying it works - a scene hand-over ("does the ridge just appear", "the world morphs", pop-in, a glitch into reality), a character's hold or pose ("does Rich hold the rifle in front of him"), a cutscene or a film. Render EVERY frame through the real session, measure each frame against the one before, film it, tile it on a contact sheet and look at all of it. Also the place to start when making an in-engine cutscene or a promo film from code. Distilled from mylxsw/cinematic-video-skill and sarpstar/cinecode (both MIT).
---

# Game film proof

The founder asks "make sure". A passing logic test is not seeing it. This skill turns "I think it's fine" into frames you
looked at and numbers you can quote. Two gates, both required (the cinematic-video-skill rule: a probe and an eye pass
must agree; neither alone is proof).

## Gate 1: render and measure every frame

Drive the REAL path (the session root, the real chamber, the real beats - copy the setup from the matching logic test, e.g.
`tests/ep2_cargo_hill_test.gd` for lake -> ridge) inside a `SubViewport`, and after each frame
`await RenderingServer.frame_post_draw` then `vp.get_texture().get_image()`.

Measure per frame:
- **Image change** against the frame before: shrink to 96x54, mean |delta| 0..1. Walking is ~0.003-0.01; a pop-in, a terrain
  swap or a light flip stands far above its neighbours; a camera cut is 0.15+. Compare the hand-over frame to the MEDIAN of
  the 30 frames around it (ratio <= 2.5) and to an absolute cap (0.03).
- **The frame pair** either side of a hand-over, and `|a - b| x 8` (black = identical): if anything appears, it lights up.
- **The drawn pose**, not the animation's: connect `Skeleton3D.skeleton_updated` (every modifier and IK has run) and read
  bones there. For a held prop: each wrist to its measured contact on the prop, cm; where the prop is in the character's own
  frame (cm in front, height); where a muzzle points relative to the player.
- **Several cameras on the same frame**: SubViewports sharing `world_3d` (front / player's eye / side). A hold that reads right
  from one side can be wrong from the front.
- Write a CSV; print a `NAME: ALL PASS / FAIL` line with the numbers.

Templates in this repo:
- `tools/ep2_shots/ridge_swap_film.gd` - a walk over a room hand-over, every frame rendered, per-frame change, swap pair + diff.
- `tools/ep2_shots/rich_sharps_hold_views.gd` - an NPC's held prop through a beat, 3 cameras, wrist contact + placement + muzzle.
- `tools/ep2_shots/g2_sharps_lesson_frames.gd` - every frame of a short window, named by stage and stage clock so a master run
  and a fixed run line up frame for frame (before/after boards).

Run: `xvfb-run -a .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility --rendering-driver opengl3
--fixed-fps 30 --path . res://tools/ep2_shots/<tool>.tscn -- out=<scratch dir>`. Software rendering is slow (seconds a
frame at 1280x720); run in the background, one Godot at a time, and `git checkout -- src/episode2/extras/auction/` after.

## Gate 2: the eye pass

`python3 tools/ep2_shots/contact_sheet.py pick <sheet.jpg> '<dir>/f_*.jpg' 24 --title "..."` (or `sheet` with chosen frames;
names containing `swap` / `FAIL` get a border) and `... film <out.mp4> '<dir>/f_*.jpg'`. Then READ every sheet. Hunt for what
the numbers cannot see (adapted from the cinematic-video-skill checklist):
- [ ] something present in one frame and absent in the next (trees, a road, a hill, a horse, a prop)
- [ ] ground or horizon that changes shape, colour or height between two frames
- [ ] a seam, band or hard edge where two rooms' ground meet
- [ ] a hand off its grip, fingers through metal, a prop floating, a prop pointed at the player
- [ ] a pose that snaps between two frames of the sheet
- [ ] fog, sky or sun that changes at the hand-over
- [ ] anything a player would call "glitching into reality"

Then look at a few frames of the FINAL file too (the MP4 you made, or the live web build with `see-it-yourself` /
`live-itch-terminal-proof`): encoder and font problems only show there.

## Showing it

Send the board and the film with `SendUserFile` (`display: "render"`) - the founder sees them big. Say the numbers: "swap at frame
820: change 0.004 vs 0.005 around it; worst frame of the walk 0.011". Never "looks fine". If a gate fails, it is a bug to fix
at its writer, not a threshold to loosen.

## The jury (cinecode), for anything cinematic

Before calling a cutscene or film done, answer each with a timecode and one sentence:
1. Hook: do the first 2 s show the subject acting?  2. Hero moment: where, and does it land hardest?
3. Generic: which frame could belong to any game?  4. Weakest five seconds: where and why?
5. Sound on picture: do the three biggest cuts have their hit?  6. Words: does any line read generated?
Then at most three fixes, biggest first, each in numbers.

## Camera lines (cinecode), for in-engine cutscenes

Write every shot's camera as one line: **move, seconds, speed easing, target** - `dolly in, 3 s, slow ease-in-out, toward Rich`.
Speeds: slow = subject size changes <= 10 %/s or >= 6 s to cross the frame; medium 10-25 %/s or 3-6 s; fast > 25 %/s or
1.5-3 s. Easing: ease-out for a hook, ease-in-out for a self-contained move, inertia (35 % linear + 65 % smoothstep) inside a
sequence. One primary move per shot plus at most one secondary. Full vocabulary: cinecode `references/camera-moves.md`.

## Making a promo film from code (outside the game)

- **cinematic-video-skill** (github.com/mylxsw/cinematic-video-skill): Remotion (React) motion graphics + a numpy-synthesised
  score from one `timeline.json`; layout probe (OUT / CLIP / SPILL / OVERLAP) + contact sheets; 1080p master + a 720p copy
  under 50 MB. Needs Node + Remotion installed per project.
- **cinecode** (github.com/sarpstar/cinecode): HTML/Web Audio (Quick) or three.js (Film) short films, a -14 LUFS master,
  gated steps (style frame, animatic, draft), the jury above.
- Do NOT copy cinecode wholesale into `.claude/skills/`: its SKILL.md installs UserPromptSubmit / Stop / PreToolUse hooks
  that run node on every tool call of every session. Clone it into a scratch dir and read the reference you need.
- Episode 2's own films go through `ep2-seedance-film`, `ep2-cinematic-cutscene`, `ep2-film-always-plays` and
  `ep2-film-loudness`; this skill is their proof step.

## What the first two proofs found (2026-12-10) - check these first next time

- **A seam that "pops" with every mesh in place is lighting or HUD.** The lake -> ridge swap kept every mesh near him (a
  per-frame list of geometry within 4 m, before and after: only node paths changed), yet the ground at his feet changed:
  the two rooms' suns drew shadows to 90 m and 160 m, so every near shadow was redrawn at another resolution. Copy the
  outgoing room's sun SHADOW settings (max distance, splits, bias, blur), not only its direction and colour, then ease to
  the new room's. Also the held gun's key light (it went dark navy), and HUD elements that appear (fade them).
- **Mask the HUD before you blame the world.** Measure the frame change with the objective line and the hearts masked out,
  then split the excess into a grid (swap change minus the next walking frame's) to see WHERE on screen it is.
- **A walk's absolute cap must come from the walk.** Ordinary ridge walking measured 0.03-0.04 a frame; judge the swap
  against the median and the 95th percentile of its own walk, not a fixed number from another room.
- **Measure a held prop from its bone's drawn pose** (`skeleton.get_bone_global_pose(attachment bone) * prop.transform`),
  not `prop.global_transform`: a BoneAttachment3D may update after your `skeleton_updated` handler (one stale frame read
  as an 87 cm jump).
- **A value frozen for 20 s while the clip plays is a latch, not a pose.** Rich's rifle sat 26 deg muzzle-down for the whole
  talk: Ep2PoseInertia flagged his hand as "cut" every frame (it predicted the hand would keep turning), so its offset never
  eased out. Print every layer's state (IK weights, inertia offset per bone) at one moment of the frozen stretch.
- **Fix one thing at a time against the jitter gate.** Three changes at once (an earlier clip switch, two path arcs, the
  latch fix) failed tests/ep2_rich_jitter_test in ways that hid each other; bisected, two of them were fine, two were not.
