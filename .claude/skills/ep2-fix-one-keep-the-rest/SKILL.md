---
name: ep2-fix-one-keep-the-rest
description: Stops a fix from breaking something else on the same character, model or animation ("Don't fix something and then as a result break something else"). Read BEFORE changing any texture, UV, mesh, material, clip, gait or pose of Inferno, and use the same routine for any other Episode 2 character. TRIGGER on "you fixed X but broke Y", "not congruent", "different complexion", "it was better before", "like before", "his walk is fucked", or any edit to inferno_bull_rigged.glb, its pictures, or ep2_bull_gait.gd.
---
# Why it kept happening
Each repair looked at one complaint, from one side, and was proven by a check written for that complaint. What it cost elsewhere:

| The repair | What it broke, unseen |
|---|---|
| Arms "no zebra": the shared picture was painted black where the arms sampled it | his gloves, straps and chest use the same picture: blotched and blacked out |
| Back "no stripes": sides and back became flat colours | the back of the trousers no longer matched the front |
| Boots out of the floor: his legs were solved from nothing | his own walk was gone: a crouched shuffle |

All three passed their gates. The gates measured "the fault is gone", never "the rest is still him".

# The routine (every time, in this order)
1. **Write down what must not change**, in the `ship.py job` brief: the neighbours of the part you touch (front/back, left/right, walk/run, idle, gun, face).
2. **Pictures first:** `bash tools/ep2_forge/inferno_gates.sh before`. No "before" pictures, no edit.
3. **Find the source.** For how he looks it is `design/ep2/inferno_paint/tpose_founder.jpg`; for how he moves, the clip he was given. Compare
   with the source, not with yesterday's build: yesterday's build may already be a repair of a repair.
4. **Fix the cause at the source's level.** Never edit something shared (picture, clip library, material, skeleton) to cure one user of it. Give
   that part its own surface or its own copy.
5. **Keep, then correct.** Start from what he had and change the least: the clip with its boots levelled, not a new walk.
6. **After:** import, `bash tools/ep2_forge/inferno_gates.sh after`. Open every board and look at the parts you did NOT mean to change.
7. **A new gate has two halves:** the fault is gone AND what it could have cost is still there. Run it on the old version: it must fail there
   (`check-that-bites`).
8. If a gate stands in the way, find out what it protects. Replace it only by one that protects the same thing and more, and say so in the report.

# Where Inferno's look and walk live
| What | Tool | Gate |
|---|---|---|
| Whole look: front = the founder's picture, back = the same materials | `tools/ep2_forge/inferno_paint.py` | `inferno_look.py --check` -> `EP2_INFERNO_LOOK` |
| Walk and run: his clips, boots on the floor | `src/episode2/actors/ep2_bull_gait.gd` | `tests/ep2_bull_boots_test.tscn` -> `EP2_BULL_BOOTS` (boots AND stride, heel kick, height) |
| Everything about him together | `tools/ep2_forge/inferno_gates.sh` | `INFERNO_GATES: ALL PASS` |

**Repaint him only with `inferno_paint.py`.** `inferno_arm_fur_even.py`, `fix_inferno_arms_k1.py`, `fix_inferno_delts.py` and the rewriting modes of
`fix_inferno_shoulder_m2.py`, `fix_inferno_front_delt.py` and `inferno_back.py` are patches on the old picture; running them brings the old faults
back. Their `--check` modes stay.

# How the paint works, for tuning
- A triangle that squarely faces the picture and is not hidden in it shows the picture itself. The rest has a second texture (`back_grain`).
- Legs, boots, gloves, arms and horns: the back shows that same part's picture straight through him, so bands, folds and dirt meet at the sides.
- Everywhere else: cloth grown from a clean patch of the picture (`PATCHES`), in the colour the picture has nearest to it.
- `tpose_uv.npz` holds where each triangle lies on the picture. It belongs to this mesh: a new model needs a new one (`rig_inferno_new.py`).

# Any other character
Same routine: turntable + walk strip + the scene the founder saw, before and after, on one board. If the character has no such script yet, copy
`inferno_gates.sh` and change its scenes and gates.
