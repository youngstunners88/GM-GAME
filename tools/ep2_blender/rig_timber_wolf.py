"""Rig and animate the bear woods' wolves: one skeleton and one set of clips, a body per coat.

    blender -b --python tools/ep2_blender/rig_timber_wolf.py -- <model.glb> <out.glb> [--wolf timber|gray|white|shadow] [--yaw deg] [--sheet <dir>] [--tris 22000]

gray and white start from prep_sculpted_wolf.py's output; their own landmarks are in BODIES, a `_L` / `_R` key where the sculpted legs
stand apart. Every body walks with the timber wolf's foot placement, whatever stance it was sculpted in.
`--wolf shadow` takes the mesh prep_shadow_wolf.py made: its own landmarks, size and stance.

Frame: the wolf faces Blender -Y (Godot +Z), paws on z = 0, withers about 0.86 m. `f` below is metres forward (= -y).
Skeleton: Root > Hips > Spine > Chest > Neck > Head > (Jaw, Ear_L/R); Chest > Scap > Hum > Rad > Paw (each side);
Hips > Fem > Tib > Met > Toe (each side); Hips > Tail1..3.
Weights: distance to the bone segments, gated by region, then smoothed over the welded surface.
Clips are computed, not keyed by hand: every paw follows a stance / swing path at the gait's ground speed and the leg is solved to it,
so a clip played at (real speed / authored speed) keeps its paws on the ground.
"""
import math
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]


def opt(name, default):
    return type(default)(argv[argv.index(name) + 1]) if name in argv else default


YAW = opt("--yaw", 0.0)
SHEET = opt("--sheet", "")
TRIS = opt("--tris", 22000)
TALL = 1.17            # paws to ear tips
FPS = 60

# landmarks: (forward, height) on the side view; `w` the half distance between the pair
J = {
    "hips": (-0.292, 0.783), "spine": (-0.034, 0.80), "chest": (0.225, 0.775), "neck": (0.411, 0.86), "head": (0.690, 0.965), "nose": (0.956, 0.84),
    "jaw": (0.775, 0.868), "jaw_t": (0.915, 0.797), "ear": (0.741, 1.07), "ear_t": (0.755, 1.164),
    "scap": (0.354, 0.869), "hum": (0.425, 0.60), "rad": (0.253, 0.52), "paw": (0.267, 0.166), "toe_f": (0.339, 0.023),
    "fem": (-0.363, 0.754), "tib": (-0.249, 0.51), "met": (-0.498, 0.295), "toe": (-0.464, 0.057), "toe_t": (-0.392, 0.018),
    "tail1": (-0.521, 0.826), "tail2": (-0.578, 0.597), "tail3": (-0.65, 0.396), "tail_t": (-0.728, 0.21),
}
WOLF = opt("--wolf", "timber")
SHADOW, SCULPTED = WOLF == "shadow", WOLF in ("gray", "white")
LIPS = ((0.060, 0.041), (0.190, -0.002), (0.245, -0.012), (0.068, 0.055))      # front of the mouth, its corner, jaw hinge, jaw tip: behind and below the nose
TAIL_W, TAIL_TOP, TAIL_UP, THIGH = 0.12, 9.0, 1.0, 9.0      # the brush's half width, root and share of the lift; how high the thigh may swing (its angle on the side view)
FALL, BACK = 0.0, 0.0                # how much lower / further back this body's elbows, belly and shoulders sit than the timber wolf's
W = {"scap": 0.08, "hum": 0.10, "rad": 0.095, "paw": 0.105, "toe_f": 0.112, "fem": 0.10, "tib": 0.11, "met": 0.10, "toe": 0.10, "toe_t": 0.105,
     "ear": 0.09, "ear_t": 0.115}
TAIL_AT, TAIL_LINE = [0.21, 0.40, 0.60, 0.77, 0.86], [-0.62, -0.555, -0.515, -0.505, -0.52]
if SHADOW:                           # measured on the prepared mesh (its own units), then brought to size
    TALL = 1.10
    K, SHIFT = TALL / 0.8038, -0.045
    J = {k: (f * K + SHIFT, z * K) for k, (f, z) in {
        "hips": (-0.200, 0.585), "spine": (-0.040, 0.590), "chest": (0.130, 0.570), "neck": (0.265, 0.585), "head": (0.440, 0.655), "nose": (0.6235, 0.5675),
        "jaw": (0.48, 0.58), "jaw_t": (0.60, 0.53), "ear": (0.462, 0.730), "ear_t": (0.476, 0.798),
        "scap": (0.187, 0.625), "hum": (0.236, 0.455), "rad": (0.170, 0.375), "paw": (0.222, 0.115), "toe_f": (0.282, 0.018),
        "fem": (-0.243, 0.545), "tib": (-0.172, 0.385), "met": (-0.322, 0.190), "toe": (-0.268, 0.040), "toe_t": (-0.205, 0.014),
        "tail1": (-0.370, 0.600), "tail2": (-0.420, 0.433), "tail3": (-0.466, 0.289), "tail_t": (-0.513, 0.155)}.items()}
    W = {k: x * K for k, x in {"scap": 0.060, "hum": 0.074, "rad": 0.078, "paw": 0.098, "toe_f": 0.107, "fem": 0.072, "tib": 0.088, "met": 0.086, "toe": 0.100,
                               "toe_t": 0.105, "ear": 0.055, "ear_t": 0.080}.items()}
    LIPS = ((0.036, 0.041), (0.138, -0.003), (0.200, -0.020), (0.045, 0.055))
    FALL, BACK = 0.045, 0.055
    TAIL_AT, TAIL_LINE = [z * K for z in (0.15, 0.216, 0.32, 0.433, 0.53, 0.60)], [f * K + SHIFT for f in (-0.415, -0.408, -0.386, -0.377, -0.372, -0.362)]
    TAIL_W, TAIL_TOP, TAIL_UP, THIGH = 0.078, 0.615 * K, 0.5, math.radians(-38)
REST_F, REST_FZ = J["toe_f"]
REST_H, REST_HZ = J["toe"]
MET_REST = math.atan2(J["met"][1] - J["toe"][1], J["met"][0] - J["toe"][0])     # the hind pastern's angle standing square

BODIES = {
    "timber": {}, "shadow": {},
    "gray": {
        "J": {"hips": (-0.31, 0.79), "spine": (-0.04, 0.80), "chest": (0.20, 0.775), "neck": (0.37, 0.86), "head": (0.61, 0.965), "nose": (0.873, 0.826),
              "ear": (0.665, 1.06), "ear_t": (0.69, 1.16), "scap": (0.32, 0.87),
              "hum_L": (0.40, 0.60), "rad_L": (0.27, 0.52), "paw_L": (0.335, 0.15), "toe_f_L": (0.42, 0.023),
              "hum_R": (0.36, 0.60), "rad_R": (0.215, 0.52), "paw_R": (0.255, 0.15), "toe_f_R": (0.335, 0.023),
              "fem_L": (-0.36, 0.755), "tib_L": (-0.25, 0.51), "met_L": (-0.455, 0.27), "toe_L": (-0.345, 0.045), "toe_t_L": (-0.285, 0.018),
              "fem_R": (-0.38, 0.755), "tib_R": (-0.29, 0.51), "met_R": (-0.54, 0.26), "toe_R": (-0.44, 0.045), "toe_t_R": (-0.38, 0.018),
              "tail1": (-0.555, 0.87), "tail2": (-0.625, 0.62), "tail3": (-0.68, 0.41), "tail_t": (-0.745, 0.21)},
        "tail": [-0.64, -0.575, -0.55, -0.57, -0.585], "lip": ((0.845, 0.777), (0.735, 0.828))},
    "white": {
        "J": {"hips": (-0.31, 0.79), "spine": (-0.04, 0.80), "chest": (0.20, 0.775), "neck": (0.37, 0.86), "head": (0.61, 0.965), "nose": (0.881, 0.84),
              "ear": (0.655, 1.06), "ear_t": (0.68, 1.16), "scap": (0.31, 0.87),
              "hum": (0.37, 0.60), "rad": (0.225, 0.52), "paw": (0.275, 0.15), "toe_f": (0.375, 0.023),
              "fem_L": (-0.36, 0.755), "tib_L": (-0.25, 0.51), "met_L": (-0.46, 0.26), "toe_L": (-0.335, 0.045), "toe_t_L": (-0.275, 0.018),
              "fem_R": (-0.39, 0.755), "tib_R": (-0.31, 0.51), "met_R": (-0.565, 0.26), "toe_R": (-0.475, 0.045), "toe_t_R": (-0.42, 0.018),
              "tail1": (-0.55, 0.84), "tail2": (-0.64, 0.62), "tail3": (-0.715, 0.41), "tail_t": (-0.785, 0.20)},
        "tail": [-0.66, -0.595, -0.565, -0.565, -0.58], "lip": ((0.838, 0.782), (0.740, 0.828))},
}
BODY = BODIES[WOLF]
J.update(BODY.get("J", {}))
TAIL_LINE = BODY.get("tail", TAIL_LINE)


def pt(k, side=0.0, x=None):
    own = k + ("_L" if side > 0 else "_R")
    f, z = J.get(own, J[k])
    return Vector((side * W.get(own, W.get(k, 0.0)) if x is None else x, -f, z))


def measure_legs(ob):
    """How far out each leg joint is, read off the body (a sculpted stance is not symmetrical)."""
    P = np.array([v.co for v in ob.data.vertices])
    for side, tag in ((1.0, "_L"), (-1.0, "_R")):
        for k in ("rad", "paw", "toe_f", "tib", "met", "toe", "toe_t"):
            f, z = J.get(k + tag, J[k])
            q = P[(np.abs(P[:, 2] - z) < 0.03) & (np.abs(-P[:, 1] - f) < 0.05) & (P[:, 0] * side > 0.015)]
            if k not in ("rad", "tib") and len(q) > 4:
                W[k + tag] = float((np.abs(q[:, 0]).min() + np.abs(q[:, 0]).max()) / 2)
        W["rad" + tag] = 0.5 * (W["hum"] + W["paw" + tag])
        W["tib" + tag] = 0.5 * (W["fem"] + W["met" + tag])
    print("LEGS", {k: round(v, 3) for k, v in W.items() if k[-2:] in ("_L", "_R")})


def coat(ob):
    """Albedo + normal only: fur is matt everywhere, so the roughness / metal maps are not worth their download."""
    m = ob.data.materials[0]
    m.name = "WolfCoat"
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    for k, v in (("Metallic", 0.0), ("Roughness", 0.86), ("Specular IOR Level", 0.25)):
        for l in list(b.inputs[k].links):
            m.node_tree.links.remove(l)
        b.inputs[k].default_value = v
    n = b.inputs["Base Color"].links[0].from_node
    name = "shadow_coat" if SHADOW else "wolf_coat"
    if n.type != "TEX_IMAGE":
        n = next(q for q in m.node_tree.nodes if q.type == "TEX_IMAGE" and q.image.name == "Image_0")
        m.node_tree.links.new(n.outputs["Color"], b.inputs["Base Color"])
    n.image.name = name
    for k in ("Emission Color", "Emission Strength"):    # the generator's glow map is black
        for l in list(b.inputs[k].links):
            m.node_tree.links.remove(l)
    b.inputs["Emission Strength"].default_value = 0.0
    m.node_tree.nodes.active = n
    for q in m.node_tree.nodes:
        if q.type == "NORMAL_MAP" and q.inputs["Color"].links:
            im = q.inputs["Color"].links[0].from_node.image
            im.name = name + "_normal"
            im.scale(1024, 1024)


MOUTH = {}


def open_mouth(ob):
    """The mouth is modelled shut: part the lips along their line, close both sides (palate, floor) and give him teeth and a tongue.
    Every vertex of the snout is tagged in the `lip` attribute: 1 goes with the skull, 2 with the jaw."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    nose = min(bm.verts, key=lambda v: v.co.y).co.copy()
    nf, nz = -nose.y, nose.z
    if "lip" in BODY:
        front, corner = BODY["lip"]
        J["jaw"], J["jaw_t"] = (corner[0] - 0.055, corner[1] + 0.010), (front[0] - 0.008, front[1] - 0.014)
    else:
        front, corner, J["jaw"], J["jaw_t"] = ((nf - back, nz - low) for back, low in LIPS)
    slope = (corner[1] - front[1]) / (corner[0] - front[0])

    def over(co):
        return co.z - (front[1] + (-co.y - front[0]) * slope)

    n = Vector((0, slope, 1)).normalized()
    faces = [f for f in bm.faces if all(-v.co.y > corner[0] for v in f.verts) and any(abs(over(v.co)) < 0.03 for v in f.verts)]
    geom = list({e for f in faces for e in f.edges}) + faces + list({v for f in faces for v in f.verts})
    cut = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, -front[0], front[1]), plane_no=n)["geom_cut"]
    edges = [e for e in cut if isinstance(e, bmesh.types.BMEdge)]
    bmesh.ops.split_edges(bm, edges=edges)
    lip = bm.verts.layers.int.new("lip")
    bm.verts.ensure_lookup_table()
    for v in bm.verts:
        if -v.co.y > corner[0] and v.link_faces:
            v[lip] = 1 if over(sum((f.calc_center_median() for f in v.link_faces), Vector()) / len(v.link_faces)) > 0 else 2
    chain = {1: [], 2: []}
    for v in bm.verts:
        if v[lip] and v.is_boundary and abs(over(v.co)) < 2e-3:
            chain[v[lip]].append(v)
    mats = []
    for name, col, rough in (("WolfMouth", (0.20, 0.035, 0.035, 1), 0.35), ("WolfTeeth", (0.80, 0.74, 0.58, 1), 0.3)):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = col
        b.inputs["Roughness"].default_value = rough
        ob.data.materials.append(m)
        mats.append(len(ob.data.materials) - 1)
    uv = bm.loops.layers.uv.active

    def face(vs, mat):
        f = bm.faces.new(vs)
        f.material_index = mat
        f.smooth = mat == mats[0]
        return f

    def cone(at, down, h, rad, tag):
        tip = bm.verts.new(at + Vector((0, 0.15 * h, -h if down else h)))
        ring = [bm.verts.new(at + Vector((rad * math.cos(t), rad * math.sin(t), 0))) for t in (0, 1.257, 2.513, 3.770, 5.027)]
        for v in ring + [tip]:
            v[lip] = tag
        for a, b in zip(ring, ring[1:] + ring[:1]):
            face((b, a, tip) if down else (a, b, tip), mats[1])

    for tag in (1, 2):
        left = sorted([v for v in chain[tag] if v.co.x >= 0], key=lambda v: v.co.y)
        right = sorted([v for v in chain[tag] if v.co.x < 0], key=lambda v: v.co.y)
        sign = -1 if tag == 1 else 1
        # a fan to a middle line set back from the lips: the mouth is hollow, not a lid
        hollow = 0.012 if tag == 1 else 0.006
        mid = [bm.verts.new(Vector((0, y, 0))) for y in np.linspace(-front[0] + 0.012, -corner[0] - 0.002, 7)]
        for v in mid:
            v[lip] = tag
            v.co.z = front[1] + (-v.co.y - front[0]) * slope - sign * hollow
        for side in (left, right):
            for a, b in zip(side, side[1:]):
                ia = min(range(7), key=lambda i: abs(mid[i].co.y - a.co.y))
                ib = min(range(7), key=lambda i: abs(mid[i].co.y - b.co.y))
                if a.co == b.co:
                    continue
                for tri in ((a, b, mid[ia]), (b, mid[ib], mid[ia])):
                    if len(set(tri)) == 3:
                        try:
                            f = face(tri, mats[0])
                        except ValueError:
                            continue
                        f.normal_update()
                        if f.normal.z * sign < 0:
                            f.normal_flip()
        # teeth: a small row, and the fangs a finger's width behind the front
        for sx in (left, right):
            if len(sx) < 2:
                continue
            ys = np.array([v.co.y for v in sx])
            xs = np.array([v.co.x for v in sx])
            for i, y in enumerate(np.linspace(-front[0] + 0.004, -corner[0] - 0.035, 11)):
                x = float(np.interp(y, ys, xs)) * 0.74
                z = front[1] + (-y - front[0]) * slope - sign * 0.003
                fang = i == (3 if tag == 1 else 2)
                cone(Vector((x, y, z)), tag == 1, (0.021 if tag == 1 else 0.019) if fang else 0.009, 0.0042 if fang else 0.0036, tag)
    ring = []
    for a in range(6):                                   # the tongue
        t = a / 5
        y = -front[0] + 0.020 + t * (0.77 * (front[0] - corner[0]) if SCULPTED else 0.10)
        w = 0.013 * math.sin(math.pi * (0.25 + 0.6 * t))
        z = front[1] + (-y - front[0]) * slope + 0.002
        ring.append([bm.verts.new((sx * w, y, z + (0.003 if sx == 0 else 0))) for sx in (-1, 0, 1)])
    for a in ring:
        for v in a:
            v[lip] = 2
    for a, b in zip(ring, ring[1:]):
        for k in range(2):
            f = face((a[k], a[k + 1], b[k + 1], b[k]), mats[0])
            f.normal_update()
            if f.normal.z < 0:
                f.normal_flip()
    MOUTH.update(corner=corner[0])
    bm.to_mesh(ob.data)
    bm.free()


def drop_slab(ob):
    """The generator stood the wolf on a thin slab: cut it away just under the paws and close the soles."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    z0 = min(v.co.z for v in bm.verts)
    cut = z0 + 0.0385
    g = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, cut), plane_no=(0, 0, 1), clear_inner=True)
    seen, best = set(), []
    for v in bm.verts:                       # what is left of the slab's rim is not joined to the wolf
        if v in seen:
            continue
        todo, part = [v], []
        seen.add(v)
        while todo:
            a = todo.pop()
            part.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in seen:
                    seen.add(b)
                    todo.append(b)
        if max(q.co.z for q in part) - cut > 0.05:
            best += part
    keep = set(best)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in keep], context="VERTS")
    rim = [e for e in bm.edges if e.is_boundary and all(abs(v.co.z - cut) < 1e-3 for v in e.verts)]
    bmesh.ops.holes_fill(bm, edges=rim, sides=0)
    bm.to_mesh(ob.data)
    bm.free()


def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SRC)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in meshes:
        o.data.transform(o.matrix_world)
        o.parent = None
        o.matrix_world = Matrix.Identity(4)
    for o in list(bpy.data.objects):
        if o not in meshes:
            bpy.data.objects.remove(o)
    ob = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.join()
    ob.data.transform(Matrix.Rotation(math.radians(YAW), 4, "Z"))
    if WOLF == "timber":
        drop_slab(ob)
    co = np.array([v.co for v in ob.data.vertices])
    mn, mx = co.min(0), co.max(0)
    s = TALL / (mx[2] - mn[2])
    ob.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation(Vector((0 if SHADOW else -(mn[0] + mx[0]) / 2, 0, -mn[2]))))
    n = len(ob.data.loop_triangles) or sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if n > TRIS * 1.05:
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = TRIS / n
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="d")
    co = np.array([v.co for v in ob.data.vertices])
    # nose-to-tail placement: the fore paws' middle under J["toe_f"]
    low = co[co[:, 2] < 0.05]
    fore = low[low[:, 1] < np.median(co[:, 1])]
    if SCULPTED:
        measure_legs(ob)
    else:
        ob.data.transform(Matrix.Translation(Vector((0, -SHIFT if SHADOW else -J["toe_f"][0] + 0.02 - fore[:, 1].mean(), 0))))
    ob.name = ob.data.name = WOLF.capitalize() + "Wolf"
    coat(ob)
    open_mouth(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


BONES = {}


def bones():
    def b(n, h, t, p):
        BONES[n] = (h, t, p)
    b("Root", Vector((0, 0, 0)), Vector((0, 0, 0.2)), None)
    b("Hips", pt("hips"), pt("spine"), "Root")
    b("Spine", pt("spine"), pt("chest"), "Hips")
    b("Chest", pt("chest"), pt("neck"), "Spine")
    b("Neck", pt("neck"), pt("head"), "Chest")
    b("Head", pt("head"), pt("nose"), "Neck")
    b("Jaw", pt("jaw"), pt("jaw_t"), "Head")
    b("Tail1", pt("tail1"), pt("tail2"), "Hips")
    b("Tail2", pt("tail2"), pt("tail3"), "Tail1")
    b("Tail3", pt("tail3"), pt("tail_t"), "Tail2")
    for s, sx in (("L", 1.0), ("R", -1.0)):
        b("Ear_" + s, pt("ear", sx), pt("ear_t", sx), "Head")
        b("Scap_" + s, pt("scap", sx), pt("hum", sx), "Chest")
        b("Hum_" + s, pt("hum", sx), pt("rad", sx), "Scap_" + s)
        b("Rad_" + s, pt("rad", sx), pt("paw", sx), "Hum_" + s)
        b("Paw_" + s, pt("paw", sx), pt("toe_f", sx), "Rad_" + s)
        b("Fem_" + s, pt("fem", sx), pt("tib", sx), "Hips")
        b("Tib_" + s, pt("tib", sx), pt("met", sx), "Fem_" + s)
        b("Met_" + s, pt("met", sx), pt("toe", sx), "Tib_" + s)
        b("Toe_" + s, pt("toe", sx), pt("toe_t", sx), "Met_" + s)


def armature():
    a = bpy.data.armatures.new("WolfRig")
    o = bpy.data.objects.new("WolfRig", a)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (h, t, p) in BONES.items():
        e = a.edit_bones.new(n)
        e.head, e.tail = h, t
        if p:
            e.parent = a.edit_bones[p]
    bpy.ops.object.mode_set(mode="OBJECT")
    return o


def seg_dist(P, a, b):
    ab = b - a
    t = np.clip(((P - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
    return np.linalg.norm(P - (a + t[:, None] * ab), axis=1)


def smooth01(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# how thick the body is round each bone: distances are measured in these units, so the ribcage does not lose its flank to a leg
RADIUS = {"Hips": .17, "Spine": .17, "Chest": .19, "Neck": .15, "Head": .12, "Jaw": .05, "Tail1": .07, "Tail2": .08, "Tail3": .08, "Ear": .05,
          "Scap": .09, "Hum": .09, "Rad": .05, "Paw": .05, "Fem": .12, "Tib": .07, "Met": .045, "Toe": .05}


def weights(ob, arm):
    P = np.array([v.co for v in ob.data.vertices])
    x, f, z = P[:, 0], -P[:, 1], P[:, 2]
    lip = np.array([a.value for a in ob.data.attributes["lip"].data])
    names = [n for n in BONES if n != "Root"]
    M = np.zeros((len(P), len(names)))
    # the long belly fur hangs below the elbows: between the legs it belongs to the trunk
    belly = np.zeros(len(P)) if not SCULPTED else smooth01(-f, -0.17, -0.11) * smooth01(f, -0.22, -0.16) * smooth01(z, 0.38, 0.42)
    for i, n in enumerate(names):
        h, t, _ = BONES[n]
        base = n.split("_")[0]
        d = seg_dist(P, np.array(h), np.array(t)) / RADIUS[base]
        w = 1.0 / (d + 0.12) ** 4
        if n[-2:] in ("_L", "_R"):
            sx = 1.0 if n.endswith("L") else -1.0
            w *= smooth01(sx * x, -0.012, 0.03 if base in ("Scap", "Hum", "Fem") else 0.012)
        if base in ("Rad", "Paw"):
            w *= smooth01(-z, -0.60 + FALL, -0.49 + FALL)
        if base in ("Tib", "Met", "Toe"):
            w *= smooth01(-z, -0.60 + FALL, -0.50 + FALL)
        if base in ("Hips", "Spine", "Chest", "Neck"):
            w *= np.maximum(smooth01(z, 0.44 - FALL, 0.55 - FALL), belly)
        if base in ("Rad", "Paw", "Tib", "Met", "Toe"):
            w *= 1 - belly
        if base in ("Scap", "Hum"):
            w *= smooth01(f, 0.10 - BACK, 0.22 - BACK) * smooth01(-z, -0.90, -0.70)
        if base == "Fem":
            w *= smooth01(-f, 0.08 - BACK / 2, 0.21 - BACK / 2) * smooth01(-z, -0.84, -0.66)
        if base.startswith("Tail"):
            w *= np.where(tail_mask(P), 1.0, 0.0)
        elif f.min() < -0.55:
            w *= np.where(tail_mask(P), 0.0, 1.0)
        if base in ("Fem", "Tib", "Met"):
            w *= np.where(tail_mask(P), 0.0, 1.0)
        if base in ("Head", "Jaw", "Ear"):
            w *= smooth01(f, J["head"][0] - 0.10, J["head"][0] + 0.03)
        if base == "Jaw" and MOUTH:
            w = np.where((lip == 2) | (f <= MOUTH["corner"]), w, 0.0)
            w *= smooth01(f, J["jaw"][0] - 0.02, MOUTH["corner"] + 0.02)
        if base == "Jaw":
            line = J["jaw"][1] + (f - J["jaw"][0]) * (J["jaw_t"][1] - J["jaw"][1]) / (J["jaw_t"][0] - J["jaw"][0])
            w *= smooth01(-(z - line), -0.004, 0.010) * smooth01(f, J["jaw"][0], J["jaw"][0] + 0.08) * 6
        if base == "Ear":
            w *= smooth01(z, J["ear"][1] - 0.01, J["ear"][1] + 0.04)
        M[:, i] = w
    M /= np.maximum(M.sum(1, keepdims=True), 1e-9)
    # smooth over the surface (coincident vertices welded, so texture seams never open)
    key = {}
    weld = np.zeros(len(P), int)
    for i, p in enumerate(np.round(P, 4)):
        weld[i] = key.setdefault((*p, int(lip[i])), len(key))
    n = len(key)
    A = np.zeros((n, len(names)))
    c = np.zeros(n)
    np.add.at(A, weld, M)
    np.add.at(c, weld, 1)
    A /= c[:, None]
    e = np.array([(weld[a], weld[b]) for a, b in (ed.vertices for ed in ob.data.edges)])
    e = e[e[:, 0] != e[:, 1]]
    for _ in range(7):
        S = np.zeros_like(A)
        k = np.zeros(n)
        for a, b in ((0, 1), (1, 0)):
            np.add.at(S, e[:, a], A[e[:, b]])
            np.add.at(k, e[:, a], 1)
        A = 0.5 * A + 0.5 * S / np.maximum(k, 1)[:, None]
    if SCULPTED:                                 # a longer blend where the brush leaves the croup
        near = np.zeros(n)
        near[weld] = smooth01(-f, 0.42, 0.50) * smooth01(z, 0.60, 0.72)
        for _ in range(14):
            S = np.zeros_like(A)
            for a, b in ((0, 1), (1, 0)):
                np.add.at(S, e[:, a], A[e[:, b]])
            A += (near * 0.5)[:, None] * (S / np.maximum(k, 1)[:, None] - A)
    M = A[weld]
    k = smooth01(f, MOUTH["corner"] - 0.005, MOUTH["corner"] + 0.03) * (lip > 0)
    for tag, bone in ((1, "Head"), (2, "Jaw")):          # past the corner of the mouth the lips do not pull on each other
        hard = np.zeros(len(names))
        hard[names.index(bone)] = 1
        kk = (k * (lip == tag))[:, None]
        M = M * (1 - kk) + hard * kk
    keep = np.argsort(-M, axis=1)[:, :4]
    for nme in names:
        ob.vertex_groups.new(name=nme)
    for vi in range(len(P)):
        ws = M[vi, keep[vi]]
        ws = ws / ws.sum()
        for g, wt in zip(keep[vi], ws):
            if wt > 0.004:
                ob.vertex_groups[names[g]].add([vi], float(wt), "REPLACE")
    m = ob.modifiers.new("Armature", "ARMATURE")
    m.object = arm
    ob.parent = arm


def tail_mask(P):
    """The brush hangs behind the thighs: behind the line from the croup down past the hock."""
    f, z, x = -P[:, 1], P[:, 2], P[:, 0]
    line = np.interp(z, TAIL_AT, TAIL_LINE)
    return (f < line) & (np.abs(x) < TAIL_W) & (z < TAIL_TOP)


# --- the pose solver ----------------------------------------------------------------------------------------------------------------

def Rx(a):      # + pitches the nose up (forward is -Y)
    return Matrix.Rotation(-a, 3, "X")


def Ry(a):      # roll about the forward axis
    return Matrix.Rotation(a, 3, "Y")


def Rz(a):      # + turns the nose to the wolf's left
    return Matrix.Rotation(a, 3, "Z")


class Pose:
    """World-space rotation per bone (relative to rest) + the root / hips offset; joints follow by forward kinematics."""

    def __init__(self):
        self.D = {n: None for n in BONES}
        self.root_loc = Vector((0, 0, 0))
        self.hips_loc = Vector((0, 0, 0))
        self.D["Root"] = Matrix.Identity(3)
        self.head = {}

    def rot(self, n):
        if self.D[n] is None:
            self.D[n] = self.rot(BONES[n][2])
        return self.D[n]

    def add(self, n, m):
        """Turn a bone (and all that hangs off it) by m relative to its parent."""
        self.D[n] = self.rot(BONES[n][2]) @ m

    def at(self, n):
        p = BONES[n][2]
        if p is None:
            return self.root_loc.copy()
        q = self.at(p) + self.rot(p) @ (BONES[n][0] - BONES[p][0])
        if n == "Hips":
            q += self.rot(p) @ self.hips_loc
        return q


def ang(v):
    """Planar angle of a vector on the side view (forward, up)."""
    return math.atan2(v.z, -v.y)


def aim(pose, n, direction):
    """Point a bone along `direction` in the side plane, keeping the parent's sideways lean out of it."""
    rest = BONES[n][1] - BONES[n][0]
    pose.D[n] = Rx(ang(direction) - ang(rest)) @ pose.sway


def two_bone(a, c, l1, l2, bend):
    """The middle joint between a and c on the side plane; bend +1 puts it forward of the line, -1 behind."""
    d = Vector((0, c.y - a.y, c.z - a.z))
    L = min(max(d.length, abs(l1 - l2) + 1e-3), l1 + l2 - 1e-3)
    u = d.normalized()
    k = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
    h = math.sqrt(max(l1 * l1 - k * k, 0))
    side = Vector((0, -abs(u.z), u.y * (1 if u.z < 0 else -1) * -1))      # perpendicular, forward side
    side = Vector((0, u.z, -u.y)) if u.z < 0 else Vector((0, -u.z, u.y))
    return a + u * k + side * h * bend, a + u * L


def seglen(n):
    v = BONES[n][1] - BONES[n][0]
    return math.hypot(v.y, v.z)


def fore(pose, s, foot_f, foot_z, lean, scap):
    """Fore leg to a paw at (foot_f, foot_z); `lean`: the pastern's angle, + = wrist behind the toes; `scap`: the blade's swing."""
    pose.add("Scap_" + s, Rx(scap))
    sh = pose.at("Hum_" + s)
    toe = Vector((sh.x, -foot_f, foot_z))
    rest = BONES["Paw_" + s][0] - BONES["Paw_" + s][1]
    a = ang(rest) + lean
    wrist = toe + Vector((0, -math.cos(a), math.sin(a))) * seglen("Paw_" + s)
    el, wr = two_bone(sh, wrist, seglen("Hum_" + s), seglen("Rad_" + s), -1)
    aim(pose, "Hum_" + s, el - sh)
    aim(pose, "Rad_" + s, wr - el)
    aim(pose, "Paw_" + s, toe - wrist)


def hind(pose, s, foot_f, foot_z, lean, toe_flex=0.0):
    hp = pose.at("Fem_" + s)
    toe = Vector((hp.x, -foot_f, foot_z))
    a = MET_REST + lean
    hock = toe + Vector((0, -math.cos(a), math.sin(a))) * seglen("Met_" + s)
    st, hk = two_bone(hp, hock, seglen("Fem_" + s), seglen("Tib_" + s), 1)
    if ang(st - hp) > THIGH:                 # the knee stays under the flank: the shin takes up the rest
        st = hp + Vector((0, -math.cos(THIGH), math.sin(THIGH))) * seglen("Fem_" + s)
        hk = st + (hock - st).normalized() * seglen("Tib_" + s)
    aim(pose, "Fem_" + s, st - hp)
    aim(pose, "Tib_" + s, hk - st)
    down = min(math.sin(a), max(hk.z - foot_z, 0.0) / seglen("Met_" + s))      # never through the ground
    aim(pose, "Met_" + s, Vector((0, math.copysign(math.sqrt(1 - down * down), math.cos(a)), -down)) if SHADOW else toe - hock)
    pose.D["Toe_" + s] = Rx(toe_flex) @ pose.sway


def paw_path(ph, duty, travel, centre, ground, lift, late=0.5):
    """(forward, height, u) of a paw at cycle phase ph: u < 0 in stance (-1..0), 0..1 through the swing."""
    ph %= 1.0
    if ph < duty:
        k = ph / duty
        return centre + travel * (0.5 - k), ground, k - 1.0
    u = (ph - duty) / (1 - duty)
    v = -travel / duty * (1 - duty)                         # the ground's speed in swing units: leaves and lands without a jerk
    p0, p1 = centre - travel / 2, centre + travel / 2
    h00, h10, h01, h11 = 2 * u**3 - 3 * u**2 + 1, u**3 - 2 * u**2 + u, -2 * u**3 + 3 * u**2, u**3 - u**2
    damp = 0.45
    f = h00 * p0 + h10 * v * damp + h01 * p1 + h11 * v * damp
    w = u ** (math.log(0.5) / math.log(late))
    return f, ground + lift * math.sin(math.pi * w) ** 1.4, u


def bump(u, a, b, c):
    """0 at a and c, 1 at b."""
    if u <= a or u >= c:
        return 0.0
    k = (u - a) / (b - a) if u < b else (c - u) / (c - b)
    return k * k * (3 - 2 * k)


def body(pose, z=0.0, fwd=0.0, pitch=0.0, flex=0.0, yaw=0.0, roll=0.0, neck=0.0, head=0.0, neck_yaw=0.0, jaw=0.0, tail=0.0, tail_side=0.0,
         tail_curl=0.0, ears=0.0):
    """The trunk: `flex` > 0 rounds the back and tucks the hips under, < 0 stretches it out."""
    pose.hips_loc = Vector((0, -fwd, z))
    pose.sway = Ry(roll)
    pose.D["Hips"] = Rz(-yaw) @ Rx(pitch - flex * 0.55) @ Ry(roll)
    # keep the trunk's middle where it was: the hips swing about the loin
    mid = pt("spine") - pt("hips")
    pose.hips_loc += mid - pose.D["Hips"] @ mid
    pose.add("Spine", Rx(flex * 0.62) @ Rz(yaw))
    pose.add("Chest", Rx(flex * 0.42) @ Rz(yaw))
    pose.add("Neck", Rx(neck) @ Rz(neck_yaw * 0.5))
    pose.add("Head", Rx(head) @ Rz(neck_yaw * 0.5))
    pose.add("Jaw", Rx(-jaw))
    pose.add("Tail1", Rx(tail * TAIL_UP) @ Rz(tail_side))
    pose.add("Tail2", Rx(tail_curl) @ Rz(tail_side))
    pose.add("Tail3", Rx(tail_curl) @ Rz(tail_side))
    for s in "LR":
        pose.add("Ear_" + s, Rx(ears))


S = math.sin
C = math.cos
T2 = 2 * math.pi


def gait(phases, duty, stride, lift_f, lift_h, trunk, fold_f, fold_h, cf=-0.035, ch=0.02):
    travel = stride * duty

    def fn(p):
        pose = Pose()
        body(pose, **trunk(p))
        for s in "LR":
            f, z, u = paw_path(p - phases["F" + s], duty, travel, REST_F + cf, REST_FZ, lift_f, 0.42)
            if u < 0:
                k = u + 1
                lean = 0.18 * (1 - k) - 0.62 * k * k                # lands on a braced pastern, rolls off the toes
                sc = 0.20 - 0.42 * k
            else:
                lean = -0.62 * (1 - u) ** 2 + 0.18 * u * u - fold_f * bump(u, 0.0, 0.42, 0.95)
                sc = -0.22 + 0.42 * u * u * (3 - 2 * u)
            k_sp = min(1.0, travel / 0.6)
            fore(pose, s, f, z, lean * (0.4 + 0.6 * k_sp), sc * k_sp)
            f, z, u = paw_path(p - phases["H" + s], duty, travel, REST_H + ch, REST_HZ, lift_h, 0.45)
            if u < 0:
                k = u + 1
                lean, tf = 0.10 * (1 - k) - 0.55 * k * k, 0.0
                tf = 0.5 * k * k
            else:
                lean = -0.55 * (1 - u) ** 2 + 0.10 * u * u - fold_h * bump(u, 0.0, 0.4, 0.95)
                tf = 0.5 * (1 - u) ** 2 - 0.5 * bump(u, 0.05, 0.4, 0.9)
            hind(pose, s, f, z, lean * (0.4 + 0.6 * k_sp), tf)
        return pose
    return fn


def gallop_trunk(p):
    fl = C(T2 * (p - 0.92))                      # rounded in the gathered flight, stretched between hind push and fore landing
    return dict(z=-0.035 + 0.030 * C(2 * T2 * (p - 0.84)), fwd=0.02 * S(T2 * p), pitch=0.075 * S(T2 * (p - 0.12)), flex=0.10 + 0.36 * fl,
                roll=0.025 * S(T2 * p), yaw=0.03 * S(T2 * p), neck=-0.34 - 0.13 * fl - 0.05 * S(T2 * p), head=0.20 - 0.03 * fl, jaw=0.20 + 0.05 * S(T2 * p),
                tail=-0.95 - 0.16 * S(T2 * (p - 0.1)), tail_curl=-0.12 - 0.16 * S(T2 * (p - 0.28)), tail_side=0.05 * S(T2 * p), ears=0.45)


def trot_trunk(p):
    return dict(z=-0.015 + 0.018 * C(2 * T2 * (p - 0.46)), pitch=0.012 * S(2 * T2 * p), flex=0.03 + 0.03 * S(2 * T2 * p), yaw=0.035 * S(T2 * p),
                roll=0.02 * S(T2 * p), neck=-0.26 + 0.02 * S(2 * T2 * (p + 0.1)), head=0.14, neck_yaw=-0.04 * S(T2 * p), jaw=0.05,
                tail=-0.30 - 0.05 * S(2 * T2 * p), tail_curl=-0.05, tail_side=0.10 * S(T2 * p), ears=0.0)


def walk_trunk(p):
    return dict(z=-0.018 + 0.010 * C(2 * T2 * (p - 0.12)), pitch=0.01 * S(2 * T2 * p), flex=0.05, yaw=0.05 * S(T2 * (p + 0.1)), roll=0.025 * S(T2 * p),
                neck=-0.34 + 0.05 * S(2 * T2 * (p + 0.05)), head=0.22 - 0.03 * S(2 * T2 * p), neck_yaw=-0.05 * S(T2 * p), tail=-0.10, tail_curl=-0.03,
                tail_side=0.10 * S(T2 * p), ears=0.0)


def stand(pose, spread=0.0, low=0.0):
    for s, k in (("L", 1.0), ("R", -1.0)):
        fore(pose, s, REST_F + 0.02 + 0.05 * spread * k, REST_FZ, 0.0, 0.06 * k * spread)
        hind(pose, s, REST_H + 0.0 - 0.07 * spread * k, REST_HZ, -0.06 * k * spread)


def alert(p):
    pose = Pose()
    br = S(3 * T2 * p)
    body(pose, z=-0.055 + 0.004 * br, pitch=-0.05, flex=0.05 + 0.012 * br, neck=-0.52 + 0.03 * S(T2 * p), head=0.40 - 0.02 * S(T2 * p), jaw=0.11 + 0.02 * br,
         tail=-0.62 - 0.05 * S(T2 * p), tail_curl=-0.10, tail_side=0.05 * S(T2 * p), ears=0.10, yaw=0.015 * S(T2 * p))
    stand(pose, 1.0)
    return pose


def idle(p):
    pose = Pose()
    br = S(2 * T2 * p)
    body(pose, z=-0.012 + 0.003 * br, flex=0.02 + 0.010 * br, neck=-0.06 + 0.03 * S(T2 * p), head=0.03, neck_yaw=0.10 * S(T2 * p), tail=0.0, tail_side=0.06 * S(T2 * p))
    stand(pose, 0.6)
    return pose


def env(t, *keys):
    """Smooth piecewise curve through (time, value)."""
    if t <= keys[0][0]:
        return keys[0][1]
    for (a, va), (b, vb) in zip(keys, keys[1:]):
        if t <= b:
            k = (t - a) / (b - a)
            return va + (vb - va) * k * k * (3 - 2 * k)
    return keys[-1][1]


def howl(p):
    pose = Pose()
    up = env(p, (0, 0), (0.22, 1), (0.80, 1), (1, 0))
    tr = S(T2 * p * 11) * 0.012 * up
    body(pose, z=-0.03 - 0.01 * up, pitch=0.05 * up, flex=0.04 - 0.10 * up, neck=-0.45 * (1 - up) + 0.52 * up + tr, head=0.34 * (1 - up) + 0.62 * up + tr, jaw=0.05 + 0.24 * up,
         tail=-0.35 + 0.25 * up, tail_curl=-0.06, ears=0.10 + 0.55 * up)
    stand(pose, 0.8)
    return pose


def bark(p):
    pose = Pose()
    b = max(bump(p, 0.08, 0.17, 0.36), bump(p, 0.46, 0.55, 0.78))
    body(pose, z=-0.055 + 0.012 * b, fwd=0.05 * b, pitch=-0.05 + 0.05 * b, flex=0.07 - 0.10 * b, neck=-0.50 + 0.26 * b, head=0.40 - 0.10 * b, jaw=0.08 + 0.50 * b,
         tail=-0.62 - 0.10 * b, tail_curl=-0.10, ears=0.10 + 0.25 * b)
    stand(pose, 1.0)
    return pose


def lunge(p):
    pose = Pose()
    st = env(p, (0, 0), (0.30, 1), (0.62, 0.9), (1, 0))              # stretched out in the air
    bite = bump(p, 0.12, 0.38, 0.52)
    body(pose, z=env(p, (0, -0.10), (0.2, 0.0), (0.8, 0.0), (1, -0.09)), pitch=env(p, (0, 0.20), (0.35, 0.24), (0.75, -0.10), (1, -0.05)), flex=0.22 - 0.50 * st,
         neck=-0.30 + 0.12 * st, head=0.22 + 0.10 * bite, jaw=0.14 + 0.62 * bite, tail=-0.85, tail_curl=-0.18 + 0.2 * p, ears=0.75)
    for s, k in (("L", 0.0), ("R", 0.07)):
        r = env(p, (0, 0.10), (0.25 + k, 0.38), (0.6, 0.36), (1, 0.08))
        fz = env(p, (0, 0.06), (0.22 + k, 0.36), (0.6, 0.26), (0.95, 0.0), (1, 0.0))
        fore(pose, s, REST_F + r, REST_FZ + fz, env(p, (0, -0.8), (0.3, 0.1), (1, 0.2)), 0.35 * st)
        r = env(p, (0, 0.14), (0.24 + k, -0.36), (0.6, -0.34), (1, 0.22))
        hz = env(p, (0, 0.0), (0.16, 0.0), (0.45 + k, 0.20), (0.75, 0.20), (1, 0.02))
        hind(pose, s, REST_H + r, REST_HZ + hz, env(p, (0, 0.1), (0.28, -0.75), (0.6, -0.6), (1, 0.0)), 0.5 * st)
    return pose


def hit(p):
    pose = Pose()
    b = bump(p, 0.0, 0.22, 1.0)
    body(pose, z=-0.05 - 0.05 * b, pitch=-0.06 * b, flex=0.05 + 0.25 * b, yaw=0.20 * b, roll=0.16 * b, neck=-0.40 - 0.20 * b, head=0.25 + 0.10 * b, neck_yaw=0.45 * b,
         jaw=0.07 + 0.30 * b, tail=-0.30 + 0.45 * b, ears=0.10 + 0.6 * b)
    stand(pose, 1.0)
    return pose


def death(p):
    """Forelegs go, the chest ploughs in, he rolls on his flank and lies still."""
    pose = Pose()
    fall = env(p, (0, 0), (0.34, 1))
    roll = env(p, (0.12, 0), (0.50, 1.06), (0.62, 0.97), (0.74, 1.0))
    lie = env(p, (0.30, 0), (0.75, 1))
    ang_r = roll * math.radians(86)
    pose.D["Root"] = Ry(ang_r)
    pose.root_loc = Vector((-0.40 * S(ang_r), 0, 0.155 * S(ang_r)))
    body(pose, z=-0.16 * fall * (1 - lie), pitch=-0.24 * fall * (1 - roll * 0.9), flex=0.20 * fall + 0.02 * lie, neck=-0.25 - 0.30 * fall + 0.42 * lie,
         head=0.15 - 0.10 * lie, neck_yaw=0.35 * fall * (1 - lie) - 0.16 * lie, jaw=0.10 + 0.14 * lie, tail=-0.45 + 0.40 * lie, tail_side=-0.12 * lie, ears=0.5)
    R = pose.D["Root"]
    hips = pose.D["Hips"]
    for n in ("Spine", "Chest", "Neck", "Head", "Jaw", "Ear_L", "Ear_R", "Tail1", "Tail2", "Tail3"):
        pose.D[n] = R @ pose.D[n]
    pose.D["Hips"] = R @ hips
    for s, k in (("L", 1.0), ("R", -1.0)):
        for n, a in (("Scap_", 0.25 * fall), ("Hum_", -0.55 * fall + 0.45 * lie), ("Rad_", 0.55 * fall - 0.10 * lie * k), ("Paw_", -0.75 * fall + 0.20 * lie),
                     ("Fem_", 0.35 * fall - 0.25 * lie + 0.10 * k * lie), ("Tib_", -0.55 * fall + 0.22 * lie), ("Met_", 0.45 * fall - 0.35 * lie), ("Toe_", -0.3 * lie)):
            pose.add(n + s, Rx(a))
        drop = -0.10 * lie
        pose.D["Scap_" + s] = pose.D["Scap_" + s] @ Ry(drop)
        pose.add("Hum_" + s, Rx(-0.55 * fall + 0.45 * lie))
        pose.add("Rad_" + s, Rx(0.55 * fall - 0.10 * lie * k))
        pose.add("Paw_" + s, Rx(-0.75 * fall + 0.20 * lie))
    return pose


GALLOP = {"HL": 0.0, "HR": 0.11, "FL": 0.42, "FR": 0.55}
TROT = {"HL": 0.0, "FR": 0.02, "HR": 0.5, "FL": 0.52}
WALK = {"HL": 0.0, "FL": 0.25, "HR": 0.5, "FR": 0.75}
CLIPS = {          # name: (seconds, loops, pose function)
    "gallop": (0.335, True, gait(GALLOP, 0.205, 9.0 * 0.335, 0.24, 0.20, gallop_trunk, 1.15, 0.55, 0.02, 0.10)),
    "trot": (0.45, True, gait(TROT, 0.40, 3.4 * 0.45, 0.13, 0.11, trot_trunk, 0.95, 0.40)),
    "walk": (0.95, True, gait(WALK, 0.62, 1.35 * 0.95, 0.075, 0.06, walk_trunk, 0.75, 0.30)),
    "idle": (3.0, True, idle), "alert": (2.0, True, alert), "howl": (3.4, False, howl), "bark": (0.95, False, bark),
    "lunge": (0.52, False, lunge), "hit": (0.45, False, hit), "death": (1.25, False, death),
}


def bake(arm):
    rest = {b.name: b.matrix_local.to_3x3() for b in arm.data.bones}
    arm.animation_data_create()
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    for name, (secs, loops, fn) in CLIPS.items():
        act = bpy.data.actions.new(name)
        arm.animation_data.action = act
        n = max(2, round(secs * FPS))
        last = {}
        for i in range(n + 1):
            p = i / n
            pose = fn(p % 1.0 if loops else p)
            for b in BONES:
                pb = arm.pose.bones[b]
                par = BONES[b][2]
                Dp = pose.rot(par) if par else Matrix.Identity(3)
                q = (rest[b].inverted() @ Dp.inverted() @ pose.rot(b) @ rest[b]).to_quaternion()
                if b in last and last[b].dot(q) < 0:
                    q.negate()
                last[b] = q
                pb.rotation_quaternion = q
                pb.keyframe_insert("rotation_quaternion", frame=i)
                if b in ("Root", "Hips"):
                    pb.location = rest[b].inverted() @ (pose.root_loc if b == "Root" else pose.hips_loc)
                    pb.keyframe_insert("location", frame=i)
        tr = arm.animation_data.nla_tracks.new()
        tr.name = name
        st = tr.strips.new(name, 0, act)
        st.name = name
        arm.animation_data.action = None
        tr.mute = True
    for t in arm.animation_data.nla_tracks:
        t.mute = False


def sheet(ob, arm, out):
    """Side-view contact sheet of every clip, for a person to look at."""
    import os
    os.makedirs(out, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 480, 330
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.display.shading.background_type = "VIEWPORT"
    sc.display.shading.background_color = (0.5, 0.52, 0.5)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.35
    view = opt("--view", "side")
    cam.location = (6, 0, 0.62) if view == "side" else (4.2, -4.2, 2.2)
    cam.rotation_euler = (math.pi / 2, 0, math.pi / 2) if view == "side" else (math.radians(74), 0, math.radians(45))
    fl = bpy.data.objects.new("g", bpy.data.meshes.new("g"))
    fl.data.from_pydata([(-2, -2, 0), (2, -2, 0), (2, 2, 0), (-2, 2, 0)], [], [(0, 1, 2, 3)])
    sc.collection.objects.link(fl)
    tracks = arm.animation_data.nla_tracks
    only = opt("--clips", "").split(",") if "--clips" in argv else list(CLIPS)
    for t in tracks:
        t.mute = True
    for t in tracks:
        if t.name not in only:
            continue
        t.mute = False
        n = int(t.strips[0].frame_end)
        for k in range(8):
            sc.frame_set(round(n * k / (8 if CLIPS[t.name][1] else 7)))
            sc.render.filepath = f"{out}/{t.name}_{k}.png"
            bpy.ops.render.render(write_still=True)
        t.mute = True
    for t in tracks:
        t.mute = False
    bpy.data.objects.remove(fl)
    bpy.data.objects.remove(cam)


def main():
    ob = load()
    bones()
    arm = armature()
    weights(ob, arm)
    sc = bpy.context.scene
    sc.render.fps = FPS
    bake(arm)
    print("WOLF tris", sum(len(p.vertices) - 2 for p in ob.data.polygons), "verts", len(ob.data.vertices))
    if SHEET:
        sheet(ob, arm, SHEET)
    sc.frame_set(0)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                              export_image_format="JPEG", export_jpeg_quality=92, export_yup=True, export_skins=True, export_def_bones=False)


if __name__ == "__main__":
    main()
