# FIX THE SHIT 5: the two open items, K1 (Inferno's texture) and K5 (Dude's face)

Fresh session. FIX THE SHIT 5 is live on master (deploy 2026-12-15, run 49642991993).
Of its eight notes, K1 and K5 are the two still OPEN.
**Both are REPEATS.** Earlier rounds "fixed" each of them, and the founder still sees the defect in the shipped game.
So this is not new work: find out why the previous repair did not reach what he sees, and repair what he actually sees.

## Read first (in this order, nothing else up front)
1. `.claude/context-manifests/default.md`
2. `docs/founder-feedback/2026-12-15_fix_the_shit_5/FIX_THE_SHIT_5.md`: the K1 and K5 rows, plus his images:
   - `images/image7.jpg`: Inferno's shoulder/arm, circled
   - `images/image5.jpg`: Dude, with a red circle at the mouth and left cheek
3. `.claude/skills/ep2-stranded-fix-audit/SKILL.md`: the five states. Classify each item BEFORE touching anything.
4. `.claude/skills/see-it-yourself/SKILL.md` and `.claude/skills/ep2-reference-match-loop/SKILL.md`
5. `.claude/skills/ep2-fix-the-shit-5-1215/SKILL.md` and `.claude/skills/ep2-world-sanity-guard/SKILL.md`

## His words
- **K1:** "The consistency of the texture on inferno is troublesome and still has not been resolved."
- **K5:** "Dude's face is still fucked scarred"

## K1: Inferno Bull's texture (shoulder / upper arm / delts)

### What already exists
- **Model:** `src/episode2/assets/inferno_bull_rigged.glb`.
  - It embeds its own texture sheet. The loose `inferno_bull_rigged_tpose_ref.jpg` is test-only and is excluded from the web pack.
  - The other Inferno models are `inferno_bull_sit_clips.glb` (it has its own `inferno_bull_sit_clips_texture_0.jpg`!) and `inferno_bull_running_clip.glb`.
- **Last round's repair (FIX THE SHIT 4, J1 "Inferno's delts"):**
  - `tools/ep2_blender/fix_inferno_delts.py`
  - the gate `tests/ep2_inferno_delts_test.tscn`
  - the shot `tools/ep2_shots/inferno_delts_shot.tscn`
- **Older tools:**
  - `tools/ep2_forge/bull_seam_check.py`, `bull_face_repaint.py`, `bull_game_inspect.py`
  - `tools/ep2_blender/restore_bull_pbr.py`

### Prime suspect
"Consistency" means he sees Inferno look DIFFERENT from one place to another. Suspect two meshes or two texture sheets:
- **Different scenes:** the sit-clips GLB (seated in the hideout) carries a different sheet from the rigged GLB (walking, town, quad). Then the delts repair only reached one of them.
- **Lighting and scale:** check whether the arm texel density, or the lighting in the town compared with the hideout, makes the same sheet read differently.

### Do
1. Capture Inferno in EVERY place he appears, at the same framing on his shoulder and arm:
   - seated in the hideout
   - standing / walking in the hideout
   - the lift
   - the woods
   - on the quad
   - the town
   - the lake, if he is there

   Put every capture next to image7 on one board.
2. List which GLB and which texture sheet each place uses (measure it at runtime: the mesh resource path and the material albedo texture). Any place on a different sheet, or an unrepaired one, is the defect.
3. Repair the SOURCE (one consistent sheet, or the delts fix applied to every Inferno GLB). Then extend `ep2_inferno_delts_test` so it checks every Inferno mesh the game loads, not just one.

## K5: Dude's face (the stable owner)

### What already exists
- **Model:** `src/episode2/assets/town/dude_stable_owner.glb`.
  - Albedo: `dude_stable_owner_tripo_rgb_1b1bf3e8-...png`
  - It also has a normal map and a metallic-roughness map.
- **NOTE:** `src/episode2/assets/town/dude_stable_owner*` is excluded from the main pack. It ships inside `ep2_extras.pck`: `ep2_extras.gd` `STABLE_DUDE`, packed by `tools/ep2_extras/pack_extras.gd`. A repair only counts once it is in THAT pack, so check the packed, imported `.ctex` and `.scn`, not only the source PNG.
- **Previous repair (FIX THE SHIT 3, H1):**
  - `tools/ep2_forge/dude_face_repair.py`
  - his image `docs/founder-feedback/2026-12-12_fix_the_shit_3/images/h1_dude_face.png`
- **Related tools:**
  - `tools/ep2_forge/dude_black_sunglasses.py` and `dude_real_lenses.py`
  - `tools/ep2_blender/dude_black_lenses.py` and `stable_dude_lod.py` (an LOD! check whether the far LOD carries an unrepaired texture)
- **Close shot:** `tools/ep2_shots/dude_face_shot.tscn`. Last round's look showed the cheek streak and the mouth-corner slash painted out, but two defects still left:
  - a PALE SLIT at the mouth
  - JAGGED BEARD SHARDS (likely geometry, not texture: Tripo spikes). For geometry, see `ep2-tripo-mesh-surgery`.
- **Test:** `tests/ep2_playtest_dude_test.tscn`

### Do
1. Find the exact file the shipped game loads for Dude: every LOD, and both the near and the far texture.
2. Capture his face at the conversation distance AND at the walk-up distance. Board the captures next to image5 and h1_dude_face.png.
3. Fix the mouth slit:
   - First decide whether it is texture (paint) or geometry (lip gap or inverted normals showing a backface). A pale slit is often a mouth cavity rendering with no texture.
   - For geometry, close it or tint it.
4. Fix the beard shards:
   - Remove or smooth the spiky beard triangles, or soften the beard outline.
   - Keep the beard; do not shave him.
   - Measure: no face triangle with an aspect ratio over N, and no spike sticking out from the beard surface.
5. Add a gate that fails on the old asset and passes on the new one (the mutation check).

## Rules that apply
- Headless Blender only (`blender-headless-render-safety`). Blender is pinned to 5.2.5; install it with `scripts/install-blender.sh`.
- `ship-visual-proof`: before/after captures. Change nothing else on either character: not his colours, not his outfit.
- Mind the pack budgets:
  - the main `index.pck` has only about 1.2 MB of headroom
  - `ep2_extras.pck` has about 1 MB of headroom (both limits are 199,229,440 B)

  Do not grow a texture. If a new sheet is needed, keep it at the old resolution and use lossy compression (compress/mode=1, lossy_quality=0.72), as 2026-12-15 did.
- Revert `.import` churn from `--import` runs. Never commit it.
- Do not call either item fixed from a test alone. Show the captures beside his images.
- Ship as `CLAUDE.md` says, without asking: commit, push, a draft PR, then `scripts/ship-to-master.sh`. Say "live" only after master's CI deploy proof (the butler step succeeds and the log says "Pushed to ...").
- Update the K1 and K5 rows in `FIX_THE_SHIT_5.md` and the 2026-12-15 entry in `STATUS.md` (not founder-verified).

## Done means
- **K1:** Inferno's shoulders and arms look the same in every place he appears, shown on one board next to image7. The extended delts gate covers every Inferno mesh the game loads.
- **K5:** Dude's face has no pale slit and no jagged shards at either distance, shown next to image5. A gate fails on the old asset and passes on the new one.
- Both items are shipped and live.
