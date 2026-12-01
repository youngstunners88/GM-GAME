"""B7 (founder 2026-11-29): give the draw's stranger real arms.

The supplied cowboy.glb is two STATIC meshes with the same topology - "Idle" (arms down) and "Draw" (right arm aimed).
It cannot hover a hand over the holster, draw, take a recoil or throw its arms out when shot. This script:
  1. builds a small rig on the Idle mesh (Hips, Spine, Head, Left/Right Arm, ForeArm, Hand),
  2. fits the right arm's three segments to the Draw mesh by Kabsch (vertex for vertex - same topology), so the baked
     aimed pose is reproduced by the rig, then blends each arm vertex between its two nearest bones by least squares
     against that pose (the left arm mirrors the right),
  3. keys the clips: Idle, Walk, Hover (hand over the holster), Draw (hover -> grip ON the holstered gun -> clear -> aim),
     Recoil, Fall,
  4. exports cowboy_duel.glb (one mesh, no images: Ep2TownFolk keeps cowboy.glb's own material on it, so the pack carries
     the textures once). cowboy.glb is untouched: the river and lake bandits keep
     their baked two-mesh swap.
The Borchardt's grip in the hand is taken from the game's measured aim (gold_town.gd COWBOY_HAND_DRAW / OPP_GUN_GRIP),
and the Draw clip's grip key puts that same grip exactly on the holstered gun (OPP_HOLSTER / OPP_HOLSTER_ROT), so the
hand is on the gun before the gun moves. Measured in engine by tests/ep2_spatial_fit_test.gd (_duel_and_bar_arms).

Run (pip bpy 5.2 or Blender 5.2):
  python -I tools/ep2_motion/rig_duel_cowboy.py -- src/episode2/assets/town/cowboy.glb src/episode2/assets/town/cowboy_duel.glb
"""
import math
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector, kdtree

SRC, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
FPS = 30

# --- game constants (gold_town.gd), glTF/Godot frame, metres at the game height -------------------------------------
COWBOY_HEIGHT = 1.84
COWBOY_HAND_DRAW = Vector((-0.122, 0.734, 0.315))
OPP_GUN_GRIP = Vector((0.0, -0.095, -0.012))
OPP_HOLSTER = Vector((-0.21, 0.93, 0.04))
OPP_HOLSTER_RX = math.pi * 0.5 - 0.12


def g2b_vec(v):
    """glTF (x, y up, z forward) -> Blender (x, -z, y)."""
    return Vector((v.x, -v.z, v.y))


A = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))   # glTF -> Blender basis change


def g2b_mat(m):
    return A @ m @ A.inverted()


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
idle = bpy.data.objects["Idle"]
draw = bpy.data.objects["Draw"]
vi = [idle.matrix_world @ v.co for v in idle.data.vertices]
vd = [draw.matrix_world @ v.co for v in draw.data.vertices]
assert len(vi) == len(vd), "Idle and Draw must share topology"
height = max(v.z for v in vi + vd) - min(v.z for v in vi + vd)
S = COWBOY_HEIGHT / height                    # game metres per model unit (Ep2TownFolk.setup scales to the union box)
bpy.data.objects.remove(draw, do_unlink=True)

# --- joints (model units, Blender frame), measured from the moved-vertex centroids of the Idle -> Draw pair ----------
J = {
    "R": [Vector((-0.150, 0.025, 0.745)), Vector((-0.222, 0.014, 0.612)), Vector((-0.295, -0.015, 0.522)), Vector((-0.348, -0.030, 0.440))],
}
J["L"] = [Vector((-p.x, p.y, p.z)) for p in J["R"]]
HIPS = (Vector((0, 0, 0.40)), Vector((0, 0, 0.55)))
SPINE = (Vector((0, 0, 0.55)), Vector((0, 0, 0.78)))
HEAD = (Vector((0, 0, 0.80)), Vector((0, 0, 0.97)))

# --- Kabsch: best rigid transform taking points P to Q ---------------------------------------------------------------
def kabsch(P, Q):
    import numpy as np
    p = np.array([list(x) for x in P])
    q = np.array([list(x) for x in Q])
    pc, qc = p.mean(0), q.mean(0)
    h = (p - pc).T @ (q - qc)
    u, _, vt = np.linalg.svd(h)
    d = np.sign(np.linalg.det(vt.T @ u.T))
    r = vt.T @ np.diag([1, 1, d]) @ u.T
    t = qc - r @ pc
    m = Matrix.Identity(4)
    for i in range(3):
        for j in range(3):
            m[i][j] = r[i][j]
        m[i][3] = t[i]
    return m


def seg_dist(v, a, b):
    d = b - a
    t = max(0.0, min(1.0, (v - a).dot(d) / d.length_squared))
    return (v - (a + d * t)).length, t


moved = [i for i in range(len(vi)) if (vi[i] - vd[i]).length > 0.002]


def fit_segments(R):
    segs = [("RightArm", R[0], R[1]), ("RightForeArm", R[1], R[2]), ("RightHand", R[2], R[3])]
    out = {}
    for i, (name, a, b) in enumerate(segs):
        pick = []
        for vx in moved:
            d, si, t = nearest_seg(vi[vx], segs)
            if si == i and 0.15 < t < 0.85:
                pick.append(vx)
        out[name] = kabsch([vi[x] for x in pick], [vd[x] for x in pick])
        out[name + "#"] = (len(pick), max((out[name] @ vi[x] - vd[x]).length for x in pick))
    return segs, out


def nearest_seg(v, segs):
    best = None
    for i, (n, a, b) in enumerate(segs):
        d, t = seg_dist(v, a, b)
        if best is None or d < best[0]:
            best = (d, i, t)
    return best


def joint_between(ma, mb, p0, lam=0.02):
    """The point both rigid transforms move alike (a joint): least squares, pulled gently toward the first guess."""
    import numpy as np
    a = np.array([[ma[i][j] - mb[i][j] for j in range(3)] for i in range(3)])
    c = np.array([mb[i][3] - ma[i][3] for i in range(3)])
    lhs = a.T @ a + lam * np.eye(3)
    rhs = a.T @ c + lam * np.array(list(p0))
    return Vector(np.linalg.solve(lhs, rhs).tolist())


# the joints refined from the pair: the shoulder is where the upper arm's fit leaves the body still, the elbow and wrist where
# neighbouring segments agree
for it in range(3):
    R = J["R"]
    segs_r, fit = fit_segments(R)
    J["R"] = [joint_between(fit["RightArm"], Matrix.Identity(4), R[0]),
              joint_between(fit["RightArm"], fit["RightForeArm"], R[1]),
              joint_between(fit["RightForeArm"], fit["RightHand"], R[2]), R[3]]
R = J["R"]
segs_r, fit = fit_segments(R)
J["L"] = [Vector((-p.x, p.y, p.z)) for p in J["R"]]
for n in ("RightArm", "RightForeArm", "RightHand"):
    print("fit %s: %d verts, worst %.4f" % (n, *fit.pop(n + "#")))
print("joints", [tuple(round(x, 3) for x in p) for p in J["R"]])
arm_data = bpy.data.armatures.new("DuelRig")
rig = bpy.data.objects.new("DuelRig", arm_data)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")


def eb(name, h, t, parent=None):
    b = arm_data.edit_bones.new(name)
    b.head, b.tail = h, t
    b.roll = 0.0
    if parent:
        b.parent = arm_data.edit_bones[parent]
    return b


eb("Hips", *HIPS)
eb("Spine", *SPINE, "Hips")
eb("Head", *HEAD, "Spine")
SIDE = {"R": "Right", "L": "Left"}
for k, side in SIDE.items():
    p = J[k]
    eb(side + "Arm", p[0], p[1], "Spine")
    eb(side + "ForeArm", p[1], p[2], side + "Arm")
    eb(side + "Hand", p[2], p[3], side + "ForeArm")
bpy.ops.object.mode_set(mode="OBJECT")
REST = {b.name: b.matrix_local.copy() for b in arm_data.bones}

# --- weights ---------------------------------------------------------------------------------------------------------
idle.parent = rig
mod = idle.modifiers.new("Skin", "ARMATURE")
mod.object = rig
groups = {b.name: idle.vertex_groups.new(name=b.name) for b in arm_data.bones}
W = [dict() for _ in vi]
for vx, v in enumerate(vi):
    W[vx]["Head" if v.z > 0.80 else ("Spine" if v.z > 0.53 else "Hips")] = 1.0
# Arm weights run SMOOTHLY along the arm (shoulder -> elbow -> wrist): each arm vertex is placed on the S-E-W-T polyline and
# blends between neighbouring bones over a band round each joint. (A least-squares fit to the Draw pose gave hard upper-arm /
# forearm boundaries that tore the elbow crease open by 25 cm as soon as the elbow bent - measured by Ep2SpatialFit.skin_stretch.)
def smooth01(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


BANDS = [(0.035, 0.035), (0.06, 0.06), (0.02, 0.025)]   # half-widths (model units) round shoulder, elbow, wrist


def chain_weights(v, J4):
    s_, e_, w_, t_ = J4
    segs = [(s_, e_), (e_, w_), (w_, t_)]
    lens = [(b - a).length for a, b in segs]
    # arc-length position of the vertex's nearest point on the polyline
    best = None
    acc = 0.0
    for i, (a, b) in enumerate(segs):
        d, t = seg_dist(v, a, b)
        # before the shoulder: allow a negative position so the armpit blends into the spine
        if i == 0:
            raw = (v - a).dot((b - a).normalized())
            pos = raw if raw < 0 else acc + t * lens[i]
        else:
            pos = acc + t * lens[i]
        if best is None or d < best[0]:
            best = (d, pos)
        acc += lens[i]
    pos = best[1]
    j_pos = [0.0, lens[0], lens[0] + lens[1]]
    names = ["Spine", "Arm", "ForeArm", "Hand"]
    w = {"Spine": 1.0}
    for j, (lo, hi) in enumerate(BANDS):
        k = smooth01((pos - (j_pos[j] - lo)) / (lo + hi))
        nxt = {}
        for n, wt in w.items():
            if n == names[j]:
                nxt[n] = nxt.get(n, 0.0) + wt * (1 - k)
                nxt[names[j + 1]] = nxt.get(names[j + 1], 0.0) + wt * k
            else:
                nxt[n] = nxt.get(n, 0.0) + wt
        w = nxt
    return {n: x for n, x in w.items() if x > 1e-4}


arm_set = set()
for vx in moved:
    cw = chain_weights(vi[vx], J["R"])
    W[vx] = {("Spine" if n == "Spine" else "Right" + n): x for n, x in cw.items()}
    arm_set.add(vx)
# the left arm: mirror of the right. Each left-side vertex looks up its nearest MIRRORED right-side vertex (any, not only arm ones -
# the supplied mesh is not symmetric to a centimetre, so a tight match left two thirds of the left hand on the hips and tore it) and
# takes that vertex's arm weights when it is an arm vertex.
right_side = [i for i, v in enumerate(vi) if v.x < -0.05]
kd = kdtree.KDTree(len(right_side))
for vx in right_side:
    kd.insert(Vector((-vi[vx].x, vi[vx].y, vi[vx].z)), vx)
kd.balance()
mirrored = 0
for vx, v in enumerate(vi):
    if v.x <= 0.05:
        continue
    co, src, dist = kd.find(v)
    if src in arm_set and dist < 0.08:
        W[vx] = {n.replace("Right", "Left"): w for n, w in W[src].items()}
        mirrored += 1
print("arm verts: right %d, left %d" % (len(arm_set), mirrored))
# Smooth each side's ARM SHARE over the mesh's own neighbours (welded across UV seams): membership in the arm came from which vertices
# the Draw mesh moved - a hard line round the back of the shoulder that stretched 14-17 cm when the arm came up. Then re-spread
# the share along the arm with chain_weights; the torso keeps the rest.
SMOOTH_PASSES = 14
weld = {}
gid = []
for v in vi:
    key = (round(v.x * 2000), round(v.y * 2000), round(v.z * 2000))
    gid.append(weld.setdefault(key, len(weld)))
nbrs = [set() for _ in range(len(weld))]
for e in idle.data.edges:
    a_, b_ = gid[e.vertices[0]], gid[e.vertices[1]]
    if a_ != b_:
        nbrs[a_].add(b_)
        nbrs[b_].add(a_)
for side in ("Right", "Left"):
    share = [0.0] * len(weld)
    cnt = [0] * len(weld)
    for vx, ws in enumerate(W):
        share[gid[vx]] += sum(x for n, x in ws.items() if n.startswith(side))
        cnt[gid[vx]] += 1
    share = [s_ / max(1, c_) for s_, c_ in zip(share, cnt)]
    for _ in range(SMOOTH_PASSES):
        share = [0.5 * share[g] + 0.5 * (sum(share[o] for o in nbrs[g]) / len(nbrs[g])) if nbrs[g] else share[g] for g in range(len(weld))]
    k = "R" if side == "Right" else "L"
    for vx, v in enumerate(vi):
        a_ = share[gid[vx]]
        if a_ < 1e-3:
            continue
        if (side == "Right" and v.x > 0.02) or (side == "Left" and v.x < -0.02):
            continue
        cw = chain_weights(v, J[k])
        arm_part = {n: x for n, x in cw.items() if n != "Spine"}
        tot = sum(arm_part.values())
        if tot < 1e-4:
            arm_part = {"Arm": 1.0}
            tot = 1.0
        body = {n: x for n, x in W[vx].items() if not n.startswith(("Right", "Left"))}
        btot = sum(body.values())
        out = {side + n: a_ * x / tot for n, x in arm_part.items()}
        if 1.0 - a_ > 1e-4:
            if btot <= 0:
                body = {"Spine": 1.0}
                btot = 1.0
            for n, x in body.items():
                out[n] = out.get(n, 0.0) + (1.0 - a_) * x / btot
        W[vx] = out
for vx, ws in enumerate(W):
    for n, w in ws.items():
        if w > 0.0:
            groups[n].add([vx], w, "REPLACE")

# --- posing in armature space: each bone gets an absolute rotation about its own (posed) head ------------------------
def rot_about(p, r):
    return Matrix.Translation(p) @ r.to_4x4() @ Matrix.Translation(-p)


def arm_chain(k, r_arm, r_fore, r_hand, spine=Matrix.Identity(4)):
    """Posed armature-space matrices for one arm, from absolute rotations (Quaternion) relative to the rest pose."""
    p = J[k]
    side = SIDE[k]
    s0 = spine @ p[0]
    ma = Matrix.Translation(s0) @ (spine.to_quaternion() @ r_arm).to_matrix().to_4x4() @ Matrix.Translation(-p[0])
    e = ma @ p[1]
    mf = Matrix.Translation(e) @ (spine.to_quaternion() @ r_fore).to_matrix().to_4x4() @ Matrix.Translation(-p[1])
    w = mf @ p[2]
    mh = Matrix.Translation(w) @ (spine.to_quaternion() @ r_hand).to_matrix().to_4x4() @ Matrix.Translation(-p[2])
    return {side + "Arm": ma @ REST[side + "Arm"], side + "ForeArm": mf @ REST[side + "ForeArm"], side + "Hand": mh @ REST[side + "Hand"]}


def two_bone(k, wrist, pole, spine=Matrix.Identity(4)):
    """Absolute rotations (arm, fore) putting the wrist at `wrist` (armature space), elbow bending toward `pole`."""
    p = [spine @ x for x in J[k]]
    q = spine.to_quaternion()
    l1 = (J[k][1] - J[k][0]).length
    l2 = (J[k][2] - J[k][1]).length
    s = p[0]
    d = wrist - s
    dl = min(d.length, l1 + l2 - 1e-4)
    dn = d.normalized()
    cos_a = (l1 * l1 + dl * dl - l2 * l2) / (2 * l1 * dl)
    a = math.acos(max(-1.0, min(1.0, cos_a)))
    side_axis = dn.cross(pole).normalized()
    up = side_axis.cross(dn).normalized()             # in the plane of dn and pole, perpendicular to dn
    e = s + (dn * math.cos(a) + up * math.sin(a)) * l1
    w = s + dn * dl
    r_arm = (q @ (J[k][1] - J[k][0])).rotation_difference(e - s) @ q
    r_fore = (q @ (J[k][2] - J[k][1])).rotation_difference(w - e) @ q
    return r_arm, r_fore


def pose(**bones):
    """bones: name -> armature-space matrix. Missing bones stay at rest (riding their parents)."""
    full = {}
    sp = bones.get("Spine", REST["Spine"])
    full["Hips"] = bones.get("Hips", REST["Hips"])
    full["Spine"] = sp
    spine_m = sp @ REST["Spine"].inverted()
    full["Head"] = bones.get("Head", spine_m @ REST["Head"])
    for n in ("RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"):
        full[n] = bones.get(n, spine_m @ REST[n])
    return full


def spine_rot(q):
    return rot_about(SPINE[0], q.to_matrix()) @ REST["Spine"]


I4 = Quaternion()
AIM = fit                                                   # the fitted Draw: absolute matrices about each rest head
aim_q = {n: fit[n].to_quaternion() for n in fit}
# the aim pose as a chain (keeps the joints connected): rotations from the fit
AIM_CHAIN = arm_chain("R", aim_q["RightArm"], aim_q["RightForeArm"], aim_q["RightHand"])

# the gun in the hand (armature space): the game's measured aim, converted to model units
gun_aim_g = Matrix.Translation((COWBOY_HAND_DRAW * COWBOY_HEIGHT - OPP_GUN_GRIP) / S)
holster_g = Matrix.Translation(OPP_HOLSTER / S) @ Matrix.Rotation(OPP_HOLSTER_RX, 4, "X")
gun_aim = g2b_mat(gun_aim_g)
holster = g2b_mat(holster_g)
G = AIM_CHAIN["RightHand"].inverted() @ gun_aim            # bone frame (posed bone matrix) -> gun            # the gun in the hand's frame
hand_grip = holster @ G.inverted() @ REST["RightHand"].inverted()   # delta taking the rest hand onto the grip
grip_wrist = hand_grip @ J["R"][2]
print("grip wrist", tuple(round(x, 3) for x in grip_wrist), "rest wrist", tuple(round(x, 3) for x in J["R"][2]))

POLE_OUT_BACK = Vector((-0.6, 0.8, 0.0)).normalized()      # elbows bend out and back

def grip_pose(offset=Vector((0, 0, 0))):
    w = grip_wrist + offset
    ra, rf = two_bone("R", w, POLE_OUT_BACK)
    ch = arm_chain("R", ra, rf, I4)
    # the hand turns to the grip's orientation, its head on the forearm's end
    rh = hand_grip.to_quaternion()
    wrist = ch["RightForeArm"] @ REST["RightForeArm"].inverted() @ J["R"][2]
    ch["RightHand"] = Matrix.Translation(wrist) @ rh.to_matrix().to_4x4() @ Matrix.Translation(-J["R"][2]) @ REST["RightHand"]
    return ch

GRIP = grip_pose()
reach = (GRIP["RightHand"] @ REST["RightHand"].inverted() @ J["R"][2] - grip_wrist).length
print("grip reach error %.4f model units (%.1f cm)" % (reach, reach * S * 100))
HOVER = grip_pose(Vector((-0.014, 0.0, 0.060)))             # the hand ~11 cm over the grip, a touch outboard: hovering, not touching
# The supplied mesh stands in an A-pose, arms ~35 degrees out from his sides. A man at rest lets them hang: each upper arm swings in
# about the front-back axis (Blender Y: negative brings the right hand in, positive the left), the elbow a little bent forward
# (about X, negative is forward for an arm hanging down).
def relaxed(k, inward=21.0, bend=9.0):
    sgn = -1.0 if k == "R" else 1.0
    ra = Quaternion((0, 1, 0), math.radians(sgn * inward))
    rf = ra @ Quaternion((1, 0, 0), math.radians(-bend))
    return arm_chain(k, ra, rf, rf)


RELAX = {**relaxed("R"), **relaxed("L")}
# the free (left) hand during the draw: hanging loose, the elbow a touch more bent - balance, not a second gun
LEFT_READY = relaxed("L", 17.0, 16.0)
CLEAR = grip_pose(Vector((0.0, -0.06, 0.12)))               # the gun lifted clear of the leather, coming forward


def recoil_pose(deg):
    """The aimed arm with the forearm and hand kicked up by `deg` about the elbow's lateral axis."""
    k = Quaternion(Vector((1, 0, 0)), math.radians(-deg))      # about +X a negative turn lifts a forward-pointing (-Y) forearm
    ra = Quaternion(Vector((1, 0, 0)), math.radians(-deg * 0.35)) @ aim_q["RightArm"]
    return arm_chain("R", ra, k @ aim_q["RightForeArm"], k @ aim_q["RightHand"])


def fall_pose(k):
    """Shot: both arms fly up and out as he goes over backwards."""
    up_r = Quaternion(Vector((0, 1, 0)), math.radians(40 * k)) @ Quaternion(Vector((1, 0, 0)), math.radians(-35 * k))
    ra = up_r @ aim_q["RightArm"]
    rf = Quaternion(Vector((1, 0, 0)), math.radians(20 * k)) @ ra
    r = arm_chain("R", ra, rf, rf)
    la = Quaternion(Vector((0, 1, 0)), math.radians(-70 * k)) @ Quaternion(Vector((1, 0, 0)), math.radians(-30 * k))
    lf = Quaternion(Vector((0, 1, 0)), math.radians(-85 * k)) @ Quaternion(Vector((1, 0, 0)), math.radians(-30 * k))
    r.update(arm_chain("L", la, lf, lf))
    return r


def swing(k, deg):
    """Walking arm swing from the relaxed hang: right forward when k > 0, left back."""
    out = {}
    for side, sgn in (("R", 1), ("L", -1)):
        inward = Quaternion((0, 1, 0), math.radians((-1.0 if side == "R" else 1.0) * 19.0))
        a = Quaternion(Vector((1, 0, 0)), math.radians(-deg * k * sgn)) @ inward
        f = Quaternion(Vector((1, 0, 0)), math.radians(-(deg * 0.6 + 8) * max(0.0, k * sgn) - 6)) @ a
        out.update(arm_chain(side, a, f, f))
    return out


# --- clips -----------------------------------------------------------------------------------------------------------
rig.animation_data_create()
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="POSE")
for pb in rig.pose.bones:
    pb.rotation_mode = "QUATERNION"


def key(frame, mats):
    frame -= 1                                # clips start at frame 0 = 0 s in the engine (the Draw grip key lands at 0.1 s)
    bpy.context.scene.frame_set(frame)        # the evaluated action must not pull a parent back to another frame's key
    full = pose(**mats)
    for n in ("Hips", "Spine", "Head", "RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"):
        pb = rig.pose.bones[n]
        pb.matrix = full[n]
        bpy.context.view_layer.update()
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        pb.keyframe_insert("location", frame=frame)


def clip(name, frames):
    act = bpy.data.actions.new(name)
    rig.animation_data.action = act
    for f, mats in frames:
        key(f, mats)
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, int(frames[0][0]) - 1, act)
    strip.name = name
    track.mute = True                      # muted while the next clips are authored and checked (NLA would blend under them)
    rig.animation_data.action = None
    print("clip", name, frames[-1][0] / FPS, "s")


def breath(k):
    return {"Spine": spine_rot(Quaternion(Vector((1, 0, 0)), math.radians(1.2 * k))), **RELAX}


clip("Idle", [(1, breath(0)), (31, breath(1)), (61, breath(0))])
clip("Walk", [(1, swing(1, 16)), (16, swing(-1, 16)), (31, swing(1, 16))])
clip("Hover", [(1, {**HOVER, **LEFT_READY}),
               (16, {**grip_pose(Vector((-0.014, 0.0, 0.050))), **LEFT_READY}),
               (31, {**HOVER, **LEFT_READY})])
clip("Draw", [(1, {**HOVER, **LEFT_READY}), (4, {**GRIP, **LEFT_READY}), (7, {**CLEAR, **LEFT_READY}),
              (10, {**AIM_CHAIN, **LEFT_READY}), (14, {**AIM_CHAIN, **LEFT_READY})])
clip("Recoil", [(1, {**AIM_CHAIN, **LEFT_READY}), (3, {**recoil_pose(17), **LEFT_READY}), (7, {**recoil_pose(7), **LEFT_READY}),
                (12, {**AIM_CHAIN, **LEFT_READY})])
clip("Fall", [(1, {**AIM_CHAIN, **LEFT_READY}), (6, fall_pose(0.8)), (12, fall_pose(1.0)), (18, fall_pose(0.9))])
bpy.ops.object.mode_set(mode="OBJECT")

# rig fidelity: the fitted chain must reproduce the baked Draw mesh
dg = bpy.context.evaluated_depsgraph_get()
rig.animation_data.action = bpy.data.actions["Draw"]
bpy.context.scene.frame_set(9)
ev = idle.evaluated_get(bpy.context.evaluated_depsgraph_get())
me = ev.to_mesh()
errs = sorted(((ev.matrix_world @ me.vertices[i].co) - vd[i]).length for i in moved)
print("draw fidelity: median %.1f mm, p95 %.1f mm, worst %.1f mm (game scale)" % (
    errs[len(errs) // 2] * S * 1000, errs[int(len(errs) * 0.95)] * S * 1000, errs[-1] * S * 1000))
ev.to_mesh_clear()
# skin stretch per clip key (game cm): how much any edge grows over its rest length - torn or webbed skin reads tens of cm
rest_me = idle.data
rest_len = [((rest_me.vertices[e.vertices[0]].co - rest_me.vertices[e.vertices[1]].co).length, e.vertices[0], e.vertices[1]) for e in rest_me.edges]
for act in bpy.data.actions:
    rig.animation_data.action = act
    worst = 0.0
    for f in range(int(act.frame_range[0]), int(act.frame_range[1]) + 1, 2):
        bpy.context.scene.frame_set(f)
        ev2 = idle.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m2 = ev2.to_mesh()
        for l0, a0, b0 in rest_len:
            worst = max(worst, ((m2.vertices[a0].co - m2.vertices[b0].co).length - l0) * S * 100)
        ev2.to_mesh_clear()
    print("stretch %-7s worst edge growth %.1f cm" % (act.name, worst))
rig.animation_data.action = None
bpy.context.scene.frame_set(1)

for t in rig.animation_data.nla_tracks:
    t.mute = False
bpy.context.scene.render.fps = FPS
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_animations=True,
                          export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_image_format="NONE",
                          export_yup=True, export_apply=False, export_def_bones=False, export_optimize_animation_size=True)
print("wrote", OUT, "scale", S)
