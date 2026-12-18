"""Normalize the founder's Meshy-built "URANUS" saucer to the game's saucer contract (2026-12-18).

    blender -b --factory-startup -P tools/ep2_blender/normalize_meshy_ufo.py -- <raw.glb> <norm.glb> [--flip] [--no-mirror] [--emission 0.6] [--diameter 9.0] [--belly -0.62]

The contract src/episode2/actors/ep2_ufo_abduction.gd relies on (SAUCER_SCALE = 1.4, BELLY_Y = HOVER_Y - 0.62 * SAUCER_SCALE):
  * glTF +Y up: the glass dome points up, the URANUS underside panel faces down;
  * origin on the beam axis: the horizontal bounding-box centre is at x = z = 0;
  * the widest horizontal diameter is 9.0 m;
  * the lowest point (the underside / emitter) is at y = -0.62 m.

Meshy may return the saucer tilted (the reference still is a three-quarter view from below), so the disc's axis is found
by PCA: the direction of least vertex spread is the disc normal. The dome side is the side that reaches further from the
disc's mid-plane (the dome is tall, the belly is flat); --flip overrides that guess if a contact sheet shows it upside down.
UVs, materials and textures are untouched: only vertex positions/normals are transformed (mesh.transform).

Two repairs the 2026-12-18 generation (Meshy task 01a288a5-308f-7461-be6b-8090e11f1792) needed:
  * Meshy extruded the emblem's little rocket into a ~0.6 m spike hanging under the belly centre. Any vertices below an
    empty height gap (> 0.15 m) in the bottom 1.5 m are pressed up onto the belly (no hole), so the belly is the real panel.
  * The underside lettering came out mirrored for a viewer below. The saucer is radially symmetric, so it is mirrored in
    X (winding flipped back) and URANUS reads correctly from the ground. --no-mirror skips this.
  * In the game's warm desert light the dark teal hull read brown and the cyan/green strips went flat. The base-colour
    texture is also wired to emission at a modest strength (--emission, default 0.6; 0 disables): the near-black metal stays
    dark while the bright cyan strips, lime ring and lamps glow. No lights or VFX are added.
"""
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if len(argv) < 2:
    raise SystemExit("usage: ... -- <raw.glb> <norm.glb> [--flip] [--diameter 9.0] [--belly -0.62]")
SRC, DST = argv[0], argv[1]
FLIP = "--flip" in argv
MIRROR = "--no-mirror" not in argv
EMISSION = float(argv[argv.index("--emission") + 1]) if "--emission" in argv else 0.6
DIAMETER = float(argv[argv.index("--diameter") + 1]) if "--diameter" in argv else 9.0
BELLY = float(argv[argv.index("--belly") + 1]) if "--belly" in argv else -0.62

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
if not meshes:
    raise SystemExit("no mesh in " + SRC)

# Bake every object's world transform into its mesh data, then drop parents/empties so the export is clean.
for o in meshes:
    o.data.transform(o.matrix_world)
for o in list(bpy.context.scene.objects):
    if o.type == "MESH":
        o.parent = None
        o.matrix_world = Matrix.Identity(4)
    else:
        bpy.data.objects.remove(o, do_unlink=True)


def all_verts():
    return np.concatenate([np.array([v.co[:] for v in o.data.vertices]) for o in meshes])


# 1. Orientation by PCA. Blender is Z-up here (the glTF importer converted Y-up -> Z-up).
P = all_verts()
c = P.mean(axis=0)
_, _, vt = np.linalg.svd(P - c, full_matrices=False)
n = vt[2]                                  # least-spread direction = disc axis
h = (P - c) @ n
if -h.min() > h.max():                     # the dome reaches further from the mid-plane than the flat belly
    n = -n
if FLIP:
    n = -n
rot = Vector(n.tolist()).rotation_difference(Vector((0.0, 0.0, 1.0))).to_matrix().to_4x4()
for o in meshes:
    o.data.transform(rot)
print("disc axis", np.round(n, 3), "tilt from +Z %.1f deg" % np.degrees(np.arccos(np.clip(n[2], -1, 1))), "flip" if FLIP else "")

# 2. Scale to the widest horizontal diameter, 3. centre x/y on the beam axis, 4. belly at BELLY.
P = all_verts()
r = np.hypot(P[:, 0] - (P[:, 0].max() + P[:, 0].min()) / 2, P[:, 1] - (P[:, 1].max() + P[:, 1].min()) / 2)
s = DIAMETER / (2.0 * r.max())
for o in meshes:
    o.data.transform(Matrix.Scale(s, 4))
# Press a spike hanging under the belly up onto the belly: the first empty z gap > 0.15 m in the bottom 1.5 m.
P = all_verts()
zs = np.unique(np.round(np.sort(P[:, 2]), 4))
zs = zs[zs < zs[0] + 1.5]
gaps = np.nonzero(np.diff(zs) > 0.15)[0]
if len(gaps):
    floor = zs[gaps[0] + 1]
    pressed = 0
    for o in meshes:
        for v in o.data.vertices:
            if v.co.z < floor:
                v.co.z = floor
                pressed += 1
    print("pressed %d spike vertices up to the belly (%.3f m above the old lowest point)" % (pressed, floor - zs[0]))

# Mirror X so the underside lettering reads correctly from below; flip winding back so faces stay outward.
if MIRROR:
    for o in meshes:
        o.data.transform(Matrix.Scale(-1.0, 4, Vector((1.0, 0.0, 0.0))))
        o.data.flip_normals()
    print("mirrored X (underside lettering reads from below)")

P = all_verts()
t = Vector((-(P[:, 0].max() + P[:, 0].min()) / 2, -(P[:, 1].max() + P[:, 1].min()) / 2, BELLY - P[:, 2].min()))
for o in meshes:
    o.data.transform(Matrix.Translation(t))
    o.data.update()

P = all_verts()
print("bounds x [%.3f, %.3f] y [%.3f, %.3f] z [%.3f, %.3f]  scale %.4f" % (
    P[:, 0].min(), P[:, 0].max(), P[:, 1].min(), P[:, 1].max(), P[:, 2].min(), P[:, 2].max(), s))
print("horizontal diameter %.3f m (bbox x %.3f, y %.3f)" % (
    2 * np.hypot(P[:, 0], P[:, 1]).max(), np.ptp(P[:, 0]), np.ptp(P[:, 1])))

# Modest self-glow from the base-colour texture (glTF emissiveTexture + KHR_materials_emissive_strength).
if EMISSION > 0.0:
    for mat in {m for o in meshes for m in o.data.materials if m and m.use_nodes}:
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None or not bsdf.inputs["Base Color"].is_linked:
            continue
        src = bsdf.inputs["Base Color"].links[0].from_socket
        nt.links.new(src, bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = EMISSION
        print("emission %.2f from base colour on %s" % (EMISSION, mat.name))

for o in meshes:
    if o.name.startswith("Mesh") or o.name.startswith("mesh"):
        o.name = "UranusSaucer"
bpy.ops.export_scene.gltf(filepath=DST, export_format="GLB", export_yup=True, export_apply=True)
print("wrote", DST)
