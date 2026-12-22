"""Rebuild Utah's game mesh from the founder's full-detail model, with a dense face and a face texture of its own.

The founder's `new Utah.glb` (4.9M triangles, 4096 px maps) is welded, then reduced in two passes so the head keeps HEAD_TRIS
and the whole body TOTAL_TRIS. The face (below the hat, round the head's axis) gets its own UV layout and maps baked from the
full-detail model. Skin weights are copied from the current game mesh, whose skeleton and clips stay as they are.
Output: a GLB holding the armature and the new skinned mesh, no clips; `tools/ep2_forge/utah_face_splice.py` puts it into the game GLB.

    python tools/ep2_blender/rebuild_utah_face.py -- "new Utah.glb" src/episode2/extras/folk/utah_armory2.glb /tmp/utah_new_mesh.glb

Runs in Blender or the `bpy` module (4.x).
"""
import math
import os
import sys

import bpy  # noqa: I001 - bpy must load before bmesh
import bmesh
import numpy as np

SCALE = 1.9151055          # founder model -> game size (the game mesh is the founder mesh at this scale)
HEAD_TRIS = 7000
TOTAL_TRIS = 23600
HEAD_Z0, HEAD_Z1 = 1.50, 1.56   # weld band: below HEAD_Z0 is body, above HEAD_Z1 is head (Blender z is up)
FACE_Z = (1.50, 1.785)          # the baked face: below the hat crown, above the collar
FACE_R = 0.17                   # and within this radius of the head's axis (nose and beard in, hat brim out)
BAKE_PX = 1024
OUT_DIR = "."


def import_glb(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def tri_centres(me):
    me.calc_loop_triangles()
    tv = np.empty(len(me.loop_triangles) * 3, dtype=np.int64)
    me.loop_triangles.foreach_get("vertices", tv)
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    return co, tv.reshape(-1, 3)


def reduce(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bm.to_mesh(obj.data)
    bm.free()
    co, tv = tri_centres(obj.data)
    w = np.clip((co[:, 2] - HEAD_Z0) / (HEAD_Z1 - HEAD_Z0), 0.0, 1.0)
    g = obj.vertex_groups.new(name="head")
    g.add(np.flatnonzero(w >= 0.999).tolist(), 1.0, "REPLACE")
    for i in np.flatnonzero((w > 0) & (w < 0.999)):
        g.add([int(i)], float(w[i]), "REPLACE")
    nt = len(tv)
    nh = int((w[tv].min(1) > 0.999).sum())
    head = obj.modifiers.new("head", "DECIMATE")
    head.ratio = (nt - nh + HEAD_TRIS) / nt
    head.vertex_group = "head"
    body = obj.modifiers.new("body", "DECIMATE")
    body.ratio = TOTAL_TRIS / (nt - nh + HEAD_TRIS)
    body.vertex_group = "head"
    body.invert_vertex_group = True
    bpy.context.view_layer.objects.active = obj
    for m in ("head", "body"):
        bpy.ops.object.modifier_apply(modifier=m)
    obj.vertex_groups.remove(obj.vertex_groups["head"])


def face_axis(obj):
    co, tv = tri_centres(obj.data)
    c = co[tv].mean(1)
    band = c[(c[:, 2] > 1.60) & (c[:, 2] < 1.70)]
    return float(np.median(band[:, 0])), float(np.median(band[:, 1]))


def face_mask(obj, axis):
    co, tv = tri_centres(obj.data)
    c = co[tv].mean(1)
    dx, dy = c[:, 0] - axis[0], c[:, 1] - axis[1]
    r = np.hypot(dx, dy)
    v = co[tv]
    n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])
    outward = (n[:, 0] * dx + n[:, 1] * dy) / (np.linalg.norm(n[:, :2], axis=1) * np.maximum(r, 1e-6) + 1e-12)
    # skin, nose, beard and glasses face outward; the inside of the hat and the collar face the axis
    in_band = (c[:, 2] > FACE_Z[0]) & (c[:, 2] < FACE_Z[1]) & (r < FACE_R)
    front = (dy < -0.04) & (c[:, 2] > 1.53) & (c[:, 2] < 1.75)   # the face itself: nose, moustache, mouth, beard
    tri_in = in_band & (front | (outward > -0.2))
    poly = np.empty(len(obj.data.loop_triangles), dtype=np.int64)
    obj.data.loop_triangles.foreach_get("polygon_index", poly)
    out = np.zeros(len(obj.data.polygons), dtype=bool)
    out[poly[tri_in]] = True
    band = np.zeros(len(obj.data.polygons), dtype=bool)
    band[poly[in_band]] = True
    # close stray gaps: a band polygon with two or more face neighbours joins the face
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    for _ in range(3):
        grow = [f.index for f in bm.faces if band[f.index] and not out[f.index]
                and sum(out[g.index] for e in f.edges for g in e.link_faces if g is not f) >= 2]
        if not grow:
            break
        out[grow] = True
    bm.free()
    return out


def bake_face(high, low, faces):
    """Give the face polygons their own UVs (uv0) and bake colour and normal onto them from the full-detail model."""
    me = low.data
    face_uv = me.uv_layers.new(name="face")
    me.uv_layers.active = face_uv
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    me.polygons.foreach_set("select", faces)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0.004, area_weight=1.0)
    bpy.ops.object.mode_set(mode="OBJECT")

    mat = bpy.data.materials.new("utah_face")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.62
    images = {}
    for kind, colorspace in (("albedo", "sRGB"), ("normal", "Non-Color")):
        img = bpy.data.images.new(f"utah_face_{kind}", BAKE_PX, BAKE_PX)
        img.colorspace_settings.name = colorspace
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = img
        images[kind] = (img, node)
    nt.links.new(images["albedo"][1].outputs["Color"], bsdf.inputs["Base Color"])
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(images["normal"][1].outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    body = low.data.materials[0].copy()
    low.data.materials[0] = body
    sink = body.node_tree.nodes.new("ShaderNodeTexImage")
    sink.image = bpy.data.images.new("bake_sink", 8, 8)
    body.node_tree.nodes.active = sink
    low.data.materials.append(mat)
    slot = len(low.data.materials) - 1
    mi = np.zeros(len(me.polygons), dtype=np.int32)
    me.polygons.foreach_get("material_index", mi)
    mi[faces] = slot
    me.polygons.foreach_set("material_index", mi)

    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 1
    sc.render.bake.use_selected_to_active = True
    sc.render.bake.cage_extrusion = 0.012
    sc.render.bake.max_ray_distance = 0.03
    sc.render.bake.margin = 8
    bpy.ops.object.select_all(action="DESELECT")
    high.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    for kind, bake_type in (("albedo", "DIFFUSE"), ("normal", "NORMAL")):
        nt.nodes.active = images[kind][1]
        if bake_type == "DIFFUSE":
            sc.render.bake.use_pass_direct = False
            sc.render.bake.use_pass_indirect = False
            sc.render.bake.use_pass_color = True
        bpy.ops.object.bake(type=bake_type)
        img = images[kind][0]
        img.filepath_raw = f"{OUT_DIR}/utah_face_{kind}.png"
        img.file_format = "PNG"
        img.save()
        print(f"[utah] baked {kind}", flush=True)
    print("[utah] swapping face uv", flush=True)

    # the face's own layout becomes uv0 on the face polygons; the body keeps the founder layout
    me = low.data
    base_name = [l.name for l in me.uv_layers if l.name != "face"][0]
    uv0 = me.uv_layers[base_name]
    face_uv = me.uv_layers["face"]
    li = np.empty(len(me.loops), dtype=bool)
    loop_poly = np.empty(len(me.loops), dtype=np.int64)
    for p in me.polygons:
        loop_poly[p.loop_start:p.loop_start + p.loop_total] = p.index
    li[:] = faces[loop_poly]
    a = np.empty(len(me.loops) * 2)
    b = np.empty(len(me.loops) * 2)
    uv0.data.foreach_get("uv", a)
    face_uv.data.foreach_get("uv", b)
    a = a.reshape(-1, 2)
    a[li] = b.reshape(-1, 2)[li]
    uv0.data.foreach_set("uv", a.ravel())
    me.uv_layers.active = me.uv_layers[base_name]
    me.uv_layers.remove(me.uv_layers["face"])
    print("[utah] face uv in place", flush=True)
    return mat


def main():
    global OUT_DIR
    src, game, out = sys.argv[-3:]
    OUT_DIR = os.path.dirname(os.path.abspath(out))
    bpy.ops.wm.read_factory_settings(use_empty=True)

    founder = [o for o in import_glb(src) if o.type == "MESH"][0]
    founder.name = "founder_full"
    founder.scale = (SCALE,) * 3
    bpy.context.view_layer.objects.active = founder
    founder.select_set(True)
    bpy.ops.object.transform_apply(scale=True)

    low = founder.copy()
    low.data = founder.data.copy()
    low.name = "Utah"
    bpy.context.scene.collection.objects.link(low)
    reduce(low)
    print("[utah] step reduced", flush=True)
    axis = face_axis(founder)
    faces = face_mask(low, axis)
    print(f"[utah] {len(low.data.polygons)} polygons, face {int(faces.sum())}, head axis {axis}")
    bake_face(founder, low, faces)
    bpy.context.scene.collection.objects.unlink(founder)

    print("[utah] step weights", flush=True)
    gobjs = import_glb(game)
    arm = [o for o in gobjs if o.type == "ARMATURE"][0]
    gmesh = [o for o in gobjs if o.type == "MESH" and o.parent == arm][0]
    arm.data.pose_position = "REST"
    for name in [g.name for g in gmesh.vertex_groups]:
        low.vertex_groups.new(name=name)
    dt = low.modifiers.new("weights", "DATA_TRANSFER")
    dt.object = gmesh
    dt.use_vert_data = True
    dt.data_types_verts = {"VGROUP_WEIGHTS"}
    dt.vert_mapping = "POLYINTERP_NEAREST"
    dt.layers_vgroup_select_src = "ALL"
    dt.layers_vgroup_select_dst = "NAME"
    bpy.context.view_layer.objects.active = low
    with bpy.context.temp_override(object=low, active_object=low, selected_objects=[low], selected_editable_objects=[low]):
        bpy.ops.object.modifier_apply(modifier="weights")
        print(f"[utah] {len(low.vertex_groups)} vertex groups after transfer", flush=True)
        bpy.ops.object.vertex_group_limit_total(limit=4)
        bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    low.parent = arm
    am = low.modifiers.new("Armature", "ARMATURE")
    am.object = arm
    for o in list(bpy.context.scene.objects):
        if o not in (arm, low):
            for c in list(o.users_collection):
                c.objects.unlink(o)

    print("[utah] step export", flush=True)
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    low.select_set(True)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_animations=False,
                              export_skins=True, export_yup=True, export_image_format="JPEG", export_jpeg_quality=90)
    print(f"[utah] wrote {out}")


main()
