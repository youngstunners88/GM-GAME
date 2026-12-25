"""B7 (founder 2026-11-29): give the draw's stranger real arms.

The supplied cowboy.glb is two STATIC meshes with the same topology - "Idle" (arms down) and "Draw" (right arm aimed).
It cannot hover a hand over the holster, draw, take a recoil or throw its arms out when shot. This script:
  1. builds a small rig on the Idle mesh (Hips, Spine, Neck, Head, Left/Right Arm, ForeArm, Hand, Fingers, FingerTips, Thumb, UpLeg, Leg,
     Foot), slims the gloves and closes the splayed little finger (HAND_SLIM, LITTLE_IN),
  2. fits the right arm's three segments to the Draw mesh by Kabsch (vertex for vertex - same topology), so the baked
     aimed pose is reproduced by the rig, then blends each arm vertex between its two nearest bones by least squares
     against that pose (the left arm mirrors the right),
  3. keys the clips: Idle, Hover (hand over the holster), Draw (hover -> grip ON the holstered gun -> clear -> aim),
     Recoil, Fall, and his comedy: Strut (the walk to his mark), NeckStretch (loosening up before the bell) and Gloat (he won:
     doubled up laughing, then a jig with the Bitcoin held high),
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
NECK = (Vector((0, 0.012, 0.795)), Vector((0, 0.008, 0.845)))
HEAD = (Vector((0, 0.008, 0.845)), Vector((0, 0.008, 0.97)))
LEG = {"R": [Vector((-0.060, 0.012, 0.490)), Vector((-0.070, 0.020, 0.275)), Vector((-0.083, 0.024, 0.075)), Vector((-0.092, -0.070, 0.020))]}
LEG["L"] = [Vector((-p.x, p.y, p.z)) for p in LEG["R"]]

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


def smooth01(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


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


def arm_offset(p, r=0.075):
    """How far the left arm's own cloth and skin sit from the mirrored right arm's, round one joint (the supplied mesh is not symmetric)."""
    off = Vector()
    for _ in range(8):
        there = [v for v in vi if v.x < -0.16 and (v - p).length < r]
        q = Vector((-p.x, p.y, p.z)) + off
        here = [v for v in vi if v.x > 0.16 and (v - q).length < r]
        a = sum(there, Vector()) / len(there) - p
        b = sum(here, Vector()) / len(here) - q
        off += b - Vector((-a.x, a.y, a.z))
    return off


J["L"] = [J["L"][0]] + [q + arm_offset(p) for p, q in zip(J["R"][1:], J["L"][1:])]
# The wrist bends where the glove meets its cuff. PALM keeps the mid-palm point: hand targets are given for it.
CUFF = {"R": 0.045, "L": 0.032}                              # from the mid-palm back to the wrist, model units
PALM = {k: J[k][2].copy() for k in "RL"}
for k in "RL":
    d = (J[k][3] - J[k][2]).normalized()
    at = J[k][2] - d * CUFF[k]
    ring = [v for v in vi if abs((v - at).dot(d)) < 0.012 and (v - at).length < 0.05]
    J[k][2] = sum(ring, Vector()) / len(ring)
    # the elbow sits on the middle of the sleeve, half way down the arm
    d = (J[k][2] - J[k][0]).normalized()
    at = J[k][0].lerp(J[k][2], 0.53)
    for _ in range(4):
        ring = [v for v in vi if abs((v - at).dot(d)) < 0.015 and (v - at).length < 0.07 and abs(v.x) > 0.15]
        lo, hi = [Vector([f(v[i] for v in ring) for i in range(3)]) for f in (min, max)]
        mid = (lo + hi) / 2
        at = mid - d * (mid - J[k][0].lerp(J[k][2], 0.53)).dot(d)
    J[k][1] = at + Vector((0.0, 0.006, 0.0))


def hand_frame(k):
    """(along the fingers, toward the thumb's side, out of the palm) of a rest hand."""
    a = (J[k][3] - PALM[k]).normalized()
    across = {"R": Vector((-0.30411, -0.88279, 0.35805)), "L": Vector((-0.02637, -0.99949, 0.01818))}[k]
    b = (across - a * across.dot(a)).normalized()
    n = a.cross(b).normalized()
    return (a, b, n) if k == "L" else (a, b, -n)


FRAME = {k: hand_frame(k) for k in "RL"}


def in_hand(k, v):
    return Vector(((v - PALM[k]).dot(FRAME[k][0]), (v - PALM[k]).dot(FRAME[k][1]), (v - PALM[k]).dot(FRAME[k][2])))


def from_hand(k, q):
    return PALM[k] + FRAME[k][0] * q.x + FRAME[k][1] * q.y + FRAME[k][2] * q.z


def digit(k, tip, base):
    """A digit's root and tip in the hand's frame, and a function giving how much of a point belongs to it."""
    d = tip - base

    def share(q):
        t = (q - base).dot(d) / d.length_squared
        off = (q - base - d * max(0.0, min(1.0, t))).length
        return smooth01((t + 0.10) / 0.40) * (1.0 - smooth01((off - 0.013) / 0.007))
    return base, tip, share


HANDFUL = {k: [i for i, v in enumerate(vi) if v.x * (1 if k == "L" else -1) > 0.2 and -CUFF[k] < in_hand(k, v).x < 0.12
               and (v - PALM[k]).length < 0.10] for k in "RL"}
DIGITS = {}
for k in "RL":
    inside = [in_hand(k, vi[i]) for i in HANDFUL[k]]
    thumb = max(inside, key=lambda q: q.z + q.y * 0.5)
    little = min(inside, key=lambda q: q.y)
    DIGITS[k] = {"Thumb": digit(k, thumb, thumb + Vector((-0.036, -0.014, -0.032))),
                 "Little": digit(k, little, Vector((little.x - 0.031, -0.026, little.z)))}
    print("hand", k, "thumb tip", tuple(round(x, 3) for x in thumb), "little tip", tuple(round(x, 3) for x in little), "longest", round(max(q.x for q in inside), 3))
KNUCKLE = {k: max(in_hand(k, vi[i]).x for i in HANDFUL[k]) - 0.056 for k in "RL"}
MIDDLE = {k: KNUCKLE[k] + 0.026 for k in "RL"}
print("left joints", [tuple(round(x, 3) for x in p) for p in J["L"]])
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
eb("Neck", *NECK, "Spine")
eb("Head", *HEAD, "Neck")
SIDE = {"R": "Right", "L": "Left"}
for k, side in SIDE.items():
    p = J[k]
    eb(side + "Arm", p[0], p[1], "Spine")
    eb(side + "ForeArm", p[1], p[2], side + "Arm")
    eb(side + "Hand", p[2], p[3], side + "ForeArm")
    at = [from_hand(k, Vector((x, 0.006, 0.0))) for x in (KNUCKLE[k], MIDDLE[k], MIDDLE[k] + 0.030)]
    eb(side + "Fingers", at[0], at[1], side + "Hand")
    eb(side + "FingerTips", at[1], at[2], side + "Fingers")
    eb(side + "Thumb", from_hand(k, DIGITS[k]["Thumb"][0]), from_hand(k, DIGITS[k]["Thumb"][1]), side + "Hand")
    p = LEG[k]
    eb(side + "UpLeg", p[0], p[1], "Hips")
    eb(side + "Leg", p[1], p[2], side + "UpLeg")
    eb(side + "Foot", p[2], p[3], side + "Leg")
bpy.ops.object.mode_set(mode="OBJECT")
REST = {b.name: b.matrix_local.copy() for b in arm_data.bones}

# --- weights ---------------------------------------------------------------------------------------------------------
idle.parent = rig
mod = idle.modifiers.new("Skin", "ARMATURE")
mod.object = rig
mod.show_viewport = False                    # the skin is evaluated only for the measurements at the end
groups = {b.name: idle.vertex_groups.new(name=b.name) for b in arm_data.bones}
W = [dict() for _ in vi]


def body_weights(v):
    """Head, neck, trunk and legs: each joint blends over a band, the two legs share the crotch, and the holster hangs on the right thigh."""
    if v.z > 0.60:
        neck = smooth01((v.z - 0.775) / 0.045) * (1.0 - smooth01((abs(v.x) - 0.065) / 0.040) if v.z < 0.83 else 1.0)
        head = smooth01((v.z - 0.825) / 0.035)
        return {"Spine": 1 - neck, "Neck": neck * (1 - head), "Head": neck * head}
    spine = smooth01((v.z - 0.50) / 0.08)
    thigh = smooth01((0.525 - v.z) / 0.11)
    if v.x < -0.108 and 0.30 < v.z < 0.54:
        thigh = max(thigh, smooth01((0.54 - v.z) / 0.05))
    out = {"Spine": spine * (1 - thigh), "Hips": (1 - spine) * (1 - thigh)}
    right = 1.0 - smooth01((v.x + 0.03) / 0.06) if v.z > 0.40 else float(v.x < 0)
    shin = smooth01((0.275 + 0.035 - v.z) / 0.07)
    foot = smooth01((0.075 + 0.018 - v.z) / 0.03)
    for side, share in (("Right", right), ("Left", 1.0 - right)):
        out[side + "UpLeg"] = thigh * share * (1 - shin)
        out[side + "Leg"] = thigh * share * shin * (1 - foot)
        out[side + "Foot"] = thigh * share * shin * foot
    return out


for vx, v in enumerate(vi):
    W[vx] = {n: x for n, x in body_weights(v).items() if x > 1e-4}
# Arm weights run SMOOTHLY along the arm (shoulder -> elbow -> wrist): each arm vertex is placed on the S-E-W-T polyline and
# blends between neighbouring bones over a band round each joint. (A least-squares fit to the Draw pose gave hard upper-arm /
# forearm boundaries that tore the elbow crease open by 25 cm as soon as the elbow bent - measured by Ep2SpatialFit.skin_stretch.)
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
# Vertices closer than WELD are one point of the cloth: weighted apart, the supplied mesh's hairline cracks gape when the arm lifts.
WELD = 0.004
near = kdtree.KDTree(len(vi))
for vx, v in enumerate(vi):
    near.insert(v, vx)
near.balance()
gid = [-1] * len(vi)
weld = []
for vx, v in enumerate(vi):
    if gid[vx] < 0:
        for _, other, _ in near.find_range(v, WELD):
            if gid[other] < 0:
                gid[other] = len(weld)
        weld.append(v)
nbrs = [set() for _ in range(len(weld))]
for e in idle.data.edges:
    a_, b_ = gid[e.vertices[0]], gid[e.vertices[1]]
    if a_ != b_:
        nbrs[a_].add(b_)
        nbrs[b_].add(a_)
ARM_BONES = tuple(side + n for side in ("Right", "Left") for n in ("Arm", "ForeArm", "Hand"))
for side in ("Right", "Left"):
    share = [0.0] * len(weld)
    cnt = [0] * len(weld)
    for vx, ws in enumerate(W):
        share[gid[vx]] += sum(x for n, x in ws.items() if n in ARM_BONES and n.startswith(side))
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
        cw = chain_weights(weld[gid[vx]], J[k])
        arm_part = {n: x for n, x in cw.items() if n != "Spine"}
        tot = sum(arm_part.values())
        if tot < 1e-4:
            arm_part = {"Arm": 1.0}
            tot = 1.0
        body = {n: x for n, x in W[vx].items() if n not in ARM_BONES}
        btot = sum(body.values())
        out = {side + n: a_ * x / tot for n, x in arm_part.items()}
        if 1.0 - a_ > 1e-4:
            if btot <= 0:
                body = {"Spine": 1.0}
                btot = 1.0
            for n, x in body.items():
                out[n] = out.get(n, 0.0) + (1.0 - a_) * x / btot
        W[vx] = out
# The hand's share goes on to its digits: the fingers fold at the knuckles and at the middle joint, the thumb at its root.
for k in "RL":
    side = SIDE[k]
    for vx in range(len(vi)):
        held = W[vx].get(side + "Hand", 0.0)
        if held <= 0.0:
            continue
        q = in_hand(k, vi[vx])
        th = DIGITS[k]["Thumb"][2](q)
        lit = DIGITS[k]["Little"][2](q)
        fold = max(smooth01((q.x - KNUCKLE[k] + 0.010) / 0.020), lit)
        tip = smooth01((q.x - MIDDLE[k] + 0.007) / 0.014)
        W[vx][side + "Thumb"] = held * th
        W[vx][side + "Fingers"] = held * (1 - th) * fold * (1 - tip)
        W[vx][side + "FingerTips"] = held * (1 - th) * fold * tip
        W[vx][side + "Hand"] = held * (1 - th) * (1 - fold)

HAND_SLIM = 0.86                                            # the glove's breadth and depth against the supplied mesh
LITTLE_IN = 31.0                                            # degrees the little finger closes toward the others
mesh_normals = [Vector(c.vector) for c in idle.data.corner_normals]
turned = {}
for k in "RL":
    a, b, n = FRAME[k]
    root, _, share = DIGITS[k]["Little"]
    for vx in HANDFUL[k]:
        if sum(x for m, x in W[vx].items() if m.startswith(SIDE[k]) and m[len(SIDE[k]):] in ("Hand", "Fingers", "FingerTips", "Thumb")) < 0.05:
            continue
        q = in_hand(k, vi[vx])
        r = Quaternion(Vector((0, 0, 1)), math.radians(LITTLE_IN) * share(q))
        q = root + r @ (q - root)
        slim = 1.0 + (HAND_SLIM - 1.0) * smooth01((q.x + CUFF[k]) / 0.025)
        idle.data.vertices[vx].co = idle.matrix_world.inverted() @ from_hand(k, Vector((q.x, q.y * slim, q.z * slim)))
        axes = Matrix((a, b, n)).transposed()
        turned[vx] = axes @ r.to_matrix() @ axes.transposed()
idle.data.normals_split_custom_set([turned[l.vertex_index] @ m if l.vertex_index in turned else m for l, m in zip(idle.data.loops, mesh_normals)])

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


I4 = Quaternion()
HAND_BONES = tuple(side + n for side in ("Right", "Left") for n in ("Fingers", "FingerTips", "Thumb"))
LEG_BONES = ("RightUpLeg", "RightLeg", "RightFoot", "LeftUpLeg", "LeftLeg", "LeftFoot")


# How far a hand is closed: degrees at the knuckles, degrees at the middle joints, the thumb's share of the way across the palm.
LOOSE, READY, HOLD, FLAT = (20, 32, 0.45), (30, 34, 0.35), (62, 78, 0.95), (6, 10, 0.25)


def close_hand(k, hand, shut):
    """The finger and thumb matrices of one posed hand."""
    side = SIDE[k]
    a, b, n = FRAME[k]
    hd = hand @ REST[side + "Hand"].inverted()
    curl = a.cross(n)
    f = hd @ rot_about(REST[side + "Fingers"].translation, Quaternion(curl, math.radians(shut[0])).to_matrix())
    t = f @ rot_about(REST[side + "FingerTips"].translation, Quaternion(curl, math.radians(shut[1])).to_matrix())
    root, tip, _ = DIGITS[k]["Thumb"]
    points = (from_hand(k, tip) - from_hand(k, root)).normalized()
    over = (a * 0.80 + n * 0.55 - b * 0.10).normalized()
    th = hd @ rot_about(REST[side + "Thumb"].translation, I4.slerp(points.rotation_difference(over), shut[2]).to_matrix())
    return {side + "Fingers": f @ REST[side + "Fingers"], side + "FingerTips": t @ REST[side + "FingerTips"], side + "Thumb": th @ REST[side + "Thumb"]}


def between(a, b, w):
    return tuple(x + (y - x) * w for x, y in zip(a, b))


def pose(shut_r=None, shut_l=None, **bones):
    """bones: name -> armature-space matrix. Missing bones stay at rest (riding their parents); hands without a shape hang LOOSE."""
    full = {}
    sp = bones.get("Spine", REST["Spine"])
    full["Hips"] = bones.get("Hips", REST["Hips"])
    full["Spine"] = sp
    spine_m = sp @ REST["Spine"].inverted()
    full["Neck"] = bones.get("Neck", spine_m @ REST["Neck"])
    full["Head"] = bones.get("Head", full["Neck"] @ REST["Neck"].inverted() @ REST["Head"])
    hips_m = full["Hips"] @ REST["Hips"].inverted()
    for n in LEG_BONES:
        full[n] = bones.get(n, hips_m @ REST[n])
    for n in ("RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"):
        full[n] = bones.get(n, spine_m @ REST[n])
    for k, shut in (("R", shut_r), ("L", shut_l)):
        if shut is None and SIDE[k] + "Fingers" in bones:
            full.update({SIDE[k] + n: bones[SIDE[k] + n] for n in ("Fingers", "FingerTips", "Thumb")})
        else:
            full.update(close_hand(k, full[SIDE[k] + "Hand"], shut or LOOSE))
    return full


def spine_rot(q):
    return rot_about(SPINE[0], q.to_matrix()) @ REST["Spine"]


def turned_to(k, a, b):
    """The hand's own turn that points its fingers along `a` with the thumb's side toward `b`."""
    a = a.normalized()
    b = (b - a * b.dot(a)).normalized()
    rest = Matrix(FRAME[k]).transposed()
    n = a.cross(b) if k == "L" else b.cross(a)
    return (Matrix((a, b, n)).transposed() @ rest.transposed()).to_quaternion()


def arm_at(k, sd, wrist, pole, hand=None):
    """An arm with its wrist at a point in the room; `hand` is the hand's own turn in the room (default: along the forearm)."""
    ra, rf = two_bone(k, wrist, pole, sd)
    if k == "L":                                          # the forearm bends straight off the upper arm: no twist wrung out of the elbow
        fore = J[k][2] - J[k][1]
        rf = (ra @ fore).rotation_difference(rf @ fore) @ ra
    if hand is not None:                                  # part of the hand's roll is taken by the forearm, as in a real arm
        u = (rf @ (J[k][2] - J[k][1])).normalized()
        rel = hand @ rf.inverted()
        roll = 2.0 * math.atan2(Vector((rel.x, rel.y, rel.z)).dot(u), rel.w)
        roll = (roll + math.pi) % (2.0 * math.pi) - math.pi
        rf = Quaternion(u, roll * 0.45) @ rf
    qi = sd.to_quaternion().inverted()
    return arm_chain(k, qi @ ra, qi @ rf, qi @ (hand if hand is not None else rf), sd)


def palm_at(k, sd, palm, pole, hand=None):
    """arm_at, aimed so that the middle of the palm (not the wrist) lands on `palm`."""
    wrist = palm.copy()
    for _ in range(12):
        arm = arm_at(k, sd, wrist, pole, hand)
        wrist += (palm - arm[SIDE[k] + "Hand"] @ REST[SIDE[k] + "Hand"].inverted() @ PALM[k]) * 0.8
    return arm


# the gun in the hand (armature space): the game's measured aim, converted to model units
gun_aim_g = Matrix.Translation((COWBOY_HAND_DRAW * COWBOY_HEIGHT - OPP_GUN_GRIP) / S)
holster_g = Matrix.Translation(OPP_HOLSTER / S) @ Matrix.Rotation(OPP_HOLSTER_RX, 4, "X")
gun_aim = g2b_mat(gun_aim_g)
# aimed: thumb up, the palm against the right side of the grip, the fingers ready to close round its front
AIM_ALONG = Vector((0.05, -1.0, -0.10)).normalized()
grip_at = g2b_vec(COWBOY_HAND_DRAW) * COWBOY_HEIGHT / S
AIM_CHAIN = palm_at("R", Matrix.Identity(4), grip_at - AIM_ALONG * 0.012 + Vector((-0.016, 0.0, 0.0)), Vector((-0.55, 0.0, -1.0)).normalized(),
                    turned_to("R", AIM_ALONG, Vector((0.0, 0.0, 1.0))))
aim_q = {n: (AIM_CHAIN[n] @ REST[n].inverted()).to_quaternion() for n in ("RightArm", "RightForeArm", "RightHand")}
holster = g2b_mat(holster_g)
G = AIM_CHAIN["RightHand"].inverted() @ gun_aim            # bone frame (posed bone matrix) -> gun            # the gun in the hand's frame
hand_grip = holster @ G.inverted() @ REST["RightHand"].inverted()   # delta taking the rest hand onto the grip
grip_wrist = hand_grip @ J["R"][2]
print("grip wrist", tuple(round(x, 3) for x in grip_wrist), "rest wrist", tuple(round(x, 3) for x in J["R"][2]))

POLE_OUT_BACK = Vector((-0.10, 1.0, 0.0)).normalized()     # the elbow bends back, close to his side

def grip_pose(offset=Vector((0, 0, 0))):
    return arm_at("R", Matrix.Identity(4), grip_wrist + offset, POLE_OUT_BACK, hand_grip.to_quaternion())


GRIP = grip_pose()
reach = (GRIP["RightHand"] @ REST["RightHand"].inverted() @ J["R"][2] - grip_wrist).length
print("grip reach error %.4f model units (%.1f cm)" % (reach, reach * S * 100))
HOVER_OFF = Vector((-0.014, 0.0, 0.050))
HOVER = grip_pose(HOVER_OFF)                                # the hand ~9 cm over the grip, a touch outboard: hovering, not touching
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
LEFT_READY = relaxed("L", 23.0, 14.0)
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
    for n in ("Hips", "Spine", "Neck", "Head", "RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand") + HAND_BONES + LEG_BONES:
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


# --- whole-body acting ------------------------------------------------------------------------------------------------
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


def turn(x=0.0, y=0.0, z=0.0):
    """Degrees: x leans him forward, y leans him to his left, z turns him to his left (a hanging limb swings back for x > 0)."""
    return Quaternion(Z, math.radians(z)) @ Quaternion(Y, math.radians(y)) @ Quaternion(X, math.radians(x))


def ease(t, a, b):
    return smooth01((t - a) / (b - a))


def bump(t, a, b, c, d):
    """0 -> 1 over a..b, held, 1 -> 0 over c..d."""
    return ease(t, a, b) * (1.0 - ease(t, c, d))


SOLE_TOE, SOLE_HEEL = 0.085, -0.045                         # from the ankle, along the boot: where it rolls off and where it lands


def leg_to(k, hips, ground, yaw=0.0, pitch=0.0, bow=0.35):
    """One leg with its boot at `ground` (the ankle's x, y and the sole's height). `pitch` > 0 lifts the heel (rolling on the toe), < 0 lifts
    the toe (on the heel). `bow` pushes the knee outward: a rider's legs."""
    side = SIDE[k]
    p = LEG[k]
    sgn = -1.0 if k == "R" else 1.0
    rf = turn(z=sgn * yaw) @ turn(x=pitch)
    pivot = Vector((0.0, -(SOLE_TOE if pitch > 0 else SOLE_HEEL), -p[2].z))
    flat = turn(z=sgn * yaw)
    ankle = Vector((ground.x, ground.y, ground.z + p[2].z)) + flat @ pivot - rf @ pivot
    hip = hips @ p[0]
    l1, l2 = (p[1] - p[0]).length, (p[2] - p[1]).length
    d = ankle - hip
    over = d.length - (l1 + l2) * 0.995
    if over > 0.0:
        REACH[0] = max(REACH[0], over)
    dl = min(d.length, (l1 + l2) * 0.995)
    dn = d.normalized()
    pole = Vector((sgn * bow, -1.0, 0.0)).normalized()
    a = math.acos(max(-1.0, min(1.0, (l1 * l1 + dl * dl - l2 * l2) / (2 * l1 * dl))))
    up = (pole - dn * pole.dot(dn)).normalized()
    knee = hip + (dn * math.cos(a) + up * math.sin(a)) * l1
    end = hip + dn * dl
    ru = (p[1] - p[0]).rotation_difference(knee - hip)
    rl = (p[2] - p[1]).rotation_difference(end - knee)
    out = {}
    for n, r, at, frm in (("UpLeg", ru, hip, p[0]), ("Leg", rl, knee, p[1]), ("Foot", rf, end, p[2])):
        out[side + n] = Matrix.Translation(at) @ r.to_matrix().to_4x4() @ Matrix.Translation(-frm) @ REST[side + n]
    return out


REACH = [0.0]


def body(shift=Vector((0, 0, 0)), hips=I4, spine=I4, neck=I4, head=I4, neck_up=Vector((0, 0, 0))):
    """Hips moved by `shift` and turned; spine, neck and head turned on top. Returns (bone matrices, hips delta, spine delta)."""
    hd = Matrix.Translation(shift) @ rot_about(Vector((0, 0, 0.49)), hips.to_matrix())
    sd = hd @ rot_about(SPINE[0], spine.to_matrix())
    nd = sd @ Matrix.Translation(neck_up * 0.6) @ rot_about(NECK[0], neck.to_matrix())
    hh = nd @ Matrix.Translation(neck_up * 0.4) @ rot_about(HEAD[0], head.to_matrix())
    return {"Hips": hd @ REST["Hips"], "Spine": sd @ REST["Spine"], "Neck": nd @ REST["Neck"], "Head": hh @ REST["Head"]}, hd, sd


def arm_rel(k, sd, upper, fore, hand=None):
    """An arm from turns relative to his chest (upper arm, forearm on top of it, hand on top of that)."""
    f = upper @ fore
    return arm_chain(k, upper, f, f @ (hand or I4), sd)


def mix(a, b, w):
    """Blend two sets of bone matrices."""
    if w <= 0.0:
        return a
    if w >= 1.0:
        return b
    return {n: Matrix.Translation(a[n].to_translation().lerp(b[n].to_translation(), w)) @ a[n].to_quaternion().slerp(b[n].to_quaternion(), w).to_matrix().to_4x4() for n in a}


HOVERING = pose(READY, LOOSE, **HOVER, **LEFT_READY)


STAND = {k: Vector((LEG[k][2].x, LEG[k][2].y, 0.0)) for k in "RL"}

# Strut: 0.9 s for two steps at 1.5 m/s (gold_town.gd OPP_STRUT_SPEED). Chest out, bow-legged, knees thrown high, a rolling rump, elbows
# out as if he carried a barrel under each arm, and a head that pecks forward on every step.
STRUT_T, STRUT_SPEED, STANCE = 0.9, 1.5, 0.56


def strut(ph):
    stride = STRUT_SPEED / S * STRUT_T * STANCE              # how far a planted boot travels back under him
    step = math.sin(2 * math.pi * ph)                      # +1: mid-stance of the right leg
    dip = math.cos(4 * math.pi * ph)
    mats, hd, sd = body(Vector((-0.030 * step, 0.0, -0.040 - 0.012 * dip)),
                        turn(x=-4, y=-8 * step, z=-11 * math.cos(2 * math.pi * ph)),
                        turn(x=-9 + 2 * dip, y=13 * step, z=24 * math.cos(2 * math.pi * ph)),
                        turn(x=10 + 9 * math.cos(4 * math.pi * ph + 0.9), z=-6 * math.cos(2 * math.pi * ph)),
                        turn(x=-4, y=-9 * step, z=-6 * math.cos(2 * math.pi * ph)),
                        Vector((0, -0.016 * math.cos(4 * math.pi * ph + 0.9), 0.006)))
    for k, off in (("R", 0.0), ("L", 0.5)):
        u = (ph + off) % 1.0
        sgn = -1.0 if k == "R" else 1.0
        x = sgn * 0.105
        if u < STANCE:
            v = u / STANCE
            y = -stride * 0.5 + stride * v
            pitch = -16 * (1 - ease(v, 0.0, 0.16)) + 30 * ease(v, 0.62, 1.0)
            z = 0.0
        else:
            v = (u - STANCE) / (1 - STANCE)
            y = stride * 0.5 - (stride + 0.03 * math.sin(math.pi * v)) * smooth01(v)
            z = 0.150 * math.sin(math.pi * v) ** 1.3
            pitch = 30 * (1 - ease(v, 0.0, 0.45)) - 30 * bump(v, 0.45, 0.72, 0.80, 1.0) - 16 * ease(v, 0.80, 1.0)
            x += sgn * 0.028 * math.sin(math.pi * v)
        mats.update(leg_to(k, hd, Vector((x, y, z)), 24.0, pitch, 0.75))
    c = math.cos(2 * math.pi * ph)
    for k, sgn, fwd in (("R", -1.0, c), ("L", 1.0, -c)):    # each arm swings against its own leg
        mats.update(arm_rel(k, sd, turn(x=24 * fwd, y=sgn * -6), turn(x=-34 + 12 * fwd, y=sgn * -30)))
    return pose(**mats)


# NeckStretch: from Hover back to Hover. He lets his head sink to one shoulder, takes his chin in his free hand, rolls it down across his chest to
# the other side, leans on it until it cracks, then lets go, rolls his shoulders and looks up at Lil Blunt again.
NECK_S = 3.6
CRACK_S = 1.95                                              # gold_town.gd OPP_CRACK_S


def curve(t, *keys):
    """A smooth line through (time, value) keys, still at both ends."""
    if t <= keys[0][0]:
        return keys[0][1]
    for i in range(len(keys) - 1):
        (t0, v0), (t1, v1) = keys[i], keys[i + 1]
        if t <= t1:
            def slope(j):
                if j <= 0 or j >= len(keys) - 1 or (keys[j][1] - keys[j - 1][1]) * (keys[j + 1][1] - keys[j][1]) <= 0:
                    return 0.0
                return (keys[j + 1][1] - keys[j - 1][1]) / (keys[j + 1][0] - keys[j - 1][0])
            h, u = t1 - t0, (t - t0) / (t1 - t0)
            return ((1 + 2 * u) * (1 - u) ** 2 * v0 + u * (1 - u) ** 2 * h * slope(i) + u * u * (3 - 2 * u) * v1 + u * u * (u - 1) * h * slope(i + 1))
    return keys[-1][1]


CHIN = Vector((0.050, -0.066, 0.797))                       # where the middle of his palm rests, on the left of the jaw
CHIN_HAND = (Vector((-0.84, -0.50, 0.02)), Vector((0.30, -0.25, 1.0)))   # his fingers wrap round the chin, his thumb lies up the cheek


def neck_stretch(t):
    tip = curve(t, (0.10, 0), (0.85, 30), (1.10, 32), (1.45, 4), (1.80, -25), (1.90, -26), (1.97, -34), (2.20, -33), (2.75, -6), (3.10, 0))
    chin = curve(t, (0.10, 0), (0.85, -5), (1.10, -3), (1.45, 17), (1.80, 3), (1.90, 2), (1.97, -4), (2.20, -5), (2.60, -9), (3.00, 3), (3.30, 0))
    look = curve(t, (0.10, 0), (0.85, -6), (1.10, -7), (1.45, -2), (1.80, -13), (1.90, -14), (1.97, -24), (2.20, -22), (2.80, 0))
    roll = curve(t, (2.45, 0), (2.75, 1), (3.00, -0.35), (3.25, 0))
    mats, hd, sd = body(Vector((-0.00016 * tip, 0.0, -0.002)), I4,
                        turn(x=0.16 * chin - 3.0 * roll, y=0.14 * tip, z=0.10 * look), turn(x=0.45 * chin, y=0.46 * tip, z=0.40 * look),
                        turn(x=0.45 * chin, y=0.46 * tip, z=0.50 * look), Vector((0, 0, 0.004 * roll)))
    for k in "RL":
        mats.update(leg_to(k, hd, STAND[k], 0.0, 0.0, 0.1))
    # the gun hand never leaves its place over the holster
    grip_w = HOVER["RightHand"] @ REST["RightHand"].inverted() @ J["R"][2]
    mats.update(arm_at("R", sd, grip_w, POLE_OUT_BACK, hand_grip.to_quaternion()))
    # the free hand comes up in front of him, takes the chin and rides on the head until it lets go
    head = mats["Head"] @ REST["Head"].inverted()
    reach = curve(t, (0.55, 0), (1.18, 1), (2.22, 1), (2.95, 0))
    low = {n: sd @ LEFT_READY[n] for n in ("LeftArm", "LeftForeArm", "LeftHand")}
    from_q = (low["LeftHand"] @ REST["LeftHand"].inverted()).to_quaternion()
    on_q = head.to_quaternion() @ turned_to("L", *CHIN_HAND)
    from_p = low["LeftHand"] @ REST["LeftHand"].inverted() @ PALM["L"]
    palm = from_p.lerp(head @ CHIN, reach) + Vector((0.05, -0.11, -0.02)) * math.sin(math.pi * reach)
    up = palm_at("L", sd, palm, Vector((1.0, 0.10, -0.75)).normalized(), from_q.slerp(on_q, ease(reach, 0.15, 0.95)))
    mats.update(joined("L", mix(low, up, ease(reach, 0.0, 0.25)), sd))
    grab = bump(t, 1.00, 1.22, 2.18, 2.40)
    full = pose(READY, between(between(LOOSE, FLAT, math.sin(math.pi * reach)), (34, 30, 0.10), grab), **mats)
    return mix(HOVERING, full, ease(t, 0.0, 0.12) * (1.0 - ease(t, NECK_S - 0.20, NECK_S)))


# Gloat: from the aim. The gun comes down, he folds over slapping his thigh, throws himself back roaring, digs the Bitcoin out of his waistcoat
# and jigs with it held up.
GLOAT_S = 6.4
COIN_S = 2.95                                               # gold_town.gd OPP_COIN_S: his hand is at the waistcoat pocket
JIG_S, HOP_T = 3.45, 0.44
COIN_GRIP = (38, 30, 0.80)                                  # the Bitcoin between his fingers and thumb


def gloat(t):
    fold = bump(t, 0.30, 0.65, 1.55, 1.95)
    back = bump(t, 1.65, 2.00, 2.55, 2.95)
    jig = ease(t, JIG_S - 0.15, JIG_S + 0.15)
    laugh = max(fold, back, 0.45 * jig)
    ha = math.sin(t * 2 * math.pi * 5.2)
    slap = max(0.0, math.sin((t - 0.62) * 2 * math.pi * 2.8)) * bump(t, 0.62, 0.68, 1.50, 1.6)
    beat = (t - JIG_S) / HOP_T
    hop = abs(math.sin(math.pi * beat)) * jig
    sway = -math.sin(math.pi * beat) * jig      # over the leg he is hopping on
    mats, hd, sd = body(Vector((0.030 * sway, 0.030 * fold - 0.030 * back, -0.055 * fold - 0.035 * back - 0.030 * jig + 0.050 * hop + 0.006 * ha * laugh)),
                        turn(x=14 * fold - 8 * back, y=6 * sway, z=10 * sway),
                        turn(x=36 * fold - 20 * back - 4 * jig + 3.0 * ha * laugh, y=-8 * sway, z=-14 * sway),
                        turn(x=6 * fold - 12 * back - 5 * jig + 2.5 * ha * laugh, y=7 * sway),
                        turn(x=4 * fold - 14 * back - 7 * jig + 5 * ha * laugh, y=10 * math.sin(t * 2 * math.pi * 1.3) * laugh + 8 * sway),
                        Vector((0, 0, 0.004 * ha * laugh)))
    for k in "RL":
        sgn = -1.0 if k == "R" else 1.0
        free = max(0.0, sway * sgn * -1.0)                    # the leg off the ground kicks out in front
        g = STAND[k] + Vector((sgn * 0.022 * jig, 0.0, 0.0)) + Vector((sgn * 0.05, -0.13, 0.115)) * free + Vector((0, 0, 0.022)) * hop * (1 - free)
        mats.update(leg_to(k, hd, g, 14.0 * jig, -24.0 * free, 0.5))
    # the gun hand: down out of the aim, then pumped straight up at the sky
    aim = AIM_CHAIN
    hang = arm_rel("R", sd, turn(x=-16 - 14 * fold, y=-14), turn(x=-26))
    high = arm_rel("R", sd, turn(x=-20, y=92 + 10 * hop), turn(x=0, y=42 + 10 * hop))
    # the free hand: thigh slaps, belly, waistcoat pocket, then the coin at the end of a straight arm
    thigh = Vector((0.075, -0.075, 0.445)) + Vector((0.03, -0.09, 0.10)) * (1.0 - slap)
    belly = sd @ Vector((0.105, -0.120, 0.625 + 0.006 * ha))
    pocket = sd @ Vector((0.100, -0.120, 0.640))
    knee = palm_at("L", sd, hd @ thigh, Vector((0.9, 0.5, 0.1)).normalized())
    hold = palm_at("L", sd, belly.lerp(pocket, ease(t, 2.60, 2.90)), Vector((1.0, 0.8, 0.0)).normalized(), sd.to_quaternion() @ turn(z=-55) @ turn(x=-85))
    coin = arm_rel("L", sd, turn(x=-24, y=-(94 + 10 * hop)), turn(x=-6, y=-(40 + 10 * hop)))
    r = mix({n: aim[n] for n in hang}, hang, ease(t, 0.0, 0.42))
    r = mix(r, high, ease(t, JIG_S - 0.30, JIG_S + 0.10))
    ready = {n: sd @ LEFT_READY[n] for n in knee}
    l = mix(ready, knee, ease(t, 0.30, 0.70))
    l = mix(l, hold, ease(t, 1.55, 1.95))
    l = mix(l, coin, ease(t, COIN_S, COIN_S + 0.45))
    mats.update(joined("R", r, sd))
    mats.update(joined("L", l, sd))
    shut = between(between(LOOSE, FLAT, ease(t, 0.30, 0.60)), COIN_GRIP, ease(t, 2.55, 2.90))
    return mix(pose(HOLD, LOOSE, **AIM_CHAIN, **LEFT_READY), pose(HOLD, shut, **mats), ease(t, 0.0, 0.14))


def joined(k, mats, sd):
    """A blended arm put back together joint to joint (blending matrices lets the elbow drift off the upper arm)."""
    side = SIDE[k]
    q = {n: (mats[side + n] @ REST[side + n].inverted()).to_quaternion() for n in ("Arm", "ForeArm", "Hand")}
    qi = sd.to_quaternion().inverted()
    return arm_chain(k, qi @ q["Arm"], qi @ q["ForeArm"], qi @ q["Hand"], sd)


def breath(k):
    return {"Spine": spine_rot(Quaternion(Vector((1, 0, 0)), math.radians(1.2 * k))), **RELAX}


clip("Idle", [(1, breath(0)), (31, breath(1)), (61, breath(0))])


def acted(name, fn, seconds, start=0.0):
    n = round(seconds * FPS)
    clip(name, [(i + 1, fn(start + seconds * i / n)) for i in range(n + 1)])


acted("Strut", lambda t: strut(t / STRUT_T), STRUT_T)
acted("NeckStretch", neck_stretch, NECK_S)
acted("Gloat", gloat, GLOAT_S)
print("leg over-reach %.1f cm" % (REACH[0] * S * 100))
hover_low = grip_pose(HOVER_OFF + Vector((0.0, 0.0, -0.006)))
clip("Hover", [(1, HOVERING), (10, pose((24, 28, 0.30), LOOSE, **HOVER, **LEFT_READY)), (19, pose((36, 40, 0.42), LOOSE, **hover_low, **LEFT_READY)),
               (31, HOVERING)])
AIMED = pose(HOLD, LOOSE, **AIM_CHAIN, **LEFT_READY)
clip("Draw", [(1, HOVERING), (4, pose(HOLD, LOOSE, **GRIP, **LEFT_READY)), (7, pose(HOLD, LOOSE, **CLEAR, **LEFT_READY)), (10, AIMED), (14, AIMED)])
clip("Recoil", [(1, AIMED), (3, pose(HOLD, LOOSE, **recoil_pose(17), **LEFT_READY)), (7, pose(HOLD, LOOSE, **recoil_pose(7), **LEFT_READY)), (12, AIMED)])
clip("Fall", [(1, AIMED), (6, pose(FLAT, FLAT, **fall_pose(0.8))), (12, pose(FLAT, FLAT, **fall_pose(1.0))), (18, pose(LOOSE, LOOSE, **fall_pose(0.9)))])
bpy.ops.object.mode_set(mode="OBJECT")

mod.show_viewport = True
# rig fidelity: the fitted chain must reproduce the baked Draw mesh
dg = bpy.context.evaluated_depsgraph_get()
rig.animation_data.action = bpy.data.actions["Draw"]
bpy.context.scene.frame_set(9)
ev = idle.evaluated_get(bpy.context.evaluated_depsgraph_get())
me = ev.to_mesh()
errs = sorted(((ev.matrix_world @ me.vertices[i].co) - vd[i]).length for i in moved if i not in turned)
print("aimed sleeve against the supplied Draw mesh: median %.1f mm, p95 %.1f mm, worst %.1f mm (game scale)" % (
    errs[len(errs) // 2] * S * 1000, errs[int(len(errs) * 0.95)] * S * 1000, errs[-1] * S * 1000))
ev.to_mesh_clear()
# skin stretch per clip key (game cm): how much any edge grows over its rest length - torn or webbed skin reads tens of cm
rest_me = idle.data
rest_len = [((rest_me.vertices[e.vertices[0]].co - rest_me.vertices[e.vertices[1]].co).length, e.vertices[0], e.vertices[1]) for e in rest_me.edges]
for act in bpy.data.actions:
    rig.animation_data.action = act
    worst, worst_f, worst_at = 0.0, 0, None
    for f in range(int(act.frame_range[0]), int(act.frame_range[1]) + 1, 2):
        bpy.context.scene.frame_set(f)
        ev2 = idle.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m2 = ev2.to_mesh()
        for l0, a0, b0 in rest_len:
            grown = ((m2.vertices[a0].co - m2.vertices[b0].co).length - l0) * S * 100
            if grown > worst:
                worst, worst_f, worst_at = grown, f, vi[a0]
        ev2.to_mesh_clear()
    print("stretch %-7s worst edge growth %.1f cm at %.2f s, rest %s" % (act.name, worst, worst_f / FPS, tuple(round(x, 2) for x in worst_at)))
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
