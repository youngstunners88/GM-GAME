---
name: ep2-hammer-outlaw
description: Hammer's pistol men in GM Game Episode 2 wear the founder's own outlaw (Drive "Hammer men.glb", black hat with a red band, red bandana, holster) in three coats - on foot and mounted on the lake trail and on the day-88 rafts. Use when changing his model, rig, coats, gun hand or adding pistol men, and for "Hammer's men look like copies", "the bandit's arms stick out", "spike at the neck", "coat colours".
---

# The founder's outlaw as Hammer's pistol men

| What | Where |
|---|---|
| Model (20k triangles, 24 bones, clips Idle / Walk / Alert) | `src/episode2/extras/people/hammer_outlaw.glb` |
| Coats b and c (1K base colour; coat a is in the model) | `hammer_outlaw_coat_b.jpg`, `hammer_outlaw_coat_c.jpg` beside it |
| Which model, which coat | `Ep2HammerLoadout.pistol_model()`, `wear_coat(folk, index)` |
| Users | `lake_trail.gd` `_make_charger`, `_make_rider`; `river_cover.gd` `_spawn_raft` (`HAMMER_LOOKS` `coat`) |
| Rig script | `tools/ep2_motion/rig_outlaw.py` |
| Coat script | `tools/ep2_motion/outlaw_cloth.py` |

## Rules
- **Red is Hammer's mark:** the bandana and the hat band stay red in every coat. Never tint the whole man (`_tint_folk`): it stains his face.
- Winchester and Sharps men are a different body (`hammer_rifleman.glb`, baked poses). The three auction guards are the founder's own Tommy-gun
  men. Neither is replaced by the outlaw.
- One material per coat is shared by every man in it. A new coat is one more path in `OUTLAW_COATS`.

## Rebuilding him
1. Source: Drive file `1ugKcvI0-zY8QGxXOc383kslgYs7DalbK` (184 MB, 4.9 M triangles, no skeleton). Reduce it with meshoptimizer
   `simplify_with_attributes` (`tools/ep2_motion/outlaw_decimate.py`, normals + UVs weighted): 200k first, then the head (above 0.80 of his height) to 7.5k and the body to 12.5k with
   the shared border locked. An even reduction loses the face.
2. `rig_outlaw.py -- townsman_youth.glb <mesh.glb> 1.80 out.glb <debug>`. The donor is `townsman_youth`: its clips stand upright.
   The script carries his limbs into the donor's rest directions before binding. Without that his arms hang wide in every clip.
3. `outlaw_cloth.py` paints by body position, so sleeves change and the bandana of the same red does not.

## Traps
- Holster: only what lies past 0.207 m from his middle is holster. A wider region takes the trouser cloth with it (a dark flap by the thigh).
- The fingers have no bones. The right hand is closed in the mesh for the pistol grip.

## Proof
`tests/ep2_hammer_men_river_test.tscn` (the outlaw in three coats, barrels on target), then look:
`tools/ep2_shots/hammer_ridge_river_shot.tscn -- out=<dir> part=charge|rider|raft`.
