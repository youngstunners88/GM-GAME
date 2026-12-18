"""L3 (FIX THE SHIT 6, founder 2026-12-17): "The cow is trash. It doesnt move properly and it doesnt even look like a cow."

Turns the Meshy Holstein (installed at src/episode2/extras/ufo/ranch_cow.glb, streamed pack) (text-to-3d refine task 01a28883..., preview 01a28881-e654-7766-b375-68a2b5ac1e48) into the game's
ranch_cow.glb: a single skinned mesh on a real quadruped skeleton, so the game bends her neck, ears, tail and legs (Ep2CowRig) instead of
swinging rigid boxes the way build_ufo_cow.py's cow did.

    blender -b --python tools/ep2_blender/rig_meshy_cow.py -- <meshy_refine.glb> <out.glb> [--pose graze|sky|struggle <out.png>]

Frame: she faces Blender +X (Godot +X) like the old cow, hooves on z = 0, hooves-to-horn-tips TALL m. Skeleton:
  Root > Hips > Spine > Neck > Head > Ear_L/Ear_R ; Hips > Tail1 > Tail2 > Tail3
  Spine > Leg_FL/FR_Upper > _Lower > _Hoof ; Hips > Leg_BL/BR_Upper > _Lower > _Hoof
Weights are computed here (inverse-distance to the bone segments, gated by region so a leg never pulls the udder, the tail never pulls
the rump, an ear never pulls the face), not heat weighting: Meshy shells are not manifold and heat fails silently on them.
"""
import bpy
import math
import sys
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SRC = argv[0]
OUT = argv[1]
POSE = argv[argv.index("--pose") + 1] if "--pose" in argv else ""
POSE_PNG = argv[argv.index("--pose") + 2] if "--pose" in argv else ""

TALL = 1.60          # hooves to horn tips (old cow 1.62; the gate wants 1.3-1.8)
K = TALL / 1.55      # the landmarks below were measured with the mesh normalised to 1.55 m


def P(x, y, z):
    return Vector((x * K, y * K, z * K))


# --- landmarks (measured: tools/ep2_blender/rig_meshy_cow.py history / slices of the mesh at 1.55 m) ---------------------------------
# legs: [name, foot x, foot y, top z, joint z, hoof z, hip/shoulder x offset]
LEGS = [
    ("FL", 0.171, 0.098, 0.92, 0.36, 0.10, 0.02),
    ("FR", 0.253, -0.100, 0.92, 0.36, 0.10, -0.02),
    ("BL", -0.785, 0.122, 1.02, 0.44, 0.10, 0.10),
    ("BR", -0.899, -0.118, 1.02, 0.44, 0.10, 0.12),
]
BONES = {}   # name -> (head, tail, parent)


def build_mesh():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SRC)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    ob = meshes[0]
    # Meshy faces -Y in Blender: turn her to +X, scale to TALL, centre her length on x = 0, hooves on z = 0
    M = Matrix.Rotation(math.pi / 2, 4, "Z") @ ob.matrix_world
    ob.parent = None
    ob.matrix_world = Matrix.Identity(4)
    ob.data.transform(M)
    vs = [v.co for v in ob.data.vertices]
    mn = Vector([min(v[i] for v in vs) for i in range(3)])
    mx = Vector([max(v[i] for v in vs) for i in range(3)])
    s = TALL / (mx.z - mn.z)
    ob.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation(Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z))))
    for o in list(bpy.data.objects):
        if o != ob:
            bpy.data.objects.remove(o, do_unlink=True)
    ob.name = "Body"            # the gate reads the hide texture from the mesh named Body*
    ob.data.name = "Body"
    return ob


def leg_column(ob, foot_x, foot_y):
    """Centre line of one leg below the belly, sampled from the mesh: {z: (x, y)}."""
    col = {}
    px, py = foot_x * K, foot_y * K
    for z in [0.05, 0.12, 0.2, 0.3, 0.4, 0.5]:
        zz = z * K
        pts = [v.co for v in ob.data.vertices if abs(v.co.z - zz) < 0.03 and (v.co.x - px) ** 2 + (v.co.y - py) ** 2 < 0.13 ** 2
               and (v.co.y > 0.02) == (foot_y > 0)]
        if len(pts) > 6:
            px = sum(p.x for p in pts) / len(pts)
            py = sum(p.y for p in pts) / len(pts)
        col[z] = (px, py)
    return col


def plan_bones(ob):
    BONES.clear()
    BONES["Root"] = (P(-0.35, 0, 0.0), P(-0.35, 0, 0.3), None)
    BONES["Hips"] = (P(-0.95, 0, 1.18), P(-0.2, 0, 1.22), "Root")
    BONES["Spine"] = (P(-0.2, 0, 1.22), P(0.42, 0, 1.20), "Hips")
    BONES["Neck"] = (P(0.42, 0, 1.16), P(0.76, 0, 1.36), "Spine")
    BONES["Head"] = (P(0.76, 0, 1.36), P(1.13, 0, 1.17), "Neck")
    for side, sy in (("L", 1), ("R", -1)):
        BONES["Ear_" + side] = (P(0.76, 0.10 * sy, 1.44), P(0.76, 0.26 * sy, 1.43), "Head")
    tl = [P(x, 0.0, z) for x, z in TAIL_LINE]
    BONES["Tail1"] = (tl[0], tl[1], "Hips")
    BONES["Tail2"] = (tl[1], tl[2], "Tail1")
    BONES["Tail3"] = (tl[2], tl[3], "Tail2")
    for name, fx, fy, top, joint, hoof, hx in LEGS:
        col = leg_column(ob, fx, fy)
        jx, jy = col[0.4] if name[0] == "B" else col[0.3]
        hfx, hfy = col[0.12]
        parent = "Spine" if name[0] == "F" else "Hips"
        top_v = Vector((jx + hx * K, jy, top * K))
        joint_v = Vector((jx, jy, joint * K))
        hoof_v = Vector((hfx, hfy, hoof * K))
        BONES["Leg_%s_Upper" % name] = (top_v, joint_v, parent)
        BONES["Leg_%s_Lower" % name] = (joint_v, hoof_v, "Leg_%s_Upper" % name)
        BONES["Leg_%s_Hoof" % name] = (hoof_v, Vector((hfx + 0.06 * K, hfy, 0.0)), "Leg_%s_Lower" % name)


def build_armature():
    arm = bpy.data.armatures.new("CowRig")
    rig = bpy.data.objects.new("CowRig", arm)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (h, t, parent) in BONES.items():
        b = arm.edit_bones.new(name)
        b.head = h
        b.tail = t
        b.roll = 0.0
    for name, (h, t, parent) in BONES.items():
        if parent:
            b = arm.edit_bones[name]
            b.parent = arm.edit_bones[parent]
            b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


# The tail's centre line, measured (x at z, at 1.55 m): it hangs a few cm behind the rump from the tailhead to the tuft at ~0.28 m.
TAIL_LINE = [(-0.99, 1.30), (-1.02, 1.00), (-1.04, 0.62), (-1.06, 0.30)]


def classify(v):
    """Which bones may move this vertex: an exclusive region (tail / one leg / body+neck+head). Measured frame (1.55 m)."""
    x, y, z = v.x / K, v.y / K, v.z / K
    # 1. the tail (and its tuft): behind the rump, near the middle
    if z < 1.22 and z > 0.14:
        if z >= 0.6 and x < -0.975 and abs(y) < 0.06:
            return ["Tail1", "Tail2", "Tail3"]
        if z < 0.6 and x < -0.88 and abs(y) < 0.12:
            # the tuft hangs between the hind legs: it is tail when it is nearer the tail's line than either hind leg's bones
            dt = min(seg_dist(v, *BONES[n][:2]) for n in ("Tail2", "Tail3"))
            dl = min(seg_dist(v, *BONES["Leg_%s_%s" % (L, part)][:2]) for L in ("BL", "BR") for part in ("Upper", "Lower"))
            if dt < dl and dt < 0.13 * K:
                return ["Tail2", "Tail3"]
    # 2. below the belly: the nearest leg owns it outright, unless it is the udder (far from every leg)
    if z < 0.58:
        best, bd = None, 9.0
        for name, fx, fy, top, joint, hoof, hx in LEGS:
            lo = BONES["Leg_%s_Lower" % name][0]
            d = math.hypot(x - lo.x / K, y - lo.y / K)
            if (y > 0) == (fy > 0) and d < bd:
                best, bd = name, d
        near = best is not None and (bd < 0.15 or z < 0.35)   # nothing that low is udder: the nearest leg owns it
        if near and z >= 0.35:                                         # and really on that leg in 3D (a teat or a tuft hair is not)
            u0, u1, _ = BONES["Leg_%s_Upper" % best]
            l0, l1, _ = BONES["Leg_%s_Lower" % best]
            near = min(seg_dist(v, u0, u1), seg_dist(v, l0, l1)) < 0.16 * K
        if near:
            info = [L for L in LEGS if L[0] == best][0]
            out = ["Leg_%s_Upper" % best]
            if z < info[4] + 0.10:
                out.append("Leg_%s_Lower" % best)
            if z < 0.16:
                out.append("Leg_%s_Hoof" % best)
            return out
        return ["Hips", "Spine"]                         # the udder and the belly line ride the body
    # 3. the body, the top of the legs where they meet it, the neck and head
    out = ["Hips", "Spine"]
    for name, fx, fy, top, joint, hoof, hx in LEGS:
        if (y > 0) != (fy > 0) or z > top - 0.08:
            continue
        lo = BONES["Leg_%s_Lower" % name][0]
        reach = 0.13 + (z - 0.58) * 0.2
        if math.hypot(x - lo.x / K, y - lo.y / K) < reach:
            out.append("Leg_%s_Upper" % name)
    if x > 0.55 or (x > 0.3 and z > 0.98 - (x - 0.3) * 0.9):
        out.append("Neck")                                # the neck, not the brisket between the front legs
    if x > 0.58:
        out.append("Head")
    for side, sgn in (("L", 1), ("R", -1)):
        if 0.62 < x < 0.92 and y * sgn > 0.085 and z > 1.30:
            out.append("Ear_" + side)
    if z > 1.12 and x < -0.9 and abs(y) < 0.08:
        out.append("Tail1")                               # the tailhead blends into the rump
    return out


def skin(ob, rig):
    for name in BONES:
        ob.vertex_groups.new(name=name)
    groups = {g.name: g for g in ob.vertex_groups}
    for v in ob.data.vertices:
        p = v.co
        ws = []
        for n in classify(p):
            h, t, _ = BONES[n]
            d = max(seg_dist(p, h, t), 0.012)
            ws.append((1.0 / d ** 4, n))
        ws.sort(reverse=True)
        ws = ws[:4]
        tot = sum(w for w, _ in ws) or 1.0
        for w, n in ws:
            groups[n].add([v.index], w / tot, "REPLACE")
    ob.parent = rig
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = rig


def pose(rig, kind):
    """A stress pose for the review sheet (the game drives the same bones; see Ep2CowRig)."""
    pb = rig.pose.bones
    for b in pb:
        b.rotation_mode = "XYZ"

    def bend(name, ang):          # pitch about the cow's side axis (world Y), whatever the bone's own axes are
        b = pb[name]
        m = b.bone.matrix_local.to_3x3()
        axis = m.inverted() @ Vector((0, 1, 0))
        b.rotation_mode = "AXIS_ANGLE"
        b.rotation_axis_angle = (ang, axis.x, axis.y, axis.z)
    if kind == "graze":
        bend("Neck", 0.95)
        bend("Head", 0.55)
        bend("Leg_FL_Upper", -0.12)
        bend("Leg_FL_Lower", 0.3)
        bend("Tail2", -0.3)
    elif kind == "sky":
        bend("Neck", -0.45)
        bend("Head", -0.55)
    elif kind == "struggle":
        for i, n in enumerate(["FL", "FR", "BL", "BR"]):
            bend("Leg_%s_Upper" % n, 0.3 * (1 if i % 2 else -1))
            bend("Leg_%s_Lower" % n, 0.7 if n[0] == "F" else -0.7)
        bend("Neck", -0.4)
        bend("Head", -0.3)
        bend("Tail1", -0.5)
    bpy.context.view_layer.update()


def render(path):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = 700
    sc.render.resolution_y = 480
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.7
    cam.location = (0.0, -5.0, 0.8)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    sc.render.filepath = path.replace(".png", "_side.png")
    bpy.ops.render.render(write_still=True)
    cam.location = (3.2, -3.2, 1.6)
    cam.rotation_euler = (math.radians(72), 0, math.radians(45))
    sc.render.filepath = path.replace(".png", "_34.png")
    bpy.ops.render.render(write_still=True)


def main():
    ob = build_mesh()
    plan_bones(ob)
    rig = build_armature()
    skin(ob, rig)
    if POSE:
        pose(rig, POSE)
        render(POSE_PNG)
        return
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    rig.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_skins=True, export_animations=False,
                              export_yup=True, export_apply=False)
    print("RIG_OK bones=%d verts=%d" % (len(BONES), len(ob.data.vertices)))


main()
