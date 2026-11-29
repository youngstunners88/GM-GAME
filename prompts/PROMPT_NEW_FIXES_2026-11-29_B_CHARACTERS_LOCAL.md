# New Fixes 2026-11-29 — Session B (characters, rigs, hands, spatial fit) — LOCAL-MACHINE EDITION

This replaces the cloud-written `PROMPT_NEW_FIXES_2026-11-29_B_CHARACTERS.md` for runs on the founder's laptop
(`kofibeatz`, Omarchy Linux). Same 11 items and same "Done means". This edition adds what the cloud author could not
see: the machine's tools, the skills in `~/.claude/skills`, mocap takes already delivered, paid generators with keys,
and facts about the live rigs that change how B1, B2, B6 and B9 must be attacked. Sessions A and C run in parallel.
**Do only the B items.**

## 0. Where you are
- Worktree `~/Documents/GitHub/GM-GAME-charsB`, branch `new-fixes-b-characters` (from `origin/claude/trusting-gates-6pzox7`,
  which already contains master @ 2d2c4291). Never work in `~/Documents/GitHub/GM-GAME` (another session's
  `feat/chariots-ammo`) or `~/GM-GAME` (stale, 866 behind).
- Start: `git fetch origin master && git merge origin/master`. Read `CLAUDE.md`, `.claude/context-manifests/default.md`,
  `docs/founder-feedback/2026-11-29_new_fixes.md`, and view `docs/founder-feedback/2026-11-29_new_fixes/image01..18.jpg`
  with the Read tool (B uses 01, 02, 03, 06, 12, 13, 14, 15).
- Pinned engine: **Godot 4.3** is NOT in this worktree. Symlink it:
  `mkdir -p .godot-cache && ln -sf ~/Documents/GitHub/GM-GAME/.godot-cache/Godot_v4.3-stable_linux.x86_64 .godot-cache/`.
  `godot` on PATH is 4.7.2: never use it for gates or exports (it re-imports ~190 `.import` files and blows the pack).
  If 4.3 ever dirties `.import`/`.uid`, `git checkout -- '*.import'` before committing.
- Playwright: `scripts/lib/pw.mjs` exists but `node_modules` is missing in this worktree. Run `npm ci` (or symlink
  `~/Documents/GitHub/GM-GAME/node_modules`). Browser proofs use `window.__gm` and the `?ep2=1` warps
  (`gm-game-touch-flow-verification`). The Chrome MCP (`mcp__claude-in-chrome__*`, `mcp__chrome__*`) can view the live
  itch build when a real-GPU look is needed.
- Vault log: `GM Game/Work Log/2026-11-29.md` in this worktree (git-excluded). Log every turn without asking.

## 1. Skills: load per item, and know the home ones exist
Repo skills (`.claude/skills/`): `ep2-world-common-sense`, `see-it-yourself`, `ep2-character-performance`,
`ep2-prop-contact-animation`, `ep2-rest-aware-retargeting`, `ep2-character-motion-qa`, `ep2-npc-reality-awareness`,
`ep2-bull-props-visible`, `ep2-bull-repose-hero`, `ep2-bull-rest-pose`, `ep2-gpu-character-regenerate`,
`ep2-open-door-portal`, `ep2-armory-npc-autonomy`, `ep2-quickdraw-duel`, `ep2-lake-trail-residuals`,
`ep2-prebuild-frame-budget`, `gm-game-touch-flow-verification`, `ep2-runpod-gate-pod`, `token-efficiency`,
`always-ship-live`, `parallel-session-build`.

**Home skills the cloud brief missed (`~/.claude/skills/`). These are the most relevant for B:**
| Skill | Use for |
|---|---|
| `ep2-motion-fix-router` | **Read first for B1, B2, B6, B7.** Decides which layer is broken (skin/rig, prop placement, IK contact, clip) before any new animation |
| `ep2-bull-weapon-motion` | B1. **Its "SOLVED 2026-11-21" section is mandatory** (see section 2) |
| `ep2-contact-gated-prop-motion` | B2 handlebars, B7 glass and gun: the prop moves only after measured contact, one state machine |
| `ep2-rich-model-swap` | B6: New Rich GLB facts (65 mixamorig bones with fingers), prep_folk, the gltfpack shrink |
| `ep2-motionfix-video-runs` | Delivered Flow takes -> MediaPipe -> BVH -> the right rig per role |
| `ep2-video-to-mocap`, `ep2-mocap-router`, `ep2-mocap-licence-gate` | MediaPipe pipeline and the licence ledger (FlowHMR, SMPL, OpenPose, SAM 3D Body, HY-Motion are BANNED) |
| `ep2-mesh2motion-stock` | CC0 stock clips (rifle-idle/fire/reload, pour, wipe, draw) when a take is unusable |
| `ep2-mpfb2-crowd` | MPFB2 CC0 humans if the bartender or duel man needs a proper finger rig |
| `blender-character-rigging`, `blender-animation`, `blender-asset-qa`, `blender-export-pipelines`, `blender-game-optimization`, `blender-core` | Re-skin, IK bake, NLA clip export, QA gate before any GLB lands |
| `ep2-build-logic` | Before spending Tripo, Meshy or Runpod credits |
| `creative-hub` | Tool index: `~/creative-hub/AGENTS.md` |

## 2. Facts about the live rigs (read before B1, B2, B6, B9)
- **Inferno (Bull) is the PAINTED Hunyuan model** (`Ep2BullHero.PAINTED_GLB = true`). His rifle is **sculpted into the
  body mesh**, and every rifle prop in code is invisible. Moving a code prop changes nothing on screen; that is why
  10+ attempts failed. `tools/ep2_forge/bull_rifle_rigid.py` skins the sculpted rifle 100 % to LeftHand.
- **His right fist is fused into the flask pouch.** Raising the right arm drags the pouch into a webbed fan ("melted
  elbow", founder 2026-10-11). The two-handed grip in B1 (right hand at the stock wrist, left hand at the fore-end)
  is therefore **impossible on the current mesh with IK alone**. Choose and report a route:
  - **(a) Mesh surgery in headless Blender 5.2:** cut the right fist free of the pouch, rebuild the hand, re-weight the
    arm (`blender-character-rigging`), cut the sculpted rifle out and replace it with a real rifle prop that has grip
    markers. Tools: `tools/ep2_forge/bull_hero_fix.py`, `bull_head_graft.py`, `restore_bull_pbr.py`, `retarget_bull.py`.
  - **(b) Regenerate Inferno empty-handed** (`ep2-gpu-character-regenerate`): Tripo (`TRIPO_API_KEY` in `~/.bashrc`,
    `tools/ep2_forge/tripo_gen.py`, ~115 credits per P2 call, check the balance first) or Meshy (`MESHY_API_KEY`).
    Rig with `tools/ep2_forge/build_bull_from_tripo_rig.py`, then hold a separate rifle by IK on grip markers.
  - Recommended: (b) if a clean, empty-handed, finger-rigged Bull matches the reference (Jev/Astra grade against
    image01), otherwise (a). Either way the rifle becomes a separate prop and the hands hold it.
- **Contact on the Bull:** read `Ep2BullHero.final_grip`, which refreshes on `skeleton_updated`. In Godot 4.3, bones
  read outside the modifier pass give the unmodified pose, so a probe that reads them early lies. The same applies to
  every actor: sample after the skeleton modifiers and the BoneAttachment update.
- **Mocap ledger** (`python3 ~/Documents/SmokeRealm-mocap/scripts/state.py status`): `inferno_gun` is BLOCKED ("arms
  skin-locked", procedural hip fire shipped). `rifle_fire.mp4`, `sharps_present.mp4`, `lift_lever.mp4`,
  `quad_leaves.mp4` and `gatling_crank.mp4` are already in `~/Documents/SmokeRealm-mocap/inputs/video_fix/`.
  `new_rich` is at video_in. Once the Bull's skin is fixed, unblock `inferno_gun` with `ep2-motionfix-video-runs`.
- **Rich (B6):** `ep2_rich_joint.gd`, with the probes `tools/ep2_shots/rich_joint_probe.gd`, `rich_joint_shot.tscn` and
  the test `tests/ep2_rich_grip_test.gd`. Measure the angular velocity from those first.
- **Existing grounding gate** `tests/ep2_town_grounding_test.gd` uses `FOOT_TOLERANCE := 0.14` (14 cm) and measures
  the sole bone, not the ±3 cm the founder brief asks for. The new probe owns ±3 cm. Do not loosen either gate.
  Tighten the old one once B5 passes.

## 3. Tools and accounts on this machine (verified 2026-11-29)
- **Blender 5.2.1** `/usr/bin/blender`. Run it headless only (`blender -b -P script.py`); the GUI MCP froze and
  crashed Blender before (`blender-headless-render-safety`). The `mcp__blender__*` live bridge exists if a GUI session
  is open.
- **Mocap venv** `~/tools/venv-mocap` (mediapipe 0.10.21, opencv, scipy). Models are in
  `~/Documents/SmokeRealm-mocap/models`. Scripts: `tools/ep2_motion/solve_landmarks_to_bvh.py`, `retarget_bvh.py`,
  `append_glb_clips.py`, `prep_folk.py`, `m2m_to_bvh.py`. CMU BVH: `~/tools/mocap/cmu`. Rokoko retarget panel:
  `~/tools/rokoko-studio-live-blender`. MPFB2: `~/tools/mpfb2`.
- **FreeCAD CLI** `~/tools/freecad` (skill `cli-anything-freecad`) for CAD props with exact grip markers (bar glass,
  bottle, holster). Ignore its false STL-export error.
- **ImageMagick / vips / ffmpeg** for contact sheets and before/after boards (`magick montage`, `ffmpeg -i ... tile`).
- **Runpod** (MCP `mcp__runpod-key__*`): no pods of ours are running. `xw8jpdvnvbkwr2` (average_coffee_vole) is **NOT
  ours**: never touch it. For the full 149-test gate run, use `tools/ep2_runpod/gate_pod.sh test` with JOBS=7 on an
  RTX 2000 Ada SECURE pod (~$0.24/h; community pods gave no SSH port). Quote the price, create it, **terminate it when
  shipped**, confirm the 404, and drop the `gm-pod` ssh Host entry.
- **Keys** (env / `.env`, never print them): `TRIPO_API_KEY`, `MESHY_API_KEY`, `MUAPI_API_KEY`, `OPENROUTER_API_KEY`,
  `GEMINI_API_KEY`, `ELEVENLABS_API_KEY`. Muapi: GPT Image 2 refs and Tripo/Meshy image-to-3D
  (`tools/ep2_forge/muapi_3d.py`). OpenRouter via `scripts/or-call.mjs`: DeepSeek V4.1 Flash for cheap triage of long
  probe logs, GPT-6 Astra **only** for grading a real capture against image01/02/03/15. Jev 1.14 for ship/block
  decisions on probe numbers.

## 4. Item 0 first: the spatial-fit skill and probe
Founder: "Create a skill that prevents you from making these stupid spatial mistakes ... the playwright agent should
detect this and make you make adjustments."
- `.claude/skills/ep2-spatial-fit-proof/SKILL.md`, plus a reusable GDScript library
  `src/debug/ep2_spatial_fit.gd` (a `class_name` with static functions) so that tests, shot tools and the browser
  beacon share **one** implementation:
  - `containment(actor, enclosure_aabb)`: the actor's skinned AABB must sit inside the enclosure (lift cage, quad seat,
    saddle, surrey bench, saloon chair, bed, doorway clearance). Report the overflow per axis in cm.
  - `ground_contact(actor)`: each foot or hoof bone (the lower one in a stride), or the torso for a body lying down, must
    be within ±3 cm of a downward `intersect_ray` hit. The ray must hit terrain, porch boards and steps. Headless needs
    collision shapes on those floors; where a floor is only a height function (`_floor_y`), use the same function the
    game uses.
  - `interpenetration(a, b)`: capsule-vs-capsule depth between actors, and actor-vs-wall/prop AABB depth. 0 cm is
    required for actors.
  - `hand_contact(hand_bone_world, grip_marker_world, tol)`: hand bone to grip marker on the rifle, handlebars, reins,
    instrument or glass. tol is 3 cm for palm-to-grip, 5 cm for the Bull fist.
  - Every sample happens after `skeleton_updated` (section 2).
- `tests/ep2_spatial_fit_test.gd/.tscn`: headless 4.3 over every story beat that places an actor. A failure prints
  `SPATIAL_FAIL <beat> <actor> <check> <cm>`, and the last line is `EP2_SPATIAL_FIT: N checks, 0 failed`. Add it to
  `export-game.yml` with a **pinned** count (`grep -q 'EP2_SPATIAL_FIT: N checks, 0 failed'`), and bump the pin in the
  same commit as any new check.
- Browser: publish the same numbers on `window.__gm.spatial` via `src/debug/harness_hooks.gd`. Add
  `scripts/ep2-spatial-fit-probe.mjs` on `scripts/lib/pw.mjs`, which warps to each beat and fails on any
  `SPATIAL_FAIL`. Register the hook in `scripts/check-harness-hooks.py`.
- Mutation-check the gate: break one placement on purpose, show the gate fails, then revert.

## 5. Items (cloud brief text kept, local route added)
- **B1 Inferno's gun grip** (image01, image02): follow section 2. Two-handed grip in the carry, idle, walk and fire
  poses, with IK on the grip markers of a real rifle prop. Remove the sculpted rifle, or regenerate. Then unblock the
  `inferno_gun` mocap. Proof tools: `bull_range_demo_shot.tscn`, `bull_props_shot.tscn`, `bull_close_shot.tscn`,
  `bull_palm_probe.gd`. Gate: `ep2_character_motion_test` stays green (its rifle-on-LeftHand check changes with the
  route, so update it honestly, never loosen it).
- **B2 handlebars** (image03): `woods_quad.gd` ride and `ep2_town_quad.gd`. Both hands on grip markers for the whole
  ride, including steering lean. This depends on B1's free right hand: until that lands, the fused fist cannot reach a
  handlebar, so do B1 first.
- **B3 doorway walk-through**: `smelting_facility.gd` `portal_*`, `mine_lift.gd`, `ep2_session_root.gd` `_drive_portal`.
  Inferno yields (waits or steps aside) and the pair go through in order. Interpenetration stays at 0 cm across the
  walk-through, tested with the player leading and with Inferno leading. Tools: `tests/portal_walk_probe.gd`,
  `tools/ep2_shots/door_portal_shot.tscn`.
- **B4 Inferno outside the lift** (image02): containment for the whole ride, then a sweep of the quad seat, saddles,
  surrey benches and saloon chairs. Tools: `lift_gap_shot.tscn`, `lift_forest_road_shot.tscn`.
- **B5 floating people** (image13): ground-snap with a downward ray each frame (porch boards, steps, terrain); corpses
  settle with the torso in contact. Covers `ep2_town_people.gd`, the bandits and bodies, and the stockpile workers.
  Watch the frame budget: one ray per actor per frame, cached when the actor is still.
- **B6 Rich jitter** (image12): measure per-joint angular velocity over a 10 s capture using `rich_joint_probe.gd`.
  Suspects: a per-frame look-at fighting the AnimationPlayer, blend thrash, retarget noise. Fix the cause and show the
  before/after numbers. If the clips themselves are bad, re-run the `new_rich` take (`ep2-motionfix-video-runs`).
- **B7 bartender and duel man arms** (image06; `gold_town.gd` saloon; `ep2-quickdraw-duel`): clips from
  `ep2-mesh2motion-stock` (CC0) or a Flow take. If no take exists, write the prompt with `ep2-flow-reference-video` for
  the founder to run on Flow. Glass and gun follow `ep2-contact-gated-prop-motion`.
- **B8 horse drinks in the water** (image14): `logans_lake.gd` ~L61-68 `HORSE_DRINK`. Front legs in the shallows,
  muzzle on the surface, hoof and muzzle ripples. Stays mountable with E, and the lake shader is not spoiled
  (`ep2_lake_art_test`, `ep2_lake_seamless_test` stay green). The hoof contact check uses the lake bed, not the water
  plane.
- **B9 Sharps hands** (image15): `ep2_armory_gun_view.gd` `HELD`, `ep2_viewmodel.gd`. Read
  `design/ep2/armory/WEAPON_CONSISTENCY.md` and run `weapon_consistency_shot.tscn`, `sharps_scope_shot.tscn` and
  `weapon_grip_shot.tscn`. Use the hand-contact check on every gun in the selector.
- **B10 hovering leaves**: confirm `ad74e89` is live first (`gh run view 46233270119` shows it green and LIVE BUILD
  2026-11-29-70b6cd9, so it is). Snap the scattered foliage in `woods_quad.gd` with the ground-contact check, inside the
  prebuild frame budget. Headless trap: `MultiMesh.get_instance_transform` returns identity under the dummy renderer, so
  placement tests must read the builder's records.

## 6. Order and pace
Item 0 -> B10, B5, B4, B3 (probe-driven, cheap) -> B6 -> B9 -> B8 -> B1 (rig route; Blender and Tripo run in the
background while other items proceed: `feedback-non-stop-implement`) -> B2 (needs B1) -> B7. Commit and push after each
item. Run `scripts/ci-gates-local.sh` before every master push, and read every `GATE_MISSING`/`GATE_ERRORS` line.
`scripts/ship-to-master.sh` without asking (founder's always-ship rule). Say "live" only after master's CI is green,
butler shows "Pushed to", and `scripts/live-itch-probe.mjs` passes.

## 7. Traps
- `smelting_facility.gd` is CRLF: preserve the line endings.
- SEC-005 flags 64-hex strings in tracked files: store 32 hex of any sha.
- Streamed extras pack has ~107 KB of headroom: re-skinned GLBs go through `tools/ep2_forge/gltfpack_safe.sh` and
  `scripts/check-ep2-extras-pack.sh`; the main pack gate is 190 MiB.
- No unrequested visual changes: any texture or material change needs `ship-visual-proof`.
- Shared files with A and C: `woods_quad.gd`, `gold_town.gd`. Merge master before shipping and keep both sides on any
  conflict.

## Done means
Each item has a before and after capture (a montage board in `docs/episode2-quality/new-fixes-b-20261129/`) plus a
spatial-fit probe result with numbers. The probe runs in CI with a pinned count and in the browser. Also: STATUS.md
entry, vault log entry, `scripts/ship-to-master.sh`, a proven master deploy before saying "live", and any Runpod pod we
made terminated with a 404 confirmed.
