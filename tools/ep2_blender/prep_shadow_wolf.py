"""Turn the supplied black-and-white wolf (one 5M-triangle mesh, no rig, body turned, head looking over its shoulder) into a light,
straight, symmetric mesh that rig_timber_wolf.py can skin.

    python tools/ep2_blender/prep_shadow_wolf.py <gray wolf 3d model.glb> <work.glb>      (a Python with bpy 4.2, or blender -b --python)

Weld the texture seams, turn the body onto -Y, unroll the neck along an arc, keep the left half (the outside of the bend: nothing there is
stretched), decimate it, bake the coat and the fur relief from the full mesh onto a fresh atlas, mirror.
"""
import json
import math
import struct
import sys

import bpy
import bmesh
import numpy as np

SRC, OUT = sys.argv[-2:]
BODY_YAW, HEAD_TURN = math.radians(-18.5), math.radians(71.5)
MID, CROSS, BEND_R = 0.063, 0.423, 0.15        # the spine's line, where the head's line crosses it, the arc that joins them
HALF_TRIS, TEX = 12500, 2048


def read_glb(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j, base = json.loads(raw[20:20 + n]), 20 + n + 8

    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(raw, t, a["count"] * k, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
    p = j["meshes"][0]["primitives"][0]
    v = j["bufferViews"][j["images"][0]["bufferView"]]
    open(OUT + ".coat.jpg", "wb").write(raw[base + v.get("byteOffset", 0):][:v["byteLength"]])
    P = acc(p["attributes"]["POSITION"]).astype(np.float64)
    return np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1), acc(p["attributes"]["TEXCOORD_0"]), acc(p["indices"]).reshape(-1, 3).astype(np.int64)


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def straighten(P):
    """(left, -forward, up): body on -Y, head in line with it, the midline on x = 0."""
    u = np.array([math.cos(BODY_YAW), math.sin(BODY_YAW)])
    f, l, z = P[:, :2] @ u, P[:, :2] @ np.array([-u[1], u[0]]) - MID, P[:, 2]
    f0 = CROSS - BEND_R * math.tan(HEAD_TURN / 2)
    df, dl = f - f0, l + BEND_R
    phi, r = np.arctan2(df, dl), np.hypot(df, dl)
    F, L = f.copy(), l.copy()
    arc = (df > 0) & (phi > 0) & (phi < HEAD_TURN)
    F[arc], L[arc] = f0 + BEND_R * phi[arc], r[arc] - BEND_R
    past = (df > 0) & ~arc
    c, s = math.cos(HEAD_TURN), math.sin(HEAD_TURN)
    F[past] = f0 + BEND_R * HEAD_TURN + (df * c - dl * s)[past]
    L[past] = (df * s + dl * c)[past] - BEND_R
    k = smooth(z, 0.37, 0.50)                       # the chest and forelegs under the neck stay
    F, L = f + (F - f) * k, l + (L - l) * k
    at, mid = [-0.47], [np.median(L[F < -0.42])]
    for c in np.arange(-0.40, 0.26, 0.05):
        m = (abs(F - c) < 0.02) & (z > 0.5)
        at.append(c)
        mid.append((L[m].min() + L[m].max()) / 2)
    ear = np.flatnonzero((z > 0.76) & (F > 0.25))     # the skull's middle: half way between the ear tips
    parts = L[ear] > np.median(L[ear])
    tips = [ear[s][z[ear[s]].argmax()] for s in (parts, ~parts)]
    at.append(F[tips[0]])
    mid.append((L[tips[0]] + L[tips[1]]) / 2)
    tip = F > F.max() - 0.008
    at.append(F.max())
    mid.append(L[tip].mean())
    up = np.where(F < -0.42, 1, np.clip((z - 0.28) / 0.2, 0, 1))
    legs = np.interp(F, [-0.3, 0.3], [mid[3], mid[-3]])
    return np.stack([L - np.interp(F, at, mid) * up - legs * (1 - up), -F, z], 1)


def mesh(name, P, T, UV=None):
    m = bpy.data.meshes.new(name)
    m.vertices.add(len(P))
    m.vertices.foreach_set("co", P.astype(np.float32).ravel())
    m.loops.add(len(T) * 3)
    m.loops.foreach_set("vertex_index", T.astype(np.int32).ravel())
    m.polygons.add(len(T))
    m.polygons.foreach_set("loop_start", np.arange(0, len(T) * 3, 3, dtype=np.int32))
    if UV is not None:
        m.uv_layers.new(name="UVMap").data.foreach_set("uv", UV.astype(np.float32).ravel())
    m.update(calc_edges=True)
    m.validate()                                    # welding leaves doubled faces, which crash the decimater
    m.polygons.foreach_set("use_smooth", np.ones(len(T), bool))
    o = bpy.data.objects.new(name, m)
    bpy.context.scene.collection.objects.link(o)
    return o


def pick(active, *others):
    bpy.ops.object.select_all(action="DESELECT")
    for o in (active, *others):
        o.select_set(True)
    bpy.context.view_layer.objects.active = active


def decimate(o, n):
    pick(o)
    m = o.modifiers.new("d", "DECIMATE")
    m.ratio = min(1.0, n / len(o.data.polygons))
    bpy.ops.object.modifier_apply(modifier="d")


def one_piece(o, cut):
    """Only what hangs together with the body (no loose whiskers or flakes); `cut` trims it to x >= 0."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    if cut:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(1, 0, 0), clear_inner=True, dist=1e-5)
    seen, parts = set(), []
    for v in bm.verts:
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
        parts.append(part)
    parts.sort(key=len, reverse=True)
    print("pieces", [len(p) for p in parts[:5]], len(parts), flush=True)
    bmesh.ops.delete(bm, geom=[v for p in parts[1:] for v in p], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()


def image_node(mat, img):
    n = mat.node_tree.nodes.new("ShaderNodeTexImage")
    n.image = img
    mat.node_tree.nodes.active = n
    return n


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    P, UV, T = read_glb(SRC)
    key = np.round(P * 2e5).astype(np.int64) + 200000
    _, first, weld = np.unique(key[:, 0] * 10**12 + key[:, 1] * 10**6 + key[:, 2], return_index=True, return_inverse=True)
    Q = straighten(P[first])
    W = weld[T]
    ok = (Q[W, 0].max(1) > -0.012) & (W[:, 0] != W[:, 1]) & (W[:, 1] != W[:, 2]) & (W[:, 0] != W[:, 2])
    W, uv = W[ok], UV[T[ok]].copy()
    uv[..., 1] = 1 - uv[..., 1]
    used, W = np.unique(W, return_inverse=True)
    W = W.reshape(-1, 3)
    print("full half", len(W), flush=True)
    hi = mesh("Full", Q[used], W, uv.reshape(-1, 2))
    lo = mesh("Wolf", Q[used], W)
    decimate(lo, 60000)
    print("decimated", len(lo.data.polygons), flush=True)
    one_piece(lo, True)
    decimate(lo, HALF_TRIS)
    for v in lo.data.vertices:
        if v.co.x < 0.0012:
            v.co.x = 0
    print("half", len(lo.data.polygons), flush=True)
    pick(lo)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    mh = bpy.data.materials.new("Full")
    mh.use_nodes = True
    t = image_node(mh, bpy.data.images.load(OUT + ".coat.jpg"))
    mh.node_tree.links.new(t.outputs["Color"], mh.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    hi.data.materials.append(mh)
    ml = bpy.data.materials.new("WolfCoat")
    ml.use_nodes = True
    lo.data.materials.append(ml)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 4
    b = sc.render.bake
    b.use_selected_to_active, b.cage_extrusion, b.max_ray_distance, b.margin = True, 0.014, 0.035, 12
    b.use_pass_direct = b.use_pass_indirect = False
    pick(lo, hi)
    out = {}
    for name, kind in (("shadow_coat", "DIFFUSE"), ("shadow_coat_normal", "NORMAL")):
        im = bpy.data.images.new(name, TEX, TEX)
        if kind == "NORMAL":
            im.colorspace_settings.name = "Non-Color"
        out[kind] = image_node(ml, im)
        bpy.ops.object.bake(type=kind)
        im.filepath_raw, im.file_format = f"{OUT}.{name}.png", "PNG"
        im.save()
        print("baked", name, flush=True)
    n = ml.node_tree
    bsdf = n.nodes["Principled BSDF"]
    n.links.new(out["DIFFUSE"].outputs["Color"], bsdf.inputs["Base Color"])
    nm = n.nodes.new("ShaderNodeNormalMap")
    n.links.new(out["NORMAL"].outputs["Color"], nm.inputs["Color"])
    n.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bpy.data.objects.remove(hi)
    pick(lo)
    m = lo.modifiers.new("m", "MIRROR")
    m.use_clip, m.merge_threshold = True, 0.0006
    bpy.ops.object.modifier_apply(modifier="m")
    bm = bmesh.new()
    bm.from_mesh(lo.data)
    print("whole", len(bm.faces), "open edges", sum(e.is_boundary for e in bm.edges), flush=True)
    bm.free()
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True)


main()
