"""Rich opens the Sharps case, takes the rifle out, and puts it back: two authored full-body takes (CaseOut, CaseBack).

One timeline owns everything. Editable controls (empties with F-curves, collection "RICH_CASE_CTL") say where the hips, chest, hands, feet, lid and
rifle are; solve() turns them into Rich's bones frame by frame (analytic two-bone arms and legs on his real bone lengths), keys the armature so
the take can be scrubbed in the viewport, and writes tools/ep2_blender/rich_case_take.json for tools/ep2_motion/build_rich_case_take.gd.

  live:      import author_rich_case as A; A.run(repo)          (rebuilds the controls, solves, bakes)
             A.run(repo, block=False)                           (keeps controls edited by hand in the viewport)
  headless:  blender -b --factory-startup -P tools/ep2_blender/author_rich_case.py -- --repo . [--save out.blend]

Space: everything is solved in the Armory's building frame, Godot axes (x across, y up, z to the shop front), metres. Blender shows (x, -z, y).
"""
import json, math, os, sys
import bpy
from mathutils import Matrix, Quaternion, Vector

FPS = 30
V = Vector
P = "mixamorig_"
# ---- the staging (kept in step with Ep2SharpsCase / Ep2ArmoryIntro by the exported take itself) -----------------------------------------
SPOT = V((2.12, 0.0, -5.20))            # where he stands
CASE_YAW = math.radians(90.0)           # square to the case (+x)
PLAYER = V((0.4, 0.0, -3.1))
GRIP_Z = -5.13                          # the rifle's grip along the case; muzzle to the back wall (-z), the way he will hold it
FELT = 0.925
NEAR_PANE = 2.362
LID_OPEN = 1.2
ARC = 0.14                              # m: how high a hand goes over the case edge on its way to and from the rifle
LEN = {"CaseOut": 4.6, "CaseBack": 5.0}
TURN = {"CaseOut": (2.75, 4.05), "CaseBack": (0.25, 1.55)}
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))        # Godot -> Blender


def ease(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def basis(q):                           # 3 column vectors -> Matrix
    return Matrix((q[0], q[1], q[2])).transposed()


def load_xf(a):
    m = basis((V(a[0:3]), V(a[3:6]), V(a[6:9]))).to_4x4()
    m.translation = V(a[9:12])
    return m


def rx(a): return Matrix.Rotation(a, 3, "X")
def ry(a): return Matrix.Rotation(a, 3, "Y")


def rigid(r, t):
    m = r.to_4x4()
    m.translation = t
    return m


class Rig:
    def __init__(s, repo):
        s.d = json.load(open(os.path.join(repo, "tools/ep2_blender/rich_case_rig.json")))
        s.names = [b["name"] for b in s.d["bones"]]
        s.i = {n[len(P):]: k for k, n in enumerate(s.names)}
        s.par = [b["parent"] for b in s.d["bones"]]
        s.rest = [load_xf(b["rest"]) for b in s.d["bones"]]
        s.restG = s.fk([(m.to_quaternion(), m.translation.copy()) for m in s.rest])
        s.sk = load_xf(s.d["skeleton_in_folk"])
        s.rel = load_xf(s.d["rifle_in_hand"])
        s.floor = s.d["floor_y"]
        s.hinge = V(s.d["hinge"]); s.pull = V(s.d["pull"])
        s.wr = V(s.d["wrist_right"]); s.wl = V(s.d["wrist_left"])
        s.L = {n: s.rest[s.i[n]].translation.length for n in s.i}

    def pose(s, clip):
        out = []
        for n in s.names:
            a = s.d["poses"][clip][n]
            out.append((Quaternion((a[3], a[0], a[1], a[2])), V(a[4:7])))
        return out

    def fk(s, pose):
        g = []
        for k, (q, t) in enumerate(pose):
            m = rigid(q.to_matrix(), t)
            g.append(m if s.par[k] < 0 else g[s.par[k]] @ m)
        return g


# ---- controls ----------------------------------------------------------------------------------------------------------------------------
# channel -> [(second, value), ...]; Blender eases between the keys (auto-clamped), a control holds outside them.
BLOCK = {
    "CaseOut": {
        "pitch": [(0.0, 0), (0.95, 5), (1.64, 22), (2.28, 33), (2.42, 33), (3.5, 0)],                   # deg, one bend: down once, up once
        "hip_back": [(0.0, 0), (1.55, 0.02), (2.28, 0.05), (2.42, 0.05), (3.45, 0)],
        "hip_down": [(0.0, 0), (1.55, 0.004), (2.2, 0.03), (2.45, 0.03), (3.45, 0)],
        "twist": [(0.0, 0), (0.75, -5), (1.62, -17), (2.3, 3), (2.5, 3), (3.5, 0)],                     # deg, - = left shoulder forward
        "lid": [(0.86, 0), (1.66, LID_OPEN)],
        "l_pull": [(0.1, 0), (0.82, 1), (1.66, 1), (2.2, 0)],
        "l_gun": [(1.66, 0), (2.36, 1)],
        "r_gun": [(1.3, 0), (2.26, 1)],
        "grip_turn": [(2.12, 1), (2.45, 1), (3.3, 0)],
        "lift": [(2.36, 0), (3.0, 1)],
        "carry": [(2.5, 0), (3.95, 1)], "settle": [(3.15, 0), (4.05, 1)],
        "look_case": [(0.0, 1), (2.75, 1), (3.6, 0)],
        "r_fx": [(0.0, -0.21), (0.9, -0.17), (1.3, -0.15)], "r_fy": [(0.0, 0.95), (0.9, 1.08), (1.3, 1.24)], "r_fz": [(0.0, 0.07), (0.9, 0.09), (1.3, 0.11)],
        "l_fx": [(0.0, 0.21), (0.5, 0.21), (1.5, 0.21)], "l_fy": [(0.0, 0.95), (0.55, 1.22), (1.5, 1.3)], "l_fz": [(0.0, 0.07), (0.55, 0.05), (1.5, 0.22)],
        "to_start": [(0.0, 1), (0.45, 0)], "to_end": [(3.1, 0), (4.05, 1)],
        "l_fist": [(0.35, 0), (0.85, 0.2), (1.1, 0.2), (1.4, 0.6), (1.6, 0.6), (1.85, 0.15), (2.1, 0.2), (2.4, 1)],
        "r_fist": [(1.3, 0.1), (2.0, 0.15), (2.28, 1)],
    },
    "CaseBack": {
        "pitch": [(0.55, 0), (2.36, 33), (2.55, 33), (3.36, 22), (4.12, 5), (4.8, 0)],
        "hip_back": [(0.55, 0), (2.36, 0.05), (2.55, 0.05), (3.3, 0.03), (4.6, 0)],
        "hip_down": [(0.55, 0), (2.3, 0.03), (2.6, 0.03), (3.3, 0.006), (4.6, 0)],
        "twist": [(0.6, 0), (2.2, 3), (2.55, 3), (3.34, -17), (4.05, -5), (4.7, 0)],
        "lid": [(3.34, LID_OPEN), (4.12, 0)],
        "l_gun": [(2.42, 1), (3.08, 0)],
        "l_pull": [(2.6, 0), (3.32, 1), (4.16, 1), (4.56, 0)],
        "r_gun": [(2.48, 1), (3.6, 0)],
        "grip_turn": [(1.2, 0), (2.1, 1), (2.6, 1)],
        "lift": [(1.75, 1), (2.36, 0)],
        "carry": [(0.45, 1), (2.1, 0)], "settle": [(0.3, 1), (1.1, 0)],
        "look_case": [(0.3, 0), (1.2, 1), (4.9, 1)],
        "r_fx": [(2.9, -0.15), (3.4, -0.17), (4.6, -0.21)], "r_fy": [(2.9, 1.25), (3.4, 1.12), (4.6, 0.95)], "r_fz": [(2.9, 0.11), (3.4, 0.09), (4.6, 0.07)],
        "l_fx": [(2.7, 0.21), (4.2, 0.21), (4.8, 0.21)], "l_fy": [(2.7, 1.3), (4.42, 1.2), (4.86, 0.95)], "l_fz": [(2.7, 0.22), (4.42, 0.03), (4.8, 0.07)],
        "to_start": [(0.35, 1), (1.3, 0)], "to_end": [(4.42, 0), (4.88, 1)],
        "l_fist": [(2.4, 1), (2.65, 0.15), (3.0, 0.15), (3.3, 0.6), (3.6, 0.6), (3.9, 0.2), (4.2, 0.2), (4.5, 0)],
        "r_fist": [(2.45, 1), (2.7, 0.15), (3.3, 0.1), (4.3, 0)],
    },
}
CHANNELS = sorted(set(BLOCK["CaseOut"]) | set(BLOCK["CaseBack"]))


def block_controls(name):
    """The take's channels as F-curves on one empty (custom properties): editable in the Graph Editor."""
    ob = bpy.data.objects.get("CTL_" + name)
    if ob is None:
        ob = bpy.data.objects.new("CTL_" + name, None)
        ob.empty_display_type = "CUBE"; ob.empty_display_size = 0.05
        coll().objects.link(ob)
        ob.location = (SPOT.x, -SPOT.z, 2.2)
    ob.animation_data_clear()
    for ch in CHANNELS:
        keys = BLOCK[name].get(ch, [(0.0, 0.0)])
        for t, v in keys:
            ob[ch] = float(v)
            ob.keyframe_insert('["%s"]' % ch, frame=1 + t * FPS)
    for fc in curves(ob):
        for k in fc.keyframe_points:
            k.interpolation = "BEZIER"; k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED"
        fc.update()
    return ob


def curves(ob):
    act = ob.animation_data.action
    return [fc for l in act.layers for st in l.strips for cb in st.channelbags for fc in cb.fcurves]


def coll():
    c = bpy.data.collections.get("RICH_CASE_CTL")
    if c is None:
        c = bpy.data.collections.new("RICH_CASE_CTL")
        bpy.context.scene.collection.children.link(c)
    return c


# ---- the solve ---------------------------------------------------------------------------------------------------------------------------
class Solver:
    def __init__(s, rig):
        s.r = rig
        s.counter = rig.pose("Counter"); s.held = rig.pose("SharpsCounter")
        gc = rig.fk(s.counter); gh = rig.fk(s.held)
        F = s.sk = rig.sk
        s.hold_local = F @ gh[rig.i["RightHand"]] @ rig.rel                      # the held rifle in his own frame
        s.hold_local = rigid(s.hold_local.to_3x3().normalized(), s.hold_local.translation)
        s.handL_rel = s.hold_local.inverted() @ F @ gh[rig.i["LeftHand"]]
        s.handR_rel = s.hold_local.inverted() @ F @ gh[rig.i["RightHand"]]
        s.feet = {k: (F @ gc[rig.i[k + "Foot"]]) for k in ("Left", "Right")}
        # his knees go the way the game's own standing clip has them: any other way and he drops into a squat for this take alone
        s.knee = {}
        for k in ("Left", "Right"):
            h, n, a = ((F @ gc[rig.i[k + j]]).translation for j in ("UpLeg", "Leg", "Foot"))
            s.knee[k] = n - (h + a) / 2
        s.free_rot = {k: (F @ gc[rig.i[k + "Hand"]]).to_3x3().normalized() for k in ("Left", "Right")}
        # rifle at rest: on its side, scope away from him, muzzle to the back wall
        lay = basis((V((0, 1, 0)), V((1, 0, 0)), V((0, 0, -1))))
        s.rest = rigid(lay, V((s.rest_x(), rig.d["rifle_rest"][10], GRIP_Z)))
        s.player_yaw = math.atan2(PLAYER.x - SPOT.x, PLAYER.z - SPOT.z)
        # palm: which way his palm faces, in the hand bone's frame (T-pose: down)
        s.palm = {}
        for k in ("Left", "Right"):
            g = rig.restG[rig.i[k + "Hand"]].to_3x3().normalized()
            n = g.transposed() @ V((0, -1, 0)); n.y = 0
            s.palm[k] = n.normalized()

    def rest_x(s): return s.r.d["rifle_rest"][9]

    def root(s, take, t):
        a, b = TURN[take]
        k = ease((t - a) / (b - a))
        if take == "CaseBack": k = 1 - k
        d = (s.player_yaw - CASE_YAW + math.pi) % (2 * math.pi) - math.pi
        return rigid(ry(CASE_YAW + d * k), V((SPOT.x, s.r.floor, SPOT.z))), k

    def gun(s, c, root):
        """The rifle: on the felt, straight up, then in his own frame to the hold."""
        up = rigid(s.rest.to_3x3(), s.rest.translation + V((0, 0.2 * c["lift"], 0)))
        if c["carry"] <= 0.0: return up
        case_root = rigid(ry(CASE_YAW), V((SPOT.x, s.r.floor, SPOT.z)))
        a = case_root.inverted() @ up
        k = c["carry"]
        q = a.to_quaternion().slerp(s.hold_local.to_quaternion(), k)
        p = a.translation.lerp(s.hold_local.translation, k)
        p.y = a.translation.y + (s.hold_local.translation.y - a.translation.y) * c["settle"]      # down to the hold only once clear of the case
        return root @ rigid(q.to_matrix(), p)

    def solve(s, take, t, c):
        r = s.r; I = r.i
        root, turn = s.root(take, t)
        S = root @ s.sk                                                      # skeleton -> building
        Sinv = S.inverted()
        pose = [(q.copy(), p.copy()) for q, p in s.counter]
        # fingers: the counter's loose hand closing to the hold's grip
        for side, f in (("Left", c["l_fist"]), ("Right", c["r_fist"])):
            for n, k in I.items():
                if n.startswith(side + "Hand") and n != side + "Hand":
                    pose[k] = (s.counter[k][0].slerp(s.held[k][0], max(0, min(1, f))), pose[k][1])
        rootR = root.to_3x3()
        lat = rootR @ V((1, 0, 0)); fwd = rootR @ V((0, 0, 1)); up = V((0, 1, 0))
        # hips: hinge there first (40 % of the bend), the rest up the spine
        pit = math.radians(c["pitch"]); tw = math.radians(c["twist"])
        hq, hp = pose[I["Hips"]]
        hp = hp + V((0, -c["hip_down"], -c["hip_back"]))
        pose[I["Hips"]] = ((Matrix.Rotation(pit * 0.45, 3, "X") @ hq.to_matrix()).to_quaternion(), hp)
        for b, w in (("Spine", 0.22), ("Spine1", 0.19), ("Spine2", 0.14)):
            s.turn(pose, I[b], S, Matrix.Rotation(pit * w, 3, lat) @ Matrix.Rotation(-tw * (w / 0.55), 3, up))
        # the look: at what his hands do, eased to Lil Blunt
        G = r.fk(pose)
        head = S @ G[I["Head"]].translation
        gun = s.gun(c, root)
        lidP = s.pull_at(c["lid"])
        busy = lidP.lerp(gun.translation, max(c["r_gun"] if take == "CaseOut" else c["r_gun"], 0))
        ahead = head + fwd * 1.0
        for b, w in (("Neck", 0.4), ("Head", 0.6)):
            tgt = ahead.lerp(busy, 0.62 * c["look_case"])
            G = r.fk(pose)
            face = (S.to_3x3() @ G[I["Head"]].to_3x3() @ r.restG[I["Head"]].to_3x3().transposed() @ V((0, 0, 1))).normalized()
            want = (tgt - head).normalized()
            ax = face.cross(want); an = face.angle(want)
            if ax.length > 1e-5 and c["look_case"] > 1e-4:
                full = min(an, math.radians(38)) * c["look_case"]
                s.turn(pose, I[b], S, Matrix.Rotation(full * (0.4 if b == "Neck" else 1.0), 3, ax.normalized()))
        # hands
        info = {}
        grip_yaw = math.radians(28.0) * c["grip_turn"]                         # over the case his wrist stays straight: the grip rolls into the hold as he lifts
        Rg = gun.to_3x3()
        turnR = Matrix.Rotation(-grip_yaw, 3, V((0, 1, 0)))
        hr = turnR @ Rg @ s.handR_rel.to_3x3().normalized()
        wr = gun.translation + turnR @ (Rg @ s.handR_rel.translation)
        hl = Rg @ s.handL_rel.to_3x3().normalized()
        wl = gun @ s.handL_rel.translation
        # left hand on the lid's pull: palm down on it when shut, pushing up under the edge as it rises
        a = math.radians(-10 + 56 * c["lid"] / LID_OPEN)
        fdir = V((math.cos(a), math.sin(a), 0)); pdir = V((math.sin(a), -math.cos(a), 0))
        hp_ = s.hand_basis("Left", fdir, pdir)
        wp = lidP - fdir * 0.092 - pdir * 0.018
        for side, frees, goals in (("Right", ("r_fx", "r_fy", "r_fz"), [(c["r_gun"], wr, hr)]),
                                   ("Left", ("l_fx", "l_fy", "l_fz"), [(c["l_pull"], wp, hp_), (c["l_gun"], wl, hl)])):
            f = root @ (V([c[k] for k in frees]) - V((0, s.r.floor, 0)))
            q = (rootR @ s.free_rot[side]).to_quaternion(); w = f
            fw = math.radians(-55) * min(1.0, max(0.0, (c[frees[2]] - 0.07) / 0.2))     # the forearm comes up: the hand turns with it
            q = Matrix.Rotation(fw, 3, lat).to_quaternion() @ q
            for k, p, b in goals:
                if k > 0:
                    w = w.lerp(p, k); q = q.slerp(b.to_quaternion(), k)
                    w = w + V((0, (0.05 if p is wp else ARC) * math.sin(math.pi * k), 0))           # over the near pane, not through it
            info[side] = s.arm(pose, S, side, w, q.to_matrix(), lat, fwd)
        # the start and end poses are the game's own clips: land on them exactly
        # (what he holds blends with him: the rifle keeps its place in his right hand, and the left hand stays on it)
        holding = max(c["to_end"] if take == "CaseOut" else c["to_start"], 0.0)
        in_hand = (S @ r.fk(pose)[I["RightHand"]]).inverted() @ gun
        for w, ref in ((c["to_start"], s.counter if take == "CaseOut" else s.held), (c["to_end"], s.held if take == "CaseOut" else s.counter)):
            if w > 0:
                pose = [(q.slerp(rq, w), p.lerp(rp, w)) for (q, p), (rq, rp) in zip(pose, ref)]
        if holding > 0 and c["r_gun"] >= 0.999:
            G = r.fk(pose)
            gun = S @ G[I["RightHand"]] @ in_hand
            gun = rigid(gun.to_3x3().normalized(), gun.translation)
            sh, el = (S @ G[I[b]].translation for b in ("LeftArm", "LeftForeArm"))
            wl = gun @ s.handL_rel.translation
            s.two_bone(pose, S, I["LeftArm"], I["LeftForeArm"], I["LeftHand"], wl, el - sh)
            want = gun.to_3x3() @ s.handL_rel.to_3x3().normalized()
            s.set_global(pose, I["LeftHand"], S, want)
            wr = (S @ r.fk(pose)[I["RightHand"]]).translation
        s.legs(pose, take, t, root, S, lat, fwd, turn)
        G = r.fk(pose)
        # how the rifle sits in his DRAWN right hand (the game seats it there)
        hand = S @ G[I["RightHand"]]
        info.update(gun=gun, lid=c["lid"], root=root, S=S, G=G, hand=hand, lidP=lidP, wantR=wr, wantL=wl, wantP=wp,
                    lhand=S @ G[I["LeftHand"]], pose=pose)
        return info

    def pull_at(s, ang):
        d = s.r.pull - s.r.hinge
        return s.r.hinge + Matrix.Rotation(-ang, 3, "Z") @ d

    def hand_basis(s, side, fdir, pdir):
        """World basis of the hand bone with its fingers (+Y) along fdir and its palm toward pdir."""
        pl = s.palm[side]
        src = basis((V((0, 1, 0)), pl, V((0, 1, 0)).cross(pl)))
        dst = basis((fdir, pdir, fdir.cross(pdir)))
        return dst @ src.transposed()

    def turn(s, pose, b, S, R):
        """Rotate bone b by R given in building space."""
        G = s.r.fk(pose)
        Rs = S.to_3x3().normalized(); loc = Rs.transposed() @ R @ Rs
        g = loc @ G[b].to_3x3()
        pg = G[s.r.par[b]].to_3x3() if s.r.par[b] >= 0 else Matrix.Identity(3)
        pose[b] = ((pg.transposed() @ g).to_quaternion(), pose[b][1])

    def set_global(s, pose, b, S, R):
        G = s.r.fk(pose)
        pg = S.to_3x3().normalized() @ G[s.r.par[b]].to_3x3()
        pose[b] = ((pg.transposed() @ R).to_quaternion(), pose[b][1])

    def two_bone(s, pose, S, a, f, h, tgt, pole):
        r = s.r
        G = r.fk(pose); A = S @ G[a].translation; E = S @ G[f].translation; H = S @ G[h].translation
        l1 = (E - A).length; l2 = (H - E).length
        d = tgt - A; full = d.length; mx = (l1 + l2) * 0.995
        kn = 0.96 * mx                                                        # the elbow never slams straight: the last 4 % eases in
        L = full if full < kn else kn + (mx - kn) * math.tanh((full - kn) / (mx - kn)); u = d.normalized()
        x = (L * L + l1 * l1 - l2 * l2) / (2 * L); hgt = math.sqrt(max(l1 * l1 - x * x, 0))
        p = (pole - u * pole.dot(u)).normalized()
        E2 = A + u * x + p * hgt; H2 = A + u * L
        s.turn(pose, a, S, (E - A).rotation_difference(E2 - A).to_matrix())
        G = r.fk(pose); E = S @ G[f].translation; H = S @ G[h].translation
        s.turn(pose, f, S, (H - E).rotation_difference(H2 - E).to_matrix())
        return max(0.0, full - L), math.degrees((A - E2).angle(H2 - E2))

    def arm(s, pose, S, side, tgt, R, lat, fwd):
        I = s.r.i; sg = 1 if side == "Left" else -1
        a, f, h = I[side + "Arm"], I[side + "ForeArm"], I[side + "Hand"]
        # the shoulder gives a little toward a far reach
        G = s.r.fk(pose); A = S @ G[a].translation
        over = (tgt - A).length / (s.r.L[side + "ForeArm"] + s.r.L[side + "Hand"])
        k = ease((over - 0.78) / 0.35)
        if k > 0:
            sh = I[side + "Shoulder"]; O = S @ G[sh].translation
            q = (A - O).rotation_difference(tgt - O)
            q = Quaternion().slerp(q, min(1.0, math.radians(17) / max(q.angle, 1e-4)) * k)
            s.turn(pose, sh, S, q.to_matrix())
        pole = lat * sg * 0.55 - V((0, 1, 0)) * 0.75 - fwd * 0.35
        res = s.two_bone(pose, S, a, f, h, tgt, pole)
        # half of the hand's roll belongs to the forearm (no candy-wrapper wrist)
        G = s.r.fk(pose)
        cur = (S @ G[h]).to_3x3().normalized(); dq = (R @ cur.transposed()).to_quaternion()
        axis = ((S @ G[h].translation) - (S @ G[f].translation)).normalized()
        tw = 2 * math.atan2(V((dq.x, dq.y, dq.z)).dot(axis), dq.w)
        tw = (tw + math.pi) % (2 * math.pi) - math.pi
        s.turn(pose, f, S, Matrix.Rotation(tw * 0.5, 3, axis))
        s.set_global(pose, h, S, R)
        return res

    def legs(s, pose, take, t, root, S, lat, fwd, turn):
        """Feet planted in the room; round the turn he steps: left, right, left, right (half the turn each)."""
        a, b = TURN[take]
        I = s.r.i
        r0, _ = s.root(take, 0.0); r1, _ = s.root(take, LEN[take])
        rm = s.root(take, (a + b) / 2)[0]
        n = b - a
        order = ("Right", "Left") if take == "CaseOut" else ("Left", "Right")
        for j, side in enumerate(order):
            s1 = (a - 0.02 + 0.24 * n * j, a - 0.02 + 0.24 * n * j + 0.34 * n)
            s2 = (s1[0] + 0.48 * n, s1[1] + 0.48 * n)
            k1 = ease((t - s1[0]) / (s1[1] - s1[0])); k2 = ease((t - s2[0]) / (s2[1] - s2[0]))
            F = [m @ s.feet[side] for m in (r0, rm, r1)]
            p = F[0].translation.lerp(F[1].translation, k1).lerp(F[2].translation, k2)
            q = F[0].to_quaternion().slerp(F[1].to_quaternion(), k1).slerp(F[2].to_quaternion(), k2)
            p = p + V((0, 0.045 * (math.sin(math.pi * k1) if k1 < 1 else 0) + 0.045 * (math.sin(math.pi * k2) if k2 < 1 else 0), 0))
            s.two_bone(pose, S, I[side + "UpLeg"], I[side + "Leg"], I[side + "Foot"], p, root.to_3x3() @ s.knee[side])
            s.set_global(pose, I[side + "Foot"], S, q.to_matrix().normalized())


def evaluate(ob, t):
    f = 1 + t * FPS
    return {fc.data_path[2:-2]: fc.evaluate(f) for fc in curves(ob)}


def bake(repo, name, sol):
    ob = bpy.data.objects["CTL_" + name]
    n = int(round(LEN[name] * FPS))
    frames = []
    for i in range(n + 1):
        frames.append(sol.solve(name, i / FPS, evaluate(ob, i / FPS)))
    return frames


def report(name, fr):
    """What the eye would catch: reach shortfall, contacts, the number of bends, frame-to-frame speed and acceleration of every main joint."""
    out = {"frames": len(fr), "short_cm": round(max(max(f["Right"][0], f["Left"][0]) for f in fr) * 100, 2)}
    out["elbow_max"] = round(max(max(f["Right"][1], f["Left"][1]) for f in fr))
    return out


def export(repo, takes, sol):
    r = sol.r
    d = {"fps": FPS, "bones": r.names, "hips": P + "Hips", "track_path": r.d["track_path"], "spot": list(SPOT), "case_yaw": CASE_YAW, "lid_open": LID_OPEN,
         "rest": flat(sol.rest), "turn": TURN, "takes": {}}
    for name, fr in takes.items():
        rot = []; hips = []; prev = None
        for f in fr:
            row = []
            for k, (q, p) in enumerate(f["pose"]):
                q = q.normalized()
                if prev and q.dot(prev[k]) < 0: q = -q
                row.append(q)
            prev = row
            rot.append([[round(v, 5) for v in (q.x, q.y, q.z, q.w)] for q in row])
            hips.append([round(v, 5) for v in f["pose"][r.i["Hips"]][1]])
        d["takes"][name] = {"length": LEN[name], "rot": rot, "hips": hips, "lid": [round(f["lid"], 5) for f in fr],
                            "gun": [flat(f["root"].inverted() @ f["gun"]) for f in fr], "gun_in_hand": [flat(rigid(f["hand"].to_3x3().normalized(), f["hand"].translation).inverted() @ f["gun"]) for f in fr],
                            "grip": [round(c, 4) for c in (evaluate(bpy.data.objects["CTL_" + name], i / FPS)["r_gun"] for i in range(len(fr)))],
                            "pull": [round(c, 4) for c in (evaluate(bpy.data.objects["CTL_" + name], i / FPS)["l_pull"] for i in range(len(fr)))]}
    json.dump(d, open(os.path.join(repo, "tools/ep2_blender/rich_case_take.json"), "w"), separators=(",", ":"))


def flat(m):
    b = m.to_3x3()
    return [round(b[r][c], 6) for c in range(3) for r in range(3)] + [round(v, 6) for v in m.translation]


# ---- the viewport: Rich, the case and the rifle, keyed so the take can be scrubbed -------------------------------------------------------
def g2b(m):                             # a building-space Godot matrix as a Blender world matrix
    c4 = C.to_4x4()
    return c4 @ m @ c4.inverted()


def stage_scene(repo, rig):
    sc = bpy.data.scenes.get("RichCase")
    if sc: return sc
    sc = bpy.data.scenes.new("RichCase")
    if bpy.context.window: bpy.context.window.scene = sc
    sc.render.fps = FPS
    ex = os.path.join(repo, "src/episode2/extras")

    def imp(path, nm):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ex, path))
        new = [o for o in bpy.data.objects if o not in before]
        e = bpy.data.objects.new(nm, None); sc.collection.objects.link(e)
        for o in new:
            if o.parent is None: o.parent = e
        return e, new
    e, new = imp("folk/rich_armory2.glb", "Rich")
    arm = next(o for o in new if o.type == "ARMATURE"); arm.name = "RichArmature"
    arm.animation_data_clear()
    for o in new:
        if o.name.startswith("Icosphere"): o.hide_viewport = True
    e, new = imp("armory/sharps_scoped.glb", "Sharps")
    for o in new:
        if o.parent == e: o.location = (0, -0.11 * -1 * -1, 0.062)               # model -> grip frame: +GUN_GRIP offset, see POSE.make_rifle
    glass = bpy.data.materials.new("CaseGlass"); glass.diffuse_color = (0.6, 0.85, 0.95, 0.22)
    felt = bpy.data.materials.new("CaseFelt"); felt.diffuse_color = (0.12, 0.3, 0.17, 1)
    wood = bpy.data.materials.new("CaseWood"); wood.diffuse_color = (0.3, 0.13, 0.06, 1)

    def box(nm, size, at, mat, parent=None):
        me = bpy.data.meshes.new(nm); x, y, z = (v / 2 for v in (size[0], size[2], size[1]))
        vs = [(i * x, j * y, k * z) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
        me.from_pydata(vs, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
        o = bpy.data.objects.new(nm, me); me.materials.append(mat); sc.collection.objects.link(o)
        o.location = (at[0], -at[2], at[1])
        if parent: o.parent = parent; o.location = o.location - parent.location
        return o
    box("CaseBody", (0.5, 0.905, 1.7), (2.6, 0.4525, -5.2), wood); box("CaseFeltTop", (0.48, 0.02, 1.68), (2.6, 0.912, -5.2), felt)
    box("CaseNear", (0.012, 0.181, 1.7), (2.356, 0.9955, -5.2), glass)
    box("Counter", (0.5, 0.95, 0.9), (1.55, 0.475, -5.2), wood)
    h = bpy.data.objects.new("LidHinge", None); sc.collection.objects.link(h); h.location = (rig.hinge.x, -rig.hinge.z, rig.hinge.y)
    box("Lid", (0.5, 0.014, 1.7), (2.6, 1.093, -5.2), glass, h); box("LidPull", (0.012, 0.012, 0.16), (2.36, 1.105, -5.45), wood, h)
    return sc


def key_viewport(rig, frames, start):
    arm = bpy.data.objects["RichArmature"]; gun = bpy.data.objects["Sharps"]; lid = bpy.data.objects["LidHinge"]
    c4 = C.to_4x4()
    inv = arm.matrix_world.inverted()
    restB = {pb.name: arm.matrix_world @ pb.bone.matrix_local for pb in arm.pose.bones}
    byname = {n.replace("mixamorig_", "mixamorig:"): k for k, n in enumerate(rig.names)}
    for j, f in enumerate(frames):
        fr = start + j
        want = {}
        for pb in arm.pose.bones:
            k = byname.get(pb.name)
            if k is None: continue
            delta = f["S"] @ f["G"][k] @ rig.restG[k].inverted()                   # rest skeleton -> posed, building space
            want[pb.name] = inv @ (c4 @ delta @ c4.inverted()) @ restB[pb.name]
        for pb in arm.pose.bones:
            if pb.name not in want: continue
            m = want[pb.name]; b = pb.bone
            if pb.parent and pb.parent.name in want:
                loc = (want[pb.parent.name] @ (b.parent.matrix_local.inverted() @ b.matrix_local)).inverted() @ m
            else:
                loc = b.matrix_local.inverted() @ m
            pb.rotation_mode = "QUATERNION"
            pb.location, pb.rotation_quaternion, _ = loc.decompose()
            pb.keyframe_insert("rotation_quaternion", frame=fr)
            if pb.parent is None or pb.name.endswith("Hips"): pb.keyframe_insert("location", frame=fr)
        gun.rotation_mode = "QUATERNION"
        m = g2b(f["gun"]); gun.location, gun.rotation_quaternion, _ = m.decompose()
        gun.keyframe_insert("location", frame=fr); gun.keyframe_insert("rotation_quaternion", frame=fr)
        lid.rotation_euler = (0, f["lid"], 0); lid.keyframe_insert("rotation_euler", frame=fr)


def run(repo, block=True, view=True, only=None):
    rig = Rig(repo); sc = stage_scene(repo, rig) if view else bpy.context.scene
    if view and bpy.context.window: bpy.context.window.scene = sc
    sol = Solver(rig); takes = {}
    start = 1
    for name in ("CaseOut", "CaseBack"):
        if block or bpy.data.objects.get("CTL_" + name) is None: block_controls(name)
        takes[name] = bake(repo, name, sol)
        if view: key_viewport(rig, takes[name], start)
        print("RICH_CASE", name, report(name, takes[name]), "viewport frames", start, start + len(takes[name]) - 1)
        start += len(takes[name])
    sc.frame_start = 1; sc.frame_end = start - 1
    export(repo, takes, sol)
    return sol, takes


if __name__ == "__main__" and "--" in sys.argv:
    a = sys.argv[sys.argv.index("--") + 1:]
    repo = os.path.abspath(a[a.index("--repo") + 1]) if "--repo" in a else os.getcwd()
    run(repo, view="--save" in a)
    if "--save" in a: bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a[a.index("--save") + 1]))
