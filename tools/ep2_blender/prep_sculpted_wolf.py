"""A sculpted wolf of millions of triangles -> a clean game mesh, square on and looking straight ahead, for rig_timber_wolf.py.

    blender -b --python tools/ep2_blender/prep_sculpted_wolf.py -- <sculpt.glb> <out.glb> --yaw <deg> [--head <deg>] [--tris 22000]
        [--low <reduced.glb>] [--px 2048] [--view <png prefix>]

1. Reduce (or start from --low, the same sculpt already reduced), unwrap afresh with the head at a larger texture scale, and bake the
   sculpt's colour and fur normals on to it: reducing alone tears the eyes and the nose along the sculpt's own texture seams.
2. Turn the trunk by --yaw to face Blender -Y.
3. Unroll the neck: --head is how far the head is turned to the wolf's right (default: read off the ear tips). The trunk stays, the head
   goes round as one piece, the neck shares the turn. Metres, `f` forward, the wolf 1.17 m to the ear tips.
"""
import math
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]
TALL = 1.17


def opt(name, default):
    return type(default)(argv[argv.index(name) + 1]) if name in argv else default


def seg_dist(P, a, b):
    a, b = np.array(a, float), np.array(b, float)
    ab = b - a
    t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(P - (a + t[:, None] * ab), axis=1)


def rot(P, a):
    c, s = math.cos(a), math.sin(a)
    return np.stack([P[:, 0] * c - P[:, 1] * s, P[:, 0] * s + P[:, 1] * c, P[:, 2]], 1)


def smooth(w, edges, rounds):
    n = np.bincount(edges.ravel(), minlength=len(w))
    for _ in range(rounds):
        s = np.bincount(edges[:, 0], w[edges[:, 1]], len(w)) + np.bincount(edges[:, 1], w[edges[:, 0]], len(w))
        w = 0.5 * w + 0.5 * s / np.maximum(n, 1)
    return w


def unroll(ob, turn, skull):
    """P in (x, forward, up). The arc starts straight ahead at (0, fb) and bends to -x with radius R; it ends 5 cm short of the skull."""
    P = np.array([v.co for v in ob.data.vertices]) * [1, -1, 1]
    d = 0.05
    R = (-skull[0] - d * math.sin(turn)) / (1 - math.cos(turn))
    fb = skull[1] - R * math.sin(turn) - d * math.cos(turn)
    fwd = np.array([-math.sin(turn), math.cos(turn), 0])
    s = np.array(skull)
    dh = np.maximum(seg_dist(P, s + [0, 0, -0.08], s + fwd * 0.24 + [0, 0, -0.24]) - 0.11, 0)
    db = np.minimum(seg_dist(P, (0, -0.35, 0.76), (0, 0.14, 0.72)) - 0.17, seg_dist(P, (0, 0.20, 0.62), (0, 0.30, 0.0)) - 0.15)
    db = np.maximum(db, 0)
    w = db / np.maximum(db + dh, 1e-6)
    w = w * w * (3 - 2 * w)
    w = np.where(P[:, 1] < fb - 0.12, 0, w)
    e = np.array([ed.vertices[:] for ed in ob.data.edges])
    w = np.clip(smooth(w, e, max(6, len(w) // 1900)), 0, 1)
    print("NECK radius %.3f from %.3f, length %.3f" % (R, fb, R * turn))
    a = -w * turn
    q = P - [-R, fb, 0]
    x = q[:, 0] * np.cos(a) - q[:, 1] * np.sin(a) - R
    f = q[:, 0] * np.sin(a) + q[:, 1] * np.cos(a) + fb + R * turn * w
    ob.data.vertices.foreach_set("co", (np.stack([x, -f, P[:, 2]], 1)).astype(np.float32).ravel())
    ob.data.update()


def look(prefix):
    """Side, top and front pictures: 1 px = 2 mm, the origin's ground point at (600, 740) on the side view."""
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 1100, 700
    c = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(c)
    sc.camera = c
    c.data.type, c.data.ortho_scale = "ORTHO", 2.2
    for n, loc, r in (("left", (5, 0, 0.6), (90, 0, 90)), ("right", (-5, 0, 0.6), (90, 0, -90)), ("top", (0, 0, 5), (0, 0, 90)), ("front", (0, -5, 0.6), (90, 0, 0))):
        c.location, c.rotation_euler = loc, [math.radians(v) for v in r]
        sc.render.filepath = f"{prefix}_{n}.png"
        bpy.ops.render.render(write_still=True)


def head_faces(ob, yaw):
    """Faces of the skull, found in front of the ears' line on the sculpt as it stands."""
    P = np.array([v.co for v in ob.data.vertices])
    P *= TALL / P[:, 2].max()
    top = P[P[:, 2] > TALL - 0.06]
    a = top[np.argmax(top[:, 2])]
    b = top[np.linalg.norm(top - a, axis=1) > 0.1]
    b = b[np.argmax(b[:, 2])]
    mid, side = (a + b) / 2, (a - b) / np.linalg.norm((a - b)[:2])
    fwd = np.array([side[1], -side[0], 0])
    if fwd @ (rot(np.array([[0.0, -1, 0]]), -yaw)[0]) < 0:
        fwd = -fwd
    q = P - mid
    ok = (q @ fwd > -0.03) & (np.abs(q @ [side[0], side[1], 0]) < 0.16) & (P[:, 2] > 0.74)
    return [bool(ok[list(p.vertices)].all()) for p in ob.data.polygons]


def unwrap(ob, yaw):
    """UVs laid out on a smoothed copy of the shape, so that tufts of fur do not each become an island."""
    me = ob.data
    keep = np.array([v.co for v in me.vertices], np.float32)
    e = np.array([ed.vertices[:] for ed in me.edges])
    soft = np.stack([smooth(keep[:, i].astype(float), e, 25) for i in range(3)], 1)
    head = head_faces(ob, yaw)
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name="UVMap")
    me.vertices.foreach_set("co", soft.astype(np.float32).ravel())
    bpy.context.view_layer.objects.active = ob
    for part in (True, False):
        for p, h in zip(me.polygons, head):
            p.select = h == part
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0.0, scale_to_bounds=False, correct_aspect=False)
        bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.zeros(len(me.loops) * 2, np.float32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    co = soft[np.array([l.vertex_index for l in me.loops])]
    for part, k in ((True, 1.9), (False, 1.0)):                # the same texels per metre, then the head gets more
        idx = [i for p, h in zip(me.polygons, head) if h == part for i in p.loop_indices]
        t = np.array(idx).reshape(-1, 3)
        u, c = uv[t], co[t]
        au = np.abs(np.cross(u[:, 1] - u[:, 0], u[:, 2] - u[:, 0])).sum()
        ac = np.linalg.norm(np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]), axis=1).sum()
        uv[idx] *= k * math.sqrt(ac / au)
    me.uv_layers[0].data.foreach_set("uv", uv.ravel())
    for p in me.polygons:
        p.select = True
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=0.002)
    bpy.ops.object.mode_set(mode="OBJECT")
    me.vertices.foreach_set("co", keep.ravel())
    me.update()
    print("HEAD faces", sum(head), "of", len(head))


def bake(ob, high, px):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device, sc.cycles.samples = "CPU", 4
    b = sc.render.bake
    b.use_selected_to_active, b.cage_extrusion, b.max_ray_distance, b.margin = True, 0.012, 0.08, 12
    hm = high.data.materials[0]
    nt = hm.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    m = bpy.data.materials.new("coat")
    m.use_nodes = True
    ob.data.materials.clear()
    ob.data.materials.append(m)
    n, lk = m.node_tree.nodes, m.node_tree.links
    out = n["Principled BSDF"]
    tex = {}
    for k in ("color", "normal"):
        t = n.new("ShaderNodeTexImage")
        t.image = bpy.data.images.new("coat_" + k, px, px)
        if k == "normal":
            t.image.colorspace_settings.name = "Non-Color"
        tex[k] = t
    bpy.ops.object.select_all(action="DESELECT")
    high.select_set(True)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    n.active = tex["normal"]
    bpy.ops.object.bake(type="NORMAL")
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(bsdf.inputs["Base Color"].links[0].from_socket, em.inputs["Color"])
    nt.links.new(em.outputs[0], next(q for q in nt.nodes if q.type == "OUTPUT_MATERIAL").inputs["Surface"])
    n.active = tex["color"]
    bpy.ops.object.bake(type="EMIT")
    lk.new(tex["color"].outputs["Color"], out.inputs["Base Color"])
    nm = n.new("ShaderNodeNormalMap")
    lk.new(tex["normal"].outputs["Color"], nm.inputs["Color"])
    lk.new(nm.outputs["Normal"], out.inputs["Normal"])
    for t in tex.values():
        t.image.pack()
    bpy.data.objects.remove(high)


def fetch(path):
    old = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    ob = next(o for o in bpy.data.objects if o.type == "MESH" and o not in old)
    ob.data.transform(ob.matrix_world)
    ob.parent, ob.matrix_world = None, Matrix.Identity(4)
    return ob


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    yaw = math.radians(opt("--yaw", 0.0))
    high = fetch(SRC)
    ob = fetch(opt("--low", "") or SRC)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bm.to_mesh(ob.data)
    bm.free()
    if ob.data.has_custom_normals:
        bpy.context.view_layer.objects.active = ob
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = min(1.0, opt("--tris", 22000) / len(ob.data.polygons))
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier="d")
    for p in ob.data.polygons:
        p.use_smooth = True
    unwrap(ob, yaw)
    bake(ob, high, opt("--px", 2048))
    P = np.array([v.co for v in ob.data.vertices])
    P = rot(P, yaw) * (TALL / (P[:, 2].max() - P[:, 2].min()))
    P[:, 2] -= P[:, 2].min()
    trunk = P[(np.abs(P[:, 1]) < 0.15) & (P[:, 2] > 0.5)]
    P[:, 0] -= (trunk[:, 0].min() + trunk[:, 0].max()) / 2
    ob.data.vertices.foreach_set("co", P.astype(np.float32).ravel())
    ob.data.update()
    top = P[P[:, 2] > TALL - 0.06]
    a = top[np.argmax(top[:, 2])]
    b = top[np.linalg.norm(top - a, axis=1) > 0.1]
    b = b[np.argmax(b[:, 2])]
    l, r = (a, b) if a[0] > b[0] else (b, a)
    print("EARS mid x %.3f f %.3f, head turned %.1f deg to the right" % ((a[0] + b[0]) / 2, -(a[1] + b[1]) / 2, math.degrees(math.atan2(-(l[1] - r[1]), l[0] - r[0]))))
    turn = opt("--head", math.degrees(math.atan2(-(l[1] - r[1]), l[0] - r[0])))
    if abs(turn) > 3:
        unroll(ob, math.radians(turn), [(a[0] + b[0]) / 2, -(a[1] + b[1]) / 2, TALL - 0.10])
    if "--view" in argv:
        look(opt("--view", ""))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_image_format="AUTO")


main()
