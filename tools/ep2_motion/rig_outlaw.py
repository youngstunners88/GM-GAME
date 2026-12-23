"""Rig the founder's pistol outlaw (unrigged Tripo T-pose, already decimated) on townsman_youth's skeleton for Hammer's pistol men.
The mesh is carried into the donor's own rest pose, so the donor's clips and the solved gunman clips play without an arm offset.
  blender -b --factory-startup -P tools/ep2_motion/rig_outlaw.py -- <donor.glb> <outlaw_mesh.glb> <height_m> <out.glb> <debug_dir> [clips]"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

DONOR, SRC, H, OUT, DBG = sys.argv[sys.argv.index("--") + 1:][:5]
KEEP = (sys.argv[sys.argv.index("--") + 6].split(",") if len(sys.argv) > sys.argv.index("--") + 6 else ["Idle", "Walk", "Alert"])
H = float(H)
os.makedirs(DBG, exist_ok=True)
SMOOTH = 10                      # neighbour-averaging passes over the bone weights
SHOULDER_X = 0.168               # the arm joint, metres from the middle (inside the waistcoat's armhole)
FINGER_CURL = {"Right": (70.0, 85.0), "Left": (18.0, 22.0)}      # degrees at the knuckles and at the middle joints
KNUCKLE, MIDDLE = 0.105, 0.055                                  # metres back from the fingertips

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=DONOR)
arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
    bpy.data.objects.remove(o)
before = set(bpy.context.scene.objects)
bpy.ops.import_scene.gltf(filepath=SRC)
body = next(o for o in bpy.context.scene.objects if o not in before and o.type == "MESH")


def activate(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


activate(body)
body.parent = None
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
P = np.array([v.co[:] for v in body.data.vertices])
s = H / (P[:, 2].max() - P[:, 2].min())
P = (P - [0.0, 0.0, P[:, 2].min()]) * s
P[:, 0] -= (P[:, 0].max() + P[:, 0].min()) / 2
P[:, 1] -= np.median(P[(P[:, 2] > 0.55 * H) & (P[:, 2] < 0.7 * H) & (abs(P[:, 0]) < 0.2)][:, 1])
half = abs(P[:, 0]).max()


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- curl the fingers toward the palm (down, in the T-pose); the thumb is the part lying forward of the fingers
def arm_mid(x, w=0.02):
    m = (abs(P[:, 0] - x) < w) & (P[:, 2] > 0.6 * H)
    q = P[m]
    q = q[q[:, 2] > q[:, 2].max() - 0.16]
    return Vector((x, (q[:, 1].min() + q[:, 1].max()) / 2, (q[:, 2].min() + q[:, 2].max()) / 2))


for side, sg in (("Right", -1), ("Left", 1)):
    tip = half
    for back, deg in ((MIDDLE, FINGER_CURL[side][1]), (KNUCKLE, FINGER_CURL[side][0])):
        x0 = (tip - back)
        far = P[:, 0] * sg > x0 - 0.02
        near = (abs(P[:, 0] * sg - x0) < 0.012) & (P[:, 2] > 0.6 * H)
        zc = P[near][:, 2].min() + 0.35 * (P[near][:, 2].max() - P[near][:, 2].min())
        ang = math.radians(deg) * smoothstep(x0 - 0.014, x0 + 0.014, P[:, 0] * sg) * far
        ang = np.where(P[:, 2] > 0.6 * H, ang, 0.0)
        dx, dz = P[:, 0] * sg - x0, P[:, 2] - zc
        nx, nz = dx * np.cos(ang) + dz * np.sin(ang), -dx * np.sin(ang) + dz * np.cos(ang)
        P[:, 0] = np.where(ang > 0, (nx + x0) * sg, P[:, 0])
        P[:, 2] = np.where(ang > 0, nz + zc, P[:, 2])

# --- fit the skeleton to him
activate(arm)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
k = H / 1.67
bpy.ops.object.mode_set(mode="EDIT")
eb = arm.data.edit_bones
for b in eb:
    b.use_connect = False
for b in eb:
    b.head, b.tail = b.head * k, b.tail * k
donor_dir = {b.name: (b.tail - b.head).normalized() for b in eb}
neck_z = 0.835 * H
lift = neck_z - eb["neck"].head.z
top = {"Spine02": .15, "Spine01": .45, "Spine": .8, "neck": 1.0, "Head": 1.0, "head_end": 1.0, "headfront": 1.0}
for n, f in top.items():
    eb[n].head.z += lift * f
    eb[n].tail.z += lift * min(1.0, f + .3)
report = {}
for pre, sg in (("Left", 1), ("Right", -1)):
    at_shoulder = arm_mid(sg * 0.235)
    joint = Vector((sg * SHOULDER_X, at_shoulder.y + 0.005, at_shoulder.z + 0.005))
    elbow, wrist = arm_mid(sg * 0.445), arm_mid(sg * 0.70)
    elbow.y += 0.008
    eb[pre + "Shoulder"].head = Vector((sg * 0.035, joint.y, joint.z - 0.02))
    eb[pre + "Shoulder"].tail = joint
    eb[pre + "Arm"].head, eb[pre + "Arm"].tail = joint, elbow
    eb[pre + "ForeArm"].head, eb[pre + "ForeArm"].tail = elbow, wrist
    eb[pre + "Hand"].head, eb[pre + "Hand"].tail = wrist, wrist + (wrist - elbow).normalized() * 0.17

    def leg(z):
        m = (abs(P[:, 2] - z) < 0.02) & (P[:, 0] * sg > 0.015) & (P[:, 0] * sg < 0.215)
        q = P[m]
        return Vector(((q[:, 0].min() + q[:, 0].max()) / 2, (q[:, 1].min() + q[:, 1].max()) / 2, z))

    hip, knee, ankle = leg(0.44 * H), leg(0.285 * H), leg(0.085 * H)
    hip = Vector((sg * 0.095, hip.y, 0.50 * H))
    knee.y -= 0.012
    ankle.y += 0.0
    toe = Vector((ankle.x + sg * 0.012, ankle.y - 0.10, 0.03))
    for n, a, b in (("UpLeg", hip, knee), ("Leg", knee, ankle), ("Foot", ankle, toe), ("ToeBase", toe, toe + Vector((sg * .01, -.12, 0)))):
        eb[pre + n].head, eb[pre + n].tail = a, b
    report[pre] = [tuple(round(c, 3) for c in v) for v in (joint, elbow, wrist, hip, knee, ankle)]
bpy.ops.object.mode_set(mode="OBJECT")

# --- weights: nearest bone inside each region, then averaged over neighbours so no region ends in a step
names = [b.name for b in arm.data.bones if b.name not in ("head_end", "headfront")]
ix = {n: i for i, n in enumerate(names)}
seg = {b.name: (np.array(b.head_local), np.array(b.tail_local)) for b in arm.data.bones}


def dist(n):
    a, b = seg[n]
    d = b - a
    t = np.clip(((P - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(P - (a + t[:, None] * d), axis=1)


D = np.stack([dist(n) for n in names], 1)
ok = np.zeros(D.shape, bool)
x, z = P[:, 0], P[:, 2]
crotch = 0.475 * H
for pre, sg in (("Left", 1), ("Right", -1)):
    out = (x * sg > SHOULDER_X + 0.005) & (z > seg[pre + "Arm"][0][2] - 0.14)
    for n in ("Arm", "ForeArm", "Hand"):
        ok[out, ix[pre + n]] = True
    low = (z < crotch) & (x * sg >= 0)
    for n in ("UpLeg", "Leg", "Foot", "ToeBase"):
        ok[low, ix[pre + n]] = True
rest = ~ok.any(1)
for n in ("Hips", "Spine02", "Spine01", "Spine"):
    ok[rest & (z < neck_z + 0.01), ix[n]] = True
for pre, sg in (("Left", 1), ("Right", -1)):
    ok[rest & (z < neck_z + 0.01) & (x * sg > 0.06), ix[pre + "Shoulder"]] = True
ok[rest & (z > neck_z - 0.05), ix["neck"]] = True
chin = neck_z + 0.045
ok[rest & (z > chin)] = False
ok[rest & (z > chin), ix["Head"]] = True
W = np.where(ok, 1.0 / (D + 0.012) ** 4, 0.0)
W /= W.sum(1, keepdims=True)

_, weld = np.unique(np.round(P, 5), axis=0, return_inverse=True)
weld = weld.ravel()
n_w = weld.max() + 1
E = np.array([e.vertices[:] for e in body.data.edges])
E = np.unique(np.sort(weld[E], 1), axis=0)
E = E[E[:, 0] != E[:, 1]]
G = np.zeros((n_w, len(names)))
G[weld] = W
deg = np.bincount(E.ravel(), minlength=n_w)[:, None].clip(1)
# separate shells (hair cards, buckles) take the weights of the cloth they lie on: edges alone never reach them
for _ in range(SMOOTH):
    A = np.zeros_like(G)
    np.add.at(A, E[:, 0], G[E[:, 1]])
    np.add.at(A, E[:, 1], G[E[:, 0]])
    G = np.where(deg > 0, 0.5 * G + 0.5 * A / deg, G)
    G /= G.sum(1, keepdims=True)
W = G[weld]
head = z > chin + 0.02
W[head] = 0
W[head, ix["Head"]] = 1
holster = (x < -0.207) & (z > 0.33 * H) & (z < 0.56 * H)
W[holster] = 0
W[holster, ix["Hips"]] = 0.35
W[holster, ix["RightUpLeg"]] = 0.65
order = np.argsort(-W, 1)[:, 4:]
np.put_along_axis(W, order, 0.0, 1)
W /= W.sum(1, keepdims=True)
report["holster_verts"] = int(holster.sum())

for i, v in enumerate(body.data.vertices):
    v.co = P[i]
for n in names:
    g = body.vertex_groups.new(name=n)
    for vi in np.nonzero(W[:, ix[n]] > 0.004)[0]:
        g.add([int(vi)], float(W[vi, ix[n]]), "REPLACE")
body.parent = arm
mod = body.modifiers.new("Armature", "ARMATURE")
mod.object = arm

# --- carry limbs into the donor's rest directions and make that the rest pose
activate(arm)
arm.animation_data_clear()
bpy.ops.object.mode_set(mode="POSE")
for pb in arm.pose.bones:
    pb.matrix_basis.identity()
for pre in ("Left", "Right"):
    for n in ("Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot"):
        bpy.context.view_layer.update()
        pb = arm.pose.bones[pre + n]
        q = (pb.tail - pb.head).normalized().rotation_difference(donor_dir[pre + n])
        m = q.to_matrix().to_4x4() @ pb.matrix.to_3x3().to_4x4()
        pb.matrix = Matrix.Translation(pb.head) @ m
bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode="OBJECT")
activate(body)
bpy.ops.object.modifier_apply(modifier="Armature")
activate(arm)
bpy.ops.object.mode_set(mode="POSE")
bpy.ops.pose.armature_apply(selected=False)
bpy.ops.object.mode_set(mode="OBJECT")
low = min(v.co.z for v in body.data.vertices)
report["feet_after_rest"] = round(low, 4)
mod = body.modifiers.new("Armature", "ARMATURE")
mod.object = arm
body.data.normals_split_custom_set([(0, 0, 0)] * len(body.data.loops))
for p in body.data.polygons:
    p.use_smooth = True

# --- stretch check: the longest any edge grows in any kept clip
vsets = {}
bpy.context.scene.render.fps = 30
ad = arm.animation_data_create()
el = np.array([e.vertices[:] for e in body.data.edges])


def posed():
    dg = bpy.context.evaluated_depsgraph_get()
    me = body.evaluated_get(dg).data
    c = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", c)
    return c.reshape(-1, 3)


def play(name, frame):
    act = bpy.data.actions[name]
    ad.action = act
    if act.slots:
        ad.action_slot = act.slots[0]
    bpy.context.scene.frame_set(int(act.frame_range[0]) + frame)


base = np.array([v.co[:] for v in body.data.vertices])
l0 = np.linalg.norm(base[el[:, 0]] - base[el[:, 1]], axis=1)
for n in KEEP:
    worst = 0.0
    a0, a1 = bpy.data.actions[n].frame_range
    for f in np.linspace(0, a1 - a0, 6).astype(int):
        play(n, int(f))
        c = posed()
        worst = max(worst, float((np.linalg.norm(c[el[:, 0]] - c[el[:, 1]], axis=1) - l0).max()))
    report["stretch_" + n] = round(worst, 3)
print("@@", report)

# --- debug pictures
sc = bpy.context.scene
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sc.collection.objects.link(cam)
sc.collection.objects.link(sun)
sun.rotation_euler, sun.data.energy = (0.7, 0.2, 0.3), 3
w = bpy.data.worlds.new("w")
w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.45, .45, .5, 1)
sc.world, sc.camera, cam.data.lens = w, cam, 58
sc.view_settings.view_transform = "Standard"
sc.render.engine = "CYCLES"
sc.cycles.samples, sc.cycles.use_denoising = 6, False
sc.render.resolution_x, sc.render.resolution_y = 420, 640
for n in ["REST"] + KEEP:
    if n == "REST":
        ad.action = None
        for pb in arm.pose.bones:
            pb.matrix_basis.identity()
    else:
        play(n, 12)
    for view, a in (("f", 0.0), ("s", 1.1)):
        cam.location = (4.0 * math.sin(a), -4.0 * math.cos(a), H * 0.52)
        cam.rotation_euler = (math.pi / 2, 0, a)
        sc.render.filepath = os.path.join(DBG, "%s_%s.png" % (n, view))
        bpy.ops.render.render(write_still=True)
bpy.data.objects.remove(cam)
bpy.data.objects.remove(sun)
ad.action = None
for act in [q for q in bpy.data.actions if q.name not in KEEP]:
    bpy.data.actions.remove(act)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=True, export_animation_mode="ACTIONS",
                          export_image_format="JPEG", export_jpeg_quality=88, export_yup=True)
print("@@ exported", OUT, os.path.getsize(OUT))
