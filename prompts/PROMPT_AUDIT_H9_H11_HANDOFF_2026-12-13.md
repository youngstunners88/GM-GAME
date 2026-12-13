# Handoff: FIX THE SHIT 3, H9 (Inferno's shoulders) and H11 (Lil Blunt's arms), after the 2026-12-13 audit

The audit session (`prompts/PROMPT_AUDIT_REFINE_2026-12-08_TO_12-13.md`) proved what is live, wrote the ledger
(`docs/episode2-quality/audit-2026-12-13/LEDGER.md`) and fixed H1 (Dude's face, `87f939b0`). H9 and H11 are the two founder
items left. Both are art + motion jobs; neither was started in code. This is exactly where they stand.

Read first: `CLAUDE.md` rules, the ledger, `docs/founder-feedback/2026-12-12_fix_the_shit_3/FIX_THE_SHIT_3.md` (his words:
"He shoulders are problematic", "I want Lil Blunt's arms to be proper when he hold the bow and arrow and when he pushes the
shipment into the river. The poles on his arms are unacceptable."), `findings/WAVE_A.md` (H6: the 7.5 s push).

## H11: the "poles" (carrier FOUND)

- **Bow:** capture `docs/captures/audit-2026-12-13/H11/h11_bow_arm_pole_now.jpg` (real renderer, `tools/ep2_shots/bow_vm_shot.tscn`,
  frames hip / draw 1/3 / full / loose). At hip carry and early draw his bow arm is a long, thin, straight green cylinder from the
  bottom-right corner to the glove: that is the pole. It is not the founder's mesh: `tools/ep2_blender/build_founder_bow.py`
  section 5b ("the two cut sleeve ends run off-screen: a tapered sleeve is grown from each flat cut along the arm's own axis")
  extrudes a straight tube from the Tripo sleeve's cut end, and `Ep2BowView._founder_bow_sleeve` / `_founder_forearm`
  (`src/episode2/chamber/ep2_bow_view.gd` ~line 155) place it. At full draw the arms read better because the tube is mostly
  off-screen.
- **Push:** `logans_lake.gd` `_build_cargo_hands` / `_slide_cargo` / `_advance_cargo_shot`. On [E] at the staging mark the
  camera is taken (`set_camera_shot`) and two viewmodel arms (`Ep2ArmoryGunView` hands + `_add_sleeve(hand, left, 2.05)`, or the
  stand-in `Ep2ViewHands._arm(... 1.75)`) float beside the crate: 2 m sleeves, straight tubes again. Control is gone for
  `CARGO_SHOT_SECONDS` (~7.5 s, push then a cut-away to the outflow).
- **Do:** one arm standard for every first-person pose (the rifle's arms are the reference the founder has not complained about):
  a forearm that bends at the elbow and leaves the frame at a natural angle, never a straight tube from the corner. For the push,
  he keeps control (founder rule: "no pause transitions"): walking into the crate with [E] held pushes it along the ramp from his
  own eye with his two hands on its back face; the outflow is seen by him, not by a cut-away. Q-H6 (was the 7.5 s push the pause he
  meant?) is still open: build the control-kept push anyway, it is right under either answer.
- **Gates to move, not delete:** `ep2_lake_art_test`, `ep2_logan_scene_test`, `ep2_river_cover_test` (the push/shot timing), the bow
  gates `ep2_bow_test`, `ep2_weapon_icons_test`. Skills: `ep2-founder-bow`, `ep2-prop-contact-animation`, `ep2-spatial-fit-proof`.

## H9: Inferno's shoulders (carrier NOT yet measured)

- Capture `docs/captures/audit-2026-12-13/H9/h9_inferno_shoulders_now.jpg` (real renderer, `tools/ep2_shots/bull_close_shot.tscn
  dist=4.0`, the hideout range). The deltoids read as dark lumps that rise beside his neck and jut out past the vest; seen from
  the side the upper arm looks detached from the torso.
- Model: `src/episode2/assets/inferno_bull_rigged.glb` (clips Idle_02, Stand_and_Drink, Talk_with_Hands_Open,
  Gesture_with_Hand_on_Gun; "Inferno New" on the old skeleton via `tools/ep2_blender/rig_inferno_new.py`). In game the arms are held
  at rest by `Ep2BullRestArm` (`src/episode2/actors/ep2_bull_rest_arm.gd`, bones Left/RightShoulder, Arm, ForeArm, Hand).
- **Next step:** measure before changing (skills `ep2-character-motion-qa`, `ep2-bull-rest-pose`): per clip and in the in-game
  rest-arm pose, the shoulder and upper-arm bone heights vs the bind pose, and the deltoid vertices' displacement (weights shared
  between Spine2 / Shoulder / Arm). Candidates in order: (1) the rest-arm pose lifts the clavicles (shrug), (2) shoulder weights
  collapse or balloon the deltoid when the arm comes down from the T-ish bind, (3) the mesh itself. Fix the carrier, prove it
  frame by frame on all clips from three angles.

## Ship rules
One commit per item, STATUS newest first ("not founder-verified"), `scripts/ship-to-master.sh`, LIVE only after master CI +
butler + the probe's BUILD tag (`node scripts/live-itch-probe.mjs --extras`; a 429 from itch now prints UNKNOWN, retry later).

## Update 2026-12-13 (later session, NOT shipped, founder: "The arms are trash!!!!")

**H11, work in progress on branch `claude/bold-allen-bs4cyp` only (never merged to master):** every grown sleeve now bends at an elbow
(`Ep2BowView.sleeve_mesh(..., bend)`, `_elbow`, `_ring_at`; bow arm `BOW_UPPER_ARM_VIEW`/`BOW_ELBOW_AT`, string arm `STRING_*`,
push `Ep2ArmoryGunView._add_sleeve(..., shoulder)` + `LogansLakeChamber.CARGO_EYE`/`CARGO_SHOULDER`, the push camera at his eye
behind his hands). Gate `tests/ep2_arm_elbow_test.tscn` (12 checks) + lake/bow/river gates pass. Captures:
`docs/captures/audit-2026-12-13/H11/h11_bow_before_after_WIP.jpg`, `h11_push_after_WIP.jpg`. The founder called the arms trash
right after this work: ask him which arms (live poles, or these bent green sleeves) before shipping any of it. Likely the real fix is
a real modelled arm (Blender: rigged forearm + upper arm in his sleeve, IK to the hand), not a procedural tube.

**H9, measured (`tools/ep2_shots/bull_shoulder_probe.tscn`, CPU-skinned deltoid vertices, clips as the game plays them after
`Ep2Actor._drop_bone_translations`):** candidate (1) is RULED OUT: clavicle height vs neck stays within 3 cm of bind in every clip and
in the rest-arm pose. Raw GLB clips carry the old skeleton's bone translations (shrug +8 cm, arm 22 cm in), but the game strips them.
Candidate (2) is the lead: when a clip abducts the upper arm the deltoid balloons: top vertex above the neck base 0.09 m at bind ->
0.27 m in Gesture_with_Hand_on_Gun@3.08 (right arm raised), 0.21 m in Stand_and_Drink@4.44; the rest-arm pose keeps it at 0.09-0.13.
Next: find which clip plays at the hideout range capture, then fix the shoulder weights (Spine/Shoulder/Arm blend) in Blender and
re-measure with the probe on all clips, three angles.
