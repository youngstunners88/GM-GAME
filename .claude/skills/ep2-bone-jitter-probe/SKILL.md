---
name: ep2-bone-jitter-probe
description: Measure and fix "spastic" character motion - per-frame bone pops, jitter, snapping turns, sliding - by recording bone transforms along the real play path and finding which systems write the same bone. Use for FIX THE SHIT F4 (Rich in the armory) and F10 (Rich and Utah on the Day-88 dock), and whenever the founder says a character is spastic, twitchy, jerky, snaps round or moonwalks.
argument-hint: "record <actor> | writers <actor> | gate"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Bone-jitter probe

"Spastic" is a measurement, not a mood. Rich was "fixed" in B6 and is "still spastic as fuck" (2026-12-06), because
the last fix was proven with a still, and jitter only exists between frames.

## Record
- Headless, the real scene and the real path (walk in, press the real interaction: "Trade with Rich [E]"; the shipment
  arriving at the dock). Step at a fixed 1/30 s for 10 s.
- Per frame, per bone of interest (both hands, head, neck, spine, hips) and the actor root: world position and rotation.
  Read bones through `Ep2SpatialFit.bone_world()` with `Ep2SpatialFit.attach_tap(actor)` attached first. Godot 4.3
  restores modifier poses after the pass, so an untapped read misses what IK did.
- Metrics per frame: position delta (cm), angular delta (deg), and the **second difference** (acceleration). A pop is a
  frame whose delta is several times its neighbours'; jitter is a sign-flipping second difference over many frames.

## Find the writer (fix this, not the symptom)
The usual causes, in the order they have bitten this project:
1. **Two writers on one bone:** an AnimationPlayer clip + an IK modifier + a script `face_point()` / look-at all set the
   same chain. grep the actor's script and `ep2_rich_joint.gd`, `ep2_armory_pose.gd`, `ep2_armory_intro.gd` for every
   `set_bone_pose_*`, `look_at`, `rotation =`, IK `target` and `play(`.
2. **Clip loop seam** or a clip restarted every frame (`play()` called in `_process` without an `is_playing` /
   `current_animation` check).
3. **`_physics_process` vs `_process`** writers disagreeing at a different tick rate.
4. **Snap turns:** a yaw assigned outright (`rotation.y = target`) instead of eased (`lerp_angle` with a time constant).
5. **Root moving with no matching gait** (sliding / moonwalk): compare root speed with the clip's stride.

## Gate
A test that runs the recorded path and fails on: any frame's angular delta over a threshold for that bone (start near
8 deg at 30 fps for hands/head, tighter for hips), any positional pop over a few cm, and root yaw speed over a natural
turn rate. **Mutation-check it:** it must fail on the old build (checkout the pre-fix file locally) before you trust
it. Use one gate for both Rich beats (F4 armory, F10 dock).

## Proof for the founder
A 10 s MP4 of the same beat from the player's eye (ffmpeg from frame captures), before and after, plus the facing
check for F4: Rich's chest and head forward vectors within ~20 deg of the direction to Lil Blunt while he presents the
rifle, and the turn reaching it eased over at least 0.4 s.
