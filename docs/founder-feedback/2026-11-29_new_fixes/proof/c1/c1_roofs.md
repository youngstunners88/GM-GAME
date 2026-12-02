# C1: roofs closed (treasury, every building, Rich & Utah's Armory)

**Causes.**
1. Town kit `shell()` built two pitched roof slabs and no gable ends: the triangle between the wall top and the roof was open, front
   and back. The front was hidden only where the false front stood taller than the ridge (Treasury ridge 10.0 m vs parapet 9.7 m;
   Bldg_D similar). Buildings without an interior also had no ceiling.
2. `door_unit` shut/double doors: the transom glass stopped 28 cm (shut) / 16 cm (double) below the lintel - a real hole through the
   wall above the doors, and a 6 cm gap between the double leaves (image07: sky above the Treasury doors).
3. Armory (`build_armory2.py`): `roll=sx*ang` mirrored a roof slab, so the roof was a butterfly "V" (heights across, eave to eave:
   9.03, 8.23, 7.24, 8.23, 9.03) open to the sky along the sides; the slabs also stopped 0.3 m short of the false front and the back
   "gable" was a full rectangle. This is why "the roof of Rich and Utah" never got fixed: no earlier commit touched this builder's roof.

**Fix.** Gable-end prisms in the wall material, ridge cap, fascia and soffits on every kit building, ceilings everywhere; transom/fan-light
rails up to the lintel and a meeting stile; the Armory's slabs fall to both eaves, reach the false front, triangular gables both ends.
Streamed kit +59 KB, armory2 +3.7 KB. The pack-resident fallback `town_kit.glb` is unchanged (index.pck gate).

**Gate.** `tests/ep2_town_roofs_test` (CI pin `TOWN_ROOFS: 24 checks, 0 failed`): 600 rays per building from inside, none may reach the
sky; and from above each roof falls from the ridge to both eaves. Old GLBs: 6 failed (Treasury 6/600 escaped, Bldg_D 9, Bldg_E 13,
Bldg_F 7, Church 8, Armory2 profile V). New: 0 failed.

Board: `c1_roofs_before_after.jpg` (tools/ep2_shots/town_roofs_shot.tscn, gl_compatibility).
