---
name: ep2-cow-grazing
description: The ranch cow (and any four-legged grazer) really eats the grass, with a whole chest and neck. TRIGGER on "the cows aren't eating the grass", "something is wrong with their chests", a neck that folds or tears, a mouth that hovers over the ground, a new grazing animal, or edits to ep2_cow_rig.gd / ranch_cow.glb.
---

# A grazing cow: lips in the grass, chest in one piece

| Fault seen | Cause | Fix |
|---|---|---|
| The mouth hovers over the grass | One neck bone cannot reach the ground, so the head was only tipped | A second neck bone (`Neck2`) and a reach measured from the drawn lips (`muzzle_height()`), `src/episode2/actors/ep2_cow_rig.gd` |
| The chest folds like paper | The skin jumps from the chest bone to the neck bone between two neighbouring points | `tools/ep2_forge/cow_neck.py` spreads the change along the whole neck |

## Rules
1. **Measure the drawn lips against the ground**, never the head bone.
2. **Bend a neck over several joints.** One joint with a big angle always folds the skin at its root.
3. **No two joined skin points may differ much in how they follow a bone.** `cow_neck.py <file.glb> --check` prints the worst step.
4. She crops: the jaw works while the lips are down, she lifts her head to chew and look, then goes back. Step only when the head is up.
5. The same model is taken by the UFO: run its tests after a model change.

## Prove it
- `tests/ep2_cow_graze_test.tscn` (lips in the grass, chest skin, chewing).
- `tests/ep2_ufo_cow_test.tscn`, `tests/ep2_cow_backshot_law_test.tscn`.
- Pictures from the side and the front: `tools/ep2_shots/cow_studio.tscn`. Look at the chest, not only at the mouth.
- After changing the model: `python3 tools/ep2_forge/lossy_textures.py --check`.
