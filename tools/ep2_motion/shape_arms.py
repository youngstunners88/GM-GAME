"""Give a rigged woman's bare arms a real shape: a slim upper arm, an elbow that bends at the elbow, a forearm that narrows to the wrist.

Usage: shape_arms.py [--check] [--out DIR] a.glb ...
The hair beside her face is tied to her head as well. Edits the mesh and the skin weights inside the GLB; clips, textures and the skeleton are untouched. A model that already fits is left alone.
--check prints each arm's radius along its length and where its elbow bends, and fails when either is out of bounds."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ep2_lips"))
from face_view import bind_worlds, surfaces  # noqa: E402
from glb import Glb  # noqa: E402
from mouth import Sheet, split_edges  # noqa: E402

UP = ([0.0, .15, .35, .6, .85, 1.0], [.0290, .0275, .0252, .0225, .0203, .0194])       # radius / height, shoulder to elbow
FORE = ([0.0, .25, .5, .75, 1.0], [.0194, .0200, .0184, .0152, .0127])                 # elbow to wrist
ELBOW, WRIST = .17, .10                         # half width of each joint's bend, in lengths of its own bone
LONGEST = .016                                  # of her height: an arm's edges are split until they are shorter, so a bend is round
THICK, OFF_JOINT = 1.22, .12                    # --check: radius over the profile, elbow bend's middle from the joint (forearm lengths)
JOINTS = ["shoulder", "arm", "forearm", "hand"]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Arm:
    def __init__(self, bind, side, tall):
        self.ids = [bind[side + n][0] for n in JOINTS]
        self.a, self.e, self.h = (bind[side + n][1][:3, 3] for n in JOINTS[1:])
        self.lu, self.lf = np.linalg.norm(self.e - self.a), np.linalg.norm(self.h - self.e)
        self.du, self.df = (self.e - self.a) / self.lu, (self.h - self.e) / self.lf
        self.tall = tall

    def along(self, p):
        """0 at the shoulder, 1 at the elbow, 2 at the wrist, past 2 in the hand; and the point of the bone line beside `p`."""
        s, t = (p - self.a) @ self.du / self.lu, (p - self.e) @ self.df / self.lf
        fore = (s > 1) & (t > 0) | (t > .5)
        k = np.where(fore, 1 + np.maximum(t, 0), np.minimum(s, 1))
        axis = np.where(fore[:, None], self.e + np.outer(np.maximum(t, 0) * self.lf, self.df), self.a + np.outer(np.minimum(s, 1) * self.lu, self.du))
        return k, axis

    def target(self, k):
        return np.where(k < 1, np.interp(k, *UP), np.interp(k - 1, *FORE)) * self.tall


def dense(sheet, bones):
    m = np.zeros((sheet.count, bones))
    for c in range(4):
        m[np.arange(sheet.old), sheet.joints[:, c]] += sheet.w[:, c]
    for v, d in sheet.dense.items():
        m[v] = 0
        for j, w in d.items():
            m[v, j] = w
    return m


def samples(sheets, bones, n=60000):
    rng = np.random.default_rng(1)
    pts, wts = [], []
    for s in sheets:
        p, w = s.positions(), dense(s, bones)
        t = s.tri
        area = np.linalg.norm(np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), axis=1)
        c = t[rng.choice(len(t), n, p=area / area.sum())]
        r = rng.random((n, 2))
        r = np.where(r.sum(1, keepdims=True) > 1, 1 - r, r)
        b = np.stack([1 - r.sum(1), r[:, 0], r[:, 1]], 1)[:, :, None]
        pts.append((p[c] * b).sum(1))
        wts.append((w[c] * b).sum(1))
    return np.concatenate(pts), np.concatenate(wts)


def profile(arm, pts, wts, ks):
    """[(radius, middle of the section from the bone line)] at each of `ks`."""
    on = wts[:, arm.ids[1:]].sum(1) > .4
    k, axis = arm.along(pts)
    rows = []
    for at in ks:
        m = on & (np.abs(k - at) < .05)
        q = pts[m] - axis[m]
        if len(q) < 12:
            rows.append(rows[-1] if rows else (arm.target(np.array([at]))[0], np.zeros(3)))
            continue
        mid = (q.max(0) + q.min(0)) / 2
        rows.append((np.percentile(np.linalg.norm(q - mid, axis=1), 60), mid))
    return rows


def elbow_at(arm, pts, wts):
    """Where the forearm takes over from the upper arm, in forearm lengths past the joint."""
    k, _ = arm.along(pts)
    f = wts[:, arm.ids[2]] / np.maximum(wts[:, arm.ids[1:]].sum(1), 1e-6)
    m = (wts[:, arm.ids[1:]].sum(1) > .6) & (f > .3) & (f < .7) & (k > .3) & (k < 1.7)
    return float(np.median(k[m]) - 1) if m.any() else 0.0


KS = np.array([.35, .5, .65, .8, 1.0, 1.2, 1.4, 1.6, 1.8, 2.0])


def report(name, arms, pts, wts):
    ok = True
    for side, arm in arms.items():
        over = [r / arm.target(np.array([k]))[0] for (r, _), k in zip(profile(arm, pts, wts, KS), KS)]
        bend = elbow_at(arm, pts, wts)
        good = np.mean(over) < THICK and max(over) < THICK * 1.25 and abs(bend) < OFF_JOINT
        ok &= bool(good)
        print("%-26s %-5s %s  thickness %.2f (most %.2f)  elbow bends %+.2f from the joint" % (name, side, "ok  " if good else "FAIL", np.mean(over), max(over), bend))
    return ok


def load(path):
    g = Glb(path)
    bind = bind_worlds(g, 0)
    sheets = [Sheet(g, p) for m in g.j["meshes"] if m.get("name") != "MouthInside" for p in m["primitives"] if "JOINTS_0" in p["attributes"]]
    up = bind["head_end"][1][:3, 3] - bind["hips"][1][:3, 3]
    tall = np.ptp(np.concatenate([s.positions() for s in sheets]) @ (up / np.linalg.norm(up)))
    return g, bind, sheets, {s: Arm(bind, s, tall) for s in ("left", "right")}


def refine(sheet, arm, bones):
    """Split the arm's long edges; a new point keeps its ends' distance from the bone, so the arm grows rounder, not flatter."""
    for _ in range(3):
        p, w = sheet.positions(), dense(sheet, bones)
        k, axis = arm.along(p)
        on = (w[:, arm.ids[1:]].sum(1) > .5) & (k > .1) & (k < 2.05)
        mark = {}
        for t in sheet.tri[on[sheet.tri].all(1)]:
            for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
                key = (min(a, b), max(a, b))
                if key in mark or np.linalg.norm(p[a] - p[b]) < LONGEST * arm.tall:
                    continue
                v = mark[key] = sheet.blend(*key, .5)
                q = np.asarray(sheet.extra["POSITION"][v - sheet.old])
                _, c = arm.along(q[None])
                out = q - c[0]
                size = np.linalg.norm(out)
                want = (np.linalg.norm(p[a] - axis[a]) + np.linalg.norm(p[b] - axis[b])) / 2
                if size > want * .6:
                    sheet.extra["POSITION"][v - sheet.old] = c[0] + out / size * want
        if not mark:
            return
        sheet.tri = np.array(split_edges(sheet.tri.tolist(), mark), np.int64)


def write(sheet, pos, w):
    g, att = sheet.g, sheet.prim["attributes"]
    order = np.argsort(-w, 1)[:, :4]
    top = np.take_along_axis(w, order, 1)
    top /= top.sum(1, keepdims=True)
    for k, old in list(att.items()):
        acc, raw = g.j["accessors"][old], g.read(old)
        if k == "POSITION":
            att[k] = g.add(pos.astype(np.float32), "VEC3", 34962, bounds=True)
        elif k == "JOINTS_0":
            att[k] = g.add(order.astype(raw.dtype), "VEC4", 34962)
        elif k == "WEIGHTS_0":
            if acc.get("normalized"):
                full = np.iinfo(raw.dtype).max
                whole = np.round(top * full).astype(np.int64)
                whole[:, 0] += full - whole.sum(1)
                att[k] = g.add(whole.astype(raw.dtype), "VEC4", 34962, True)
            else:
                att[k] = g.add(top.astype(np.float32), "VEC4", 34962)
        elif sheet.count > sheet.old:
            add = np.array(sheet.extra[k]).reshape(len(sheet.extra[k]), -1)
            if acc.get("normalized"):
                add = np.round(add * np.iinfo(raw.dtype).max)
            att[k] = g.add(np.concatenate([raw, add.astype(raw.dtype)]), acc["type"], 34962, acc.get("normalized", False))
    n = sheet.count
    sheet.prim["indices"] = g.add(sheet.tri.reshape(-1, 1).astype(np.uint16 if n < 65535 else np.uint32), "SCALAR", 34963)


def tall_of(arms):
    return arms["left"].tall


def head_to_hair(p, w, bind, tall):
    """Everything beside her face turns with her head: a lock tied to the chest up there is drawn across the mouth when she looks round."""
    slot, frame = bind["head"]
    up = bind["head_end"][1][:3, 3] - frame[:3, 3]
    high = (p - frame[:3, 3]) @ (up / np.linalg.norm(up)) / tall
    grip = smooth(-.012, .022, high)
    body = [i for n, (i, _) in bind.items() if n not in ("head", "head_end", "headfront", "lipjaw", "liptop", "lipleft", "lipright")]
    moved = w[:, body].sum(1) * grip
    w[:, body] *= (1 - grip)[:, None]
    w[:, slot] += moved


def shape(path, out=None):
    g, bind, sheets, arms = load(path)
    bones = len(bind)
    pts, wts = samples(sheets, bones)
    ks = np.linspace(0, 2, 21)
    now = {}
    for side, arm in arms.items():
        rows = profile(arm, pts, wts, ks)
        r, mid = np.array([x[0] for x in rows]), np.array([x[1] for x in rows])
        blur = np.array([.25, .5, .25])
        r = np.convolve(np.pad(r, 1, "edge"), blur, "valid")
        mid = np.stack([np.convolve(np.pad(mid[:, i], 1, "edge"), blur, "valid") for i in range(3)], 1)
        now[side] = r, mid
        for s in sheets:
            refine(s, arm, bones)
    for s in sheets:
        p, w = s.positions(), dense(s, bones)
        for side, arm in arms.items():
            k, axis = arm.along(p)
            own = w[:, arm.ids[1:]].sum(1)
            r, mid = now[side]
            full = smooth(-.12, .26, k) * smooth(.3, .6, own)                    # her shoulder and its strap stay as they are
            hand = smooth(2.0, 2.35, k)
            kk = np.minimum(k, 2.0)
            c = np.stack([np.interp(kk, ks, mid[:, i]) for i in range(3)], 1)
            size = np.minimum(1.0, arm.target(kk) / np.interp(kk, ks, r))
            size = 1 + (size - 1) * full * (1 - hand)
            shift = (full * (1 - hand))[:, None] * c                             # ...and the arm lies along its bones
            q = p - axis - c
            d = np.where((k < 1)[:, None], arm.du, arm.df)
            lengthways = np.sum(q * d, 1)[:, None] * d
            p = np.where((own > .3)[:, None], axis + c - shift + lengthways + (q - lengthways) * size[:, None], p)
            fore, palm = smooth(1 - ELBOW, 1 + ELBOW, k), smooth(2 - WRIST, 2 + WRIST, k)
            keep = np.maximum(own, smooth(.45, .8, k) * (own > .5))               # past the shoulder the arm belongs to the arm alone
            rest = np.where(own < 1, (1 - keep) / np.maximum(1 - own, 1e-6), 0)
            others = np.ones(bones, bool)
            others[arm.ids[1:]] = False
            touched = own > .02
            w[np.ix_(touched, others)] *= rest[touched][:, None]
            for i, share in zip(arm.ids[1:], (1 - fore, fore * (1 - palm), palm)):
                w[touched, i] = (keep * share)[touched]
        head_to_hair(p, w, bind, tall_of(arms))
        write(s, p, w)
    to = os.path.join(out, os.path.basename(path)) if out else path
    before = os.path.getsize(path)
    g.save(to)
    print("%s %+d KB" % (os.path.basename(to), (os.path.getsize(to) - before) // 1024))
    return to


if __name__ == "__main__":
    args = sys.argv[1:]
    check = "--check" in args
    args = [a for a in args if a != "--check"]
    out = None
    if args[:1] == ["--out"]:
        out, args = args[1], args[2:]
        os.makedirs(out, exist_ok=True)
    fine = True
    for path in args:
        for to in ([path] if check else [path, None]):
            g, bind, sheets, arms = load(to or shaped)
            good = report(os.path.basename(path), arms, *samples(sheets, len(bind)))
            if check or to is None:
                fine &= good
            elif good:
                print("already fits, left alone")
                break
            else:
                shaped = shape(path, out)
    sys.exit(0 if fine else 1)
