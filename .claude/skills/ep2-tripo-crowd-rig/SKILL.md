---
name: ep2-tripo-crowd-rig
description: Turn a raw Tripo T-pose person (4K, ~5M tris, unrigged) into a game-weight Episode 2 town/crowd character on the 24-bone town skeleton that MOVES WELL - planted feet, straight trousers, gowns that do not tip, no shrugging shoulders. Covers generation settings, the rig, the world-direction retarget, the visual movement gate and packing. TRIGGER on "doll", "crowd character", "auction people", "townsfolk from Tripo", "rig these", "they move badly", "legs bowed", "arms out", "shoulders". For heroes with fingers (Rich, Utah) use ep2-unrigged-tripo-rig instead.
---

# Tripo person -> crowd character that moves well

## 1. Generate (founder rule: never lower quality to save credits)
- Reference picture first, free inside Tripo (Nano Banana): ENTIRE body head to shoes, strict T-pose, arms horizontal,
  palms down, front view, plain background, photoreal skin and fabric. Look at it: cropped legs or an A-pose means redo.
- Model: H3.5, Ultra Mesh ON, texture 4K, PBR, polycount 5,000,000 (70 credits). Export GLB, 4K. About 180 MB each.
- Raw files are never committed. Keep them in `.farm/<job>/raw/`.

## 2. Pre-shrink
`gltfpack -i raw.glb -o step.glb -noq -kn -km -si 0.008 -sv` gives about 38k tris that keep the face and trim.

## 3. Rig (`tools/ep2_motion/rig_onto_town_skeleton.py`)
- Env: `RIG_DEBUG=0 WELD=1 ARM_TAIL=1 SMOOTH=24 TEX_MAX=2048 JPEG_Q=90`, ARM_R `0.13`. Gowns add `GOWN=1`.
- Donors: men `townsman_clerk.glb`, women `townswoman_lady.glb`.
- Do NOT set `TURN` blindly. A single-image mesh already faces -Y; check `half_span` in the log is about half the
  person's arm span (0.7-0.9). About 0.2 means the mesh is turned sideways.

## 4. Retarget, always (`tools/ep2_motion/retarget_donor_world.py`)
The rigger copies the donor's LOCAL rotations onto a different rest pose. Never ship its clips as they are.
The retarget re-bakes every clip so each bone points where the donor's bone points, and:
- keeps hips and legs at rest in every clip but Walk (feet planted, trousers straight);
- keeps the collar bones at rest (the donor's clavicle angle reads as a hard shrug);
- gowns: `HIPS_DAMP=0.25 SPINE_DAMP=0.45` (a bell skirt must not swing, a corset does not fold);
- `Rest` replays Idle (the donor's Rest is a back-bend stretch);
- neck and head take the donor's motion on top of their own rest (aiming them stretches the neck and lifts the chin).
- A full run over seven people is longer than a 10-minute foreground call: run it in the background.

## 5. Movement gate: look, every character, every clip
The retarget writes two frames of each clip to its debug folder; make one sheet per person and open it.
Reject on any of these:

| Seen | Cause | Fix |
|---|---|---|
| Legs bow or make a ring below the knees | donor local rotations | retarget (step 4) |
| Shoulder pads peak when arms drop | clavicle rotation or hard weight border | shoulders at rest, raise `SMOOTH` |
| Woman tips over like a bell | hips follow the donor | lower `HIPS_DAMP` |
| Sideways stance, clips shattered | wrong `TURN` | step 3 |
| Hand or sleeve stretched to a slab | vertices beyond the hand bone | `ARM_TAIL=1` |
| Coat panel flies out with the arm | panel inside ARM_R | `ARM_DROP=0.06` |

Numbers alone do not pass this gate. A clean log has shipped broken movement before.

## 6. Pack and prove
- `GLTFPACK_ANIM_HZ=10 tools/ep2_forge/gltfpack_safe.sh rt.glb game.glb <ratio>`, then `tools/ep2_forge/glb_compact_attrs.py`.
- Keep the same file name, so ids, voices and marks do not change. Delete the old model's loose textures and their `.import`.
- Mouths: add the new faces' lip lines to `tools/ep2_lips/cast.py` (read them with `face_view.py`, then `--zoom`), run
  `tools/ep2_lips/mouth.py <name>` on the packed file and check `face_view.py --shape 1,0,0`. A rebuilt mesh has lip bones with
  no skin and fails `tests/ep2_mouths_test`. (PIL: `~/.venvs/video/bin/python`.)
- Look at Clap, Greet and Talk from the SIDE and BACK, in Godot too. A front view hid hands clapping behind the back and tearing
  the dress open (2026-12-29). `retarget_donor_world.py` now authors Clap and Greet with a two-arm solve for that reason.
- `extras/auction/crowd_life.gd` adds weight shift on planted feet and head turns at run time, so clips need no leg motion.
- LAST step on the packed file: `python3 tools/ep2_forge/glb_double_sided.py <game.glb>`. Tripo shells are open, and a
  single-sided body fails `tests/ep2_m5_solid_bodies_test` and gets the branch HELD (it did on 2026-12-29).
- Run `scripts/ci-gates-local.sh` before `ship.py ready`: the people tests alone did not cover that gate.
- Godot 4.3 `--import`, then `tests/ep2_auction_new_people_test`, road and hall-people tests, extras pack size,
  `scripts/pack-gate-fresh.sh`, and in-hall captures. Then `python3 scripts/ship.py ready` and prove the itch time.

## Gowns with a train: the skeleton must sit inside the body (2026-12-29)
`rig_onto_town_skeleton.py` centres depth on the chest, never on the bounding box. Box centring left the women's joints up to 27 cm
behind them: faces stretched when heads bowed and bodices tore on arm clips. Front views and every older check missed it. Look at
a three-quarter close-up of the face during Talk, and run `ep2_auction_crowd_life_test` (Head joint inside the head).
