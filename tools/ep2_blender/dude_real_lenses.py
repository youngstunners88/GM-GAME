# Dude's sunglasses as real lenses (founder FIX THE SHIT 3 H1, 2026-12-12: "Dude's face is scared fucked up").
#
# Measured carrier (2026-12-13, real renderer, tools/ep2_shots/dude_face_shot.tscn): the Tripo model has frames but no lenses - the
# "lenses" are the face skin behind the frames. dude_black_sunglasses.py (2026-11-11) painted that skin black from the front. From
# any 3/4 angle the painted skin shows OUTSIDE the frames: big black blotches on his cheeks and temples (plus the original bake's
# own jagged black patches there). From the front it read as a mask; from the side, as a burnt face.
#
# This tool:
#   1. paints every near-black texel round his eyes (front and +-35/+-60 deg views, hit inside the lens outline grown by 1.5 cm,
#      and below the frame's own darkness) back to his skin tone (the median of the forehead and cheeks);
#   2. adds two real lenses: a new primitive on the same mesh (so the same skin), flat dark glass set into the frame, every vertex
#      weighted 100% to mixamorig:Head. Positions are taken from the imported pose (the glTF's first clip at frame 0, the pose the
#      lens outlines were drawn on) back to the bind pose through the head's skinning matrix, so they follow his head in every clip.
#   Nothing else in the GLB changes (the old primitive, skin, joints, clips and images stay byte for byte).
#
#   blender -b --factory-startup -P tools/ep2_blender/dude_real_lenses.py -- <dude.glb> <base_colour_in.png> <base_colour_out.png> <out.glb>
#   then: python3 tools/ep2_blender/glb_swap_image.py <out.glb> tripo_rgb <base_colour_out.png> <out.glb>
import bpy, sys, math, json, struct, mathutils
import numpy as np
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
glb, tex_in, tex_out, glb_out = argv[0], argv[1], argv[2], argv[3]
dbg = argv[4] if len(argv) > 4 else ""

# lens outlines, front view of the imported pose (x right, z up, metres; the model is 1 m tall and faces -Y) - from dude_black_sunglasses.py
def m(px, py):
    return (-0.025 + (px / 800.0 - 0.5) * 0.08, 0.783 - (py / 800.0 - 0.5) * 0.08)
LENSES = [
    [m(62, 322), m(352, 322), m(372, 352), m(250, 540), m(88, 516)],        # his right eye (image left)
    [m(455, 320), m(745, 312), m(735, 400), m(692, 512), m(548, 500)],      # his left eye
]
GROW = 0.02
CX, CZ, SPAN, N = -0.025, 0.785, 0.11, 600
PIVOT = mathutils.Vector((CX, 0.0, CZ))


def inside(poly, x, z):
    hit_ = False; j = len(poly) - 1
    for i in range(len(poly)):
        xi, zi = poly[i]; xj, zj = poly[j]
        if (zi > z) != (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi:
            hit_ = not hit_
        j = i
    return hit_


def grown(poly, g):
    cx = sum(p[0] for p in poly) / len(poly); cz = sum(p[1] for p in poly) / len(poly)
    out = []
    for x, z in poly:
        dx, dz = x - cx, z - cz; L = math.hypot(dx, dz)
        out.append((x + dx / L * g, z + dz / L * g))
    return out


ZONES = [grown(p, GROW) for p in LENSES]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
ob = max((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
arm = ob.parent
dg = bpy.context.evaluated_depsgraph_get()
ev = ob.evaluated_get(dg)
mesh = ev.to_mesh()
mesh.calc_loop_triangles()
verts = [ev.matrix_world @ v.co for v in mesh.vertices]
bvh = BVHTree.FromPolygons(verts, [tuple(t.vertices) for t in mesh.loop_triangles])
uv = mesh.uv_layers.active.data

# ---------- 1. the skin round his eyes back to skin ----------
img = bpy.data.images.load(tex_in)
w, h = img.size
px = np.empty(w * h * 4, dtype=np.float32)
img.pixels.foreach_get(px)
flat = px.reshape(-1, 4)
orig = flat.copy()


def texel(loc, idx):
    lt = mesh.loop_triangles[idx]
    a, b, c = (verts[i] for i in lt.vertices)
    ua, ub, uc = (uv[l].uv for l in lt.loops)
    p = mathutils.geometry.barycentric_transform(loc, a, b, c, mathutils.Vector((ua.x, ua.y, 0)),
                                                 mathutils.Vector((ub.x, ub.y, 0)), mathutils.Vector((uc.x, uc.y, 0)))
    tx = min(w - 1, max(0, int((p.x % 1.0) * w))); ty = min(h - 1, max(0, int((p.y % 1.0) * h)))
    return ty * w + tx


# skin tone: forehead band and the cheeks below the frames, front view
skin_samples = []
for x in np.linspace(-0.07, 0.02, 30):
    for z in list(np.linspace(0.81, 0.83, 6)) + list(np.linspace(0.755, 0.765, 3)):
        loc, nor, idx, _ = bvh.ray_cast(mathutils.Vector((x, -2.0, z)), mathutils.Vector((0, 1, 0)))
        if loc is not None:
            c = orig[texel(loc, idx), :3]
            if c[0] > c[1] * 1.1 and c[0] > c[2] * 1.15 and c.mean() > 0.15:
                skin_samples.append(c)
SKIN = np.median(np.array(skin_samples), axis=0)
print("DUDE_LENS skin tone %s from %d samples" % (np.round(SKIN, 3), len(skin_samples)))

# the lens planes (front of the frame, sampled just outside each outline; the lens sits 3 mm behind it)
LENS_Y = []
for poly in LENSES:
    ys = []
    for x, z in grown(poly, 0.004):
        loc, *_ = bvh.ray_cast(mathutils.Vector((x, -2.0, z)), mathutils.Vector((0, 1, 0)))
        if loc is not None:
            ys.append(loc.y)
    LENS_Y.append(float(np.median(ys)) + 0.003)
LENS_Y_MIN = min(LENS_Y)

marked = set()
for yaw_deg in (0.0, 35.0, -35.0, 60.0, -60.0):
    rot = mathutils.Matrix.Rotation(math.radians(yaw_deg), 3, "Z")
    direction = rot @ mathutils.Vector((0.0, 1.0, 0.0))
    for r in range(N):
        z = CZ + (0.5 - (r + 0.5) / N) * SPAN
        for c in range(N):
            x = CX + ((c + 0.5) / N - 0.5) * SPAN
            loc, nor, idx, _ = bvh.ray_cast(PIVOT + rot @ mathutils.Vector((x - CX, -2.0, z - CZ)), direction)
            if loc is None or not any(inside(Z, loc.x, loc.z) for Z in ZONES):
                continue
            if loc.y < LENS_Y_MIN + 0.001:     # in front of the lens: the frame itself, keep it
                continue
            t = texel(loc, idx)
            if orig[t, :3].max() < 0.10:      # painted lens black / the bake's black patches round the eyes
                marked.add(t)
marked = np.array(sorted(marked), dtype=np.int64)
# the soft edge of the old paint: texels next to a repainted one (2 texels out) that are still much darker than his skin
mask = np.zeros(w * h, dtype=bool); mask[marked] = True
mask = mask.reshape(h, w)
lum_t = (orig[:, :3] @ np.array([0.299, 0.587, 0.114])).reshape(h, w)
skin_lum = float(SKIN @ np.array([0.299, 0.587, 0.114]))
for _ in range(2):
    g = mask.copy(); g[1:] |= mask[:-1]; g[:-1] |= mask[1:]; g[:, 1:] |= mask[:, :-1]; g[:, :-1] |= mask[:, 1:]
    mask |= g & (lum_t < 0.5 * skin_lum)
edge = int(mask.sum()) - len(marked)
marked = np.flatnonzero(mask.reshape(-1))
print("DUDE_LENS dark edge texels %d" % edge)
flat[marked, :3] = SKIN
img.pixels.foreach_set(flat.reshape(-1))
img.filepath_raw = tex_out
img.file_format = "PNG"
img.save()
print("DUDE_LENS skin texels repainted %d (%.3f%% of the atlas)" % (len(marked), 100.0 * len(marked) / (w * h)))

# ---------- 2. real lenses ----------
head = arm.pose.bones["mixamorig:Head"]
S = (arm.matrix_world @ head.matrix @ head.bone.matrix_local.inverted() @ arm.matrix_world.inverted())
S_inv = S.inverted()
# check the skinning matrix against a vertex fully weighted to the head
hg = ob.vertex_groups["mixamorig:Head"].index
for v in ob.data.vertices:
    ws = {g.group: g.weight for g in v.groups}
    if ws.get(hg, 0.0) > 0.999:
        err = ((S @ (ob.matrix_world @ v.co)) - verts[v.index]).length
        print("DUDE_LENS head skinning check: vertex %d error %.5f m" % (v.index, err))
        assert err < 0.002, "head skinning matrix does not reproduce the imported pose"
        break

lens_pos, lens_nrm, lens_idx = [], [], []
for poly in LENSES:
    y = LENS_Y[LENSES.index(poly)]
    big = grown(poly, 0.003)                    # tucked under the frame's inner edge
    cx = sum(p[0] for p in big) / len(big); cz = sum(p[1] for p in big) / len(big)
    base = len(lens_pos)
    ring = [mathutils.Vector((cx, y - 0.0015, cz))] + [mathutils.Vector((x, y, z)) for x, z in big]   # a slight bulge at the centre
    for p in ring:
        r = S_inv @ p
        lens_pos.append((r.x, r.z, -r.y))      # Blender -> glTF axes
        n = (S_inv.to_3x3() @ mathutils.Vector((0, -1, 0))).normalized()
        lens_nrm.append((n.x, n.z, -n.y))
    k = len(big)
    for i in range(k):
        lens_idx += [base, base + 1 + i, base + 1 + (i + 1) % k]
    print("DUDE_LENS lens at y=%.4f, %d points" % (y, k))

with open(glb, "rb") as f:
    f.read(12)
    jl, _ = struct.unpack("<II", f.read(8)); doc = json.loads(f.read(jl))
    bl, _ = struct.unpack("<II", f.read(8)); blob = bytearray(f.read(bl))
head_joint = [doc["nodes"][j]["name"] for j in doc["skins"][0]["joints"]].index("mixamorig:Head")
nv = len(lens_pos)


def add_view(data, target=None):
    while len(blob) % 4:
        blob.append(0)
    off = len(blob)
    blob.extend(data)
    view = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
    if target:
        view["target"] = target
    doc["bufferViews"].append(view)
    return len(doc["bufferViews"]) - 1


def add_acc(arr, ctype, typ, target=None, minmax=False):
    v = add_view(arr.tobytes(), target)
    a = {"bufferView": v, "componentType": ctype, "count": int(arr.shape[0]), "type": typ}
    if minmax:
        a["min"] = [float(x) for x in arr.min(0)]; a["max"] = [float(x) for x in arr.max(0)]
    doc["accessors"].append(a)
    return len(doc["accessors"]) - 1


P = np.array(lens_pos, dtype=np.float32)
attrs = {
    "POSITION": add_acc(P, 5126, "VEC3", 34962, True),
    "NORMAL": add_acc(np.array(lens_nrm, dtype=np.float32), 5126, "VEC3", 34962),
    "TEXCOORD_0": add_acc(np.zeros((nv, 2), dtype=np.float32), 5126, "VEC2", 34962),
    "JOINTS_0": add_acc(np.tile(np.array([head_joint, 0, 0, 0], dtype=np.uint8), (nv, 1)), 5121, "VEC4", 34962),
    "WEIGHTS_0": add_acc(np.tile(np.array([255, 0, 0, 0], dtype=np.uint8), (nv, 1)), 5121, "VEC4", 34962),
}
doc["accessors"][attrs["WEIGHTS_0"]]["normalized"] = True
ind = add_acc(np.array(lens_idx, dtype=np.uint16), 5123, "SCALAR", 34963)
doc["materials"].append({"name": "dude_lens_glass", "doubleSided": True,
                         "pbrMetallicRoughness": {"baseColorFactor": [0.015, 0.016, 0.02, 1.0], "metallicFactor": 0.35, "roughnessFactor": 0.12}})
doc["meshes"][0]["primitives"].append({"attributes": attrs, "indices": ind, "material": len(doc["materials"]) - 1})
while len(blob) % 4:
    blob.append(0)
doc["buffers"][0]["byteLength"] = len(blob)
js = json.dumps(doc, separators=(",", ":")).encode()
js += b" " * ((4 - len(js) % 4) % 4)
with open(glb_out, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob)))
    f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
    f.write(struct.pack("<II", len(blob), 0x004E4942)); f.write(bytes(blob))
print("DUDE_LENS lenses: %d vertices, %d triangles, head joint %d -> %s" % (nv, len(lens_idx) // 3, head_joint, glb_out))
