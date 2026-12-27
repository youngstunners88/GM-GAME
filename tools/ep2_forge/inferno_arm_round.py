#!/usr/bin/env python3
"""The back of Inferno's left upper arm is round: the thin ridge that ran down it from his shoulder to his elbow is melted into the arm.

The model had a fin there, two skins back to back and 5 to 8 cm deep, beside a hollow. While he carries his rifle upright it stood out
behind his arm like a sheet. Seen along the arm, every point of the back is moved in or out to the mean distance of the skin round it,
so the fin fills the hollow and the arm keeps its bulk. Its weights are evened out; the few triangles whose fur would be
squeezed or pulled are laid flat on his fur patch, and inferno_shoulder_cap.npz follows the vertices it names.
For a re-exported model this runs last, after inferno_neck_skin.py. On its own result it changes nothing.

  python3 tools/ep2_forge/inferno_arm_round.py [glb] --check     # the gate (EP2_ARM_ROUND)
  python3 tools/ep2_forge/inferno_arm_round.py [glb]             # rewrite in place
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "ep2_lips"))
from glb import Glb  # noqa: E402
import inferno_hidden_fur as fur  # noqa: E402
from fix_inferno_shoulder_m2 import CAP  # noqa: E402
from inferno_neck_skin import GLB, Skin, lay, ramp  # noqa: E402

# native metres; angles in degrees round the arm: 0 straight out to his left, 90 straight back
MIDDLE = np.array([(1.40, 0.46, -0.05), (1.52, 0.41, -0.01), (1.60, 0.375, 0.0), (1.70, 0.37, 0.02), (1.80, 0.32, 0.02), (1.90, 0.27, 0.02)])  # height, x, z
CREASE = np.array([(1.30, 0.30), (1.45, 0.255), (1.52, 0.255), (1.60, 0.285), (1.65, 0.29), (1.70, 0.29), (1.75, 0.255), (1.80, 0.215), (1.85, 0.19), (1.97, 0.17)])  # height, x: where the arm meets his back
ROUND = (-30.0, 15.0, 105.0, 140.0)     # moved from, wholly from, wholly to, moved to
ALONG = (1.40, 1.52, 1.79, 1.88)        # the same up the arm: elbow to shoulder
REACH = 0.30                            # skin further than this from the middle is not his arm
STEP, RISE = 2.0, 0.01                  # the distances are measured every so many degrees and metres
WIDE, TALL = 11.0, 3.0                  # and averaged over this many steps (Gaussian)
RELAX = 40                              # rounds of Taubin smoothing over the moved skin
SQUEEZED = 2.0                          # a moved triangle whose fur is this many times too dense, or denser one way than the other, is laid afresh
EVEN = 3                                # rounds in which the moved skin's weights are evened out
POSE = "inferno_walk_pose.json"         # six moments of his walk: tools/ep2_forge/inferno_walk_arm_shot.tscn -- dump=<file>
EYE, AT = np.array([2.2, 1.7, 1.0]), np.array([0.35, 1.75, -0.1])     # the camera at his front left, metres in his own frame
OUTLINE = (1.75, 2.12)                  # --check: heights of his arm in that picture, metres
SPAN = 0.15                             # a notch is this long at most: a longer one is the bend of his elbow
LEDGE = 0.012                           # --check: the deepest notch its outline may have (m)
QUAD = "inferno_reach_pose.json"        # his joints on the quad
BULK = (0.90, 1.05)                     # --check: the arm's girth on the quad against GIRTH
GIRTH = 1.193                           # metres round his upper arm there, as it was with the fin


def welded(s):
    """For every vertex the number of its place, and the pairs of places an edge joins."""
    _, at = np.unique(np.round(s.pos.astype(float), 5), axis=0, return_inverse=True)
    at = at.ravel()
    e = np.concatenate([s.tri[:, [0, 1]], s.tri[:, [1, 2]], s.tri[:, [2, 0]]])
    e = np.unique(np.sort(at[e], 1), axis=0)
    e = e[e[:, 0] != e[:, 1]]
    return at, np.concatenate([e, e[:, ::-1]])


def body_piece(at, e):
    """Which places belong to his body's own skin: the largest piece of the mesh. Gloves and gear are pieces of their own."""
    c = np.arange(at.max() + 1)
    while True:
        d = c.copy()
        np.minimum.at(d, e[:, 0], c[e[:, 1]])
        d = d[d]
        if (d == c).all():
            return c == np.bincount(c).argmax()
        c = d


def middle(y):
    return np.stack([np.interp(y, MIDDLE[:, 0], MIDDLE[:, k]) for k in (1, 2)], -1)


def crease(y):
    return np.interp(y, CREASE[:, 0], CREASE[:, 1])


def distances(s):
    """How far his skin lies from the arm's middle: rows by height, columns by angle (the outermost skin counts)."""
    c = s.pos[s.tri].mean(1)
    arm = (c[:, 0] > crease(c[:, 1]) - 0.03) & (c[:, 1] > 1.3) & (c[:, 1] < 2.0) & ~s.scarf[s.tri].all(1)
    tri = s.pos[s.tri[arm]].astype(float)
    heights, angles = np.arange(1.38, 1.94, RISE), np.radians(np.arange(-90.0, 270.0, STEP))
    out = np.full((len(heights), len(angles)), np.nan)
    for i, y in enumerate(heights):
        h = tri[:, :, 1] - y
        cut = (h.min(1) < 0.0) & (h.max(1) > 0.0)
        q, h = tri[cut], h[cut]
        ends = [[q[t, a] + (q[t, b] - q[t, a]) * h[t, a] / (h[t, a] - h[t, b]) for a, b in ((0, 1), (1, 2), (2, 0)) if h[t, a] * h[t, b] < 0.0] for t in range(len(q))]
        ends = np.array([e for e in ends if len(e) == 2])[:, :, [0, 2]] - middle(y)
        a, b = ends[:, 0], ends[:, 1] - ends[:, 0]
        for k, t in enumerate(angles):
            d = np.array([np.cos(t), -np.sin(t)])
            det = b[:, 0] * d[1] - b[:, 1] * d[0]
            det = np.where(np.abs(det) < 1e-12, 1e-12, det)
            r = (b[:, 0] * a[:, 1] - b[:, 1] * a[:, 0]) / det
            u = (d[0] * a[:, 1] - d[1] * a[:, 0]) / det
            hit = (u >= 0.0) & (u <= 1.0) & (r > 0.0) & (r < 0.35)
            if hit.any():
                out[i, k] = r[hit].max()
    return heights, out


def blur(a, sigma, axis):
    """Gaussian mean along one axis; places without skin do not count."""
    k = int(3 * sigma) + 1
    g = np.exp(-np.arange(-k, k + 1) ** 2 / (2.0 * sigma ** 2))
    seen = np.isfinite(a)

    def run(v):
        return np.apply_along_axis(lambda q: np.convolve(np.pad(q, k, mode="edge"), g, "valid"), axis, v)
    return run(np.where(seen, a, 0.0)) / np.maximum(run(seen.astype(float)), 1e-9)


def rounded(s):
    """The new place of every vertex, and how far each belongs to the back of his arm (0 to 1)."""
    p = s.pos.astype(float)
    heights, r = distances(s)
    goal = np.sqrt(blur(blur(r ** 2, WIDE, 1), TALL, 0))
    c = middle(p[:, 1])
    d = p[:, [0, 2]] - c
    far = np.linalg.norm(d, axis=1)
    angle = np.degrees(np.arctan2(-d[:, 1], d[:, 0]))
    m = ramp(angle, *ROUND[:2]) * (1.0 - ramp(angle, *ROUND[2:])) * ramp(p[:, 1], *ALONG[:2]) * (1.0 - ramp(p[:, 1], *ALONG[2:]))
    at, e = welded(s)
    m = m * (p[:, 0] > crease(p[:, 1])) * (far < REACH) * body_piece(at, e)[at]
    x = np.clip((angle + 90.0) / STEP, 0.0, goal.shape[1] - 1.001)
    y = np.clip((p[:, 1] - heights[0]) / RISE, 0.0, len(heights) - 1.001)
    i, j = x.astype(int), y.astype(int)
    u, v = x - i, y - j
    want = (goal[j, i] * (1 - u) + goal[j, i + 1] * u) * (1 - v) + (goal[j + 1, i] * (1 - u) + goal[j + 1, i + 1] * u) * v
    p[:, [0, 2]] = c + d * (1.0 + (want / np.maximum(far, 1e-6) - 1.0) * m)[:, None]
    q, k = np.zeros((at.max() + 1, 3)), np.zeros(at.max() + 1)
    q[at], k[at] = p, m
    count = np.maximum(np.bincount(e[:, 0], minlength=len(q)), 1)[:, None]
    for _ in range(RELAX):
        for f in (0.55, -0.35):
            mean = np.zeros_like(q)
            np.add.at(mean, e[:, 0], q[e[:, 1]])
            q += f * k[:, None] * (mean / count - q)
    return np.where(m[:, None] > 0.0, q[at], s.pos), m


def even_weights(s, m):
    """The moved skin takes the mean of its neighbours' weights, so no single edge of it is pulled between his back and his arm."""
    at, e = welded(s)
    w, k = np.zeros((at.max() + 1, s.wgt.shape[1])), np.zeros(at.max() + 1)
    w[at], k[at] = s.wgt, m
    count = np.maximum(np.bincount(e[:, 0], minlength=len(w)), 1)[:, None]
    for _ in range(EVEN):
        mean = np.zeros_like(w)
        np.add.at(mean, e[:, 0], w[e[:, 1]])
        w += 0.5 * k[:, None] * (mean / count - w)
    w = w[at]
    w[np.argsort(np.argsort(-w, 1), 1) >= 4] = 0.0
    return np.where(m[:, None] > 0.0, w / w.sum(1, keepdims=True), s.wgt)


def normals(s, new, m, old):
    """Normals of the moved skin: the mean of the triangles at each place, all facing out of the arm."""
    at, _ = welded(s)
    t = new[s.tri]
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    c = t.mean(1)
    out = c[:, [0, 2]] - middle(c[:, 1])
    n[(n[:, [0, 2]] * out).sum(1) < 0.0] *= -1.0
    total = np.zeros((at.max() + 1, 3))
    for k in range(3):
        np.add.at(total, at[s.tri[:, k]], n)
    n = total[at]
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    n = old * (1.0 - m[:, None]) + n * m[:, None]
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def store(s, new, m):
    g = s.g
    old = np.concatenate([g.read_float(p["attributes"]["NORMAL"]) for p in s.prims]).astype(float)
    turned = normals(s, new, m, old)
    for k, p in enumerate(s.prims):
        a, part = p["attributes"], slice(s.start[k], s.start[k + 1])
        rows = m[part] > 0.0
        if not rows.any():
            continue
        for key, value in (("POSITION", new), ("NORMAL", turned)):
            acc = g.j["accessors"][a[key]]
            v = g.read(a[key])
            fresh = value[part][rows]
            v[rows] = fresh if v.dtype == np.float32 else np.round(fresh * np.iinfo(v.dtype).max)
            a[key] = g.add(v, acc["type"], 34962, acc.get("normalized", False), key == "POSITION")


def lay_squeezed(g, new, m):
    """Fresh fur on the moved triangles of the painted-back surface where the move has squeezed or pulled it."""
    prim, pic, tri, pos, *_ = fur.look(g)
    at = {tuple(q) for q in np.round(new[m > 0.0] * 1e5).astype(int).tolist()}
    here = np.array([[tuple(q) in at for q in t] for t in np.round(pos * 1e5).astype(int).tolist()]).all(1)
    uv = g.read_float(prim["attributes"]["TEXCOORD_0"]).astype(float)[tri] * (pic.shape[1], pic.shape[0])
    e = pos[:, 1:] - pos[:, :1]
    long = np.maximum(np.linalg.norm(e[:, 0], axis=1), 1e-9)
    along = (e[:, 0] * e[:, 1]).sum(1) / long
    high = np.maximum(np.linalg.norm(np.cross(e[:, 0], e[:, 1]), axis=1) / long, 1e-9)
    du, dv = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    pull = np.linalg.svd(np.stack([du / long[:, None], (dv - du * (along / long)[:, None]) / high[:, None]], 2), compute_uv=False)
    rows = here & ((pull[:, 0] > SQUEEZED * fur.DENSITY) | (pull[:, 0] > SQUEEZED * pull[:, 1]))
    if rows.any():
        lay(g, prim, pic, tri, pos, rows)
    return int(rows.sum())


def move_cap(old, new):
    """The shoulder gate's list names vertices by place (0.1 mm): it follows them."""
    a, b = (np.round(p / 1e-4).astype(int) for p in (old, new))
    moved = {tuple(p): tuple(q) for p, q in zip(a.tolist(), b.tolist())}
    with np.load(CAP) as f:
        data = {k: f[k] for k in f.files}
    data["at"] = np.array([moved.get(tuple(p), tuple(p)) for p in data["at"].tolist()], data["at"].dtype)
    np.savez_compressed(CAP, **data)


def posed(s, pose):
    """His skin with the joints of `pose` ({name: 3 x 4 rows}), metres in his own frame."""
    move = np.array([np.vstack([np.array(pose[n]).reshape(3, 4), (0, 0, 0, 1)]) for n in s.names]) @ np.linalg.inv(s.bind)
    return np.einsum("vk,kij,vj->vi", s.wgt / s.wgt.sum(1, keepdims=True), move[:, :3], np.c_[s.pos, np.ones(len(s.pos))])


def ledge(s, pose):
    """Depth (m) of the deepest notch in the back outline of his arm, seen from his front left."""
    p = posed(s, pose)
    f = (AT - EYE) / np.linalg.norm(AT - EYE)
    side = np.cross(f, (0.0, 1.0, 0.0))
    side /= np.linalg.norm(side)
    q = p - EYE
    z = q @ f
    away = np.linalg.norm(AT - EYE)
    x, y = q @ side / z * away, q @ np.cross(side, f) / z * away
    e = np.concatenate([s.tri[:, [0, 1]], s.tri[:, [1, 2]], s.tri[:, [2, 0]]])
    e = e[(p[e][:, :, 0] > 0.0).all(1) & (z[e] > 0.05).all(1)]
    rows = np.arange(OUTLINE[0], OUTLINE[1], 0.005) - AT[1]
    edge = []
    for h in rows:
        a, b = y[e[:, 0]] - h, y[e[:, 1]] - h
        c = a * b < 0.0
        edge.append((x[e[c, 0]] + (x[e[c, 1]] - x[e[c, 0]]) * a[c] / (a[c] - b[c])).max())
    edge = np.array(edge)
    i, j, k = np.arange(len(rows))[:, None, None], np.arange(len(rows))[None, :, None], np.arange(len(rows))[None, None, :]
    span = np.where((i < k) & (k < j) & (j - i <= SPAN / 0.005), edge[i] + (edge[j] - edge[i]) * (k - i) / np.maximum(j - i, 1), -np.inf)
    return float((span.max((0, 1)) - edge)[1:-1].max())


def girth(s, pose):
    """The way round his upper arm (m) on the quad, halfway from shoulder to elbow: the hull of the skin there."""
    p = posed(s, pose)
    top, elbow = (np.array(pose[n]).reshape(3, 4)[:, 3] for n in ("LeftArm", "LeftForeArm"))
    f = (elbow - top) / np.linalg.norm(elbow - top)
    c = s.pos[s.tri].mean(1)
    arm = (c[:, 0] > crease(c[:, 1]) + 0.02) & (c[:, 1] > 1.45) & (c[:, 1] < 1.9) & ~s.scarf[s.tri].all(1)
    e = np.concatenate([s.tri[arm][:, [0, 1]], s.tri[arm][:, [1, 2]], s.tri[arm][:, [2, 0]]])
    h = (p - (top + elbow) * 0.5) @ f
    e = e[h[e[:, 0]] * h[e[:, 1]] < 0.0]
    k = (h[e[:, 0]] / (h[e[:, 0]] - h[e[:, 1]]))[:, None]
    cut = p[e[:, 0]] + (p[e[:, 1]] - p[e[:, 0]]) * k
    u = np.cross(f, (0.0, 1.0, 0.0))
    u /= np.linalg.norm(u)
    t = np.radians(np.arange(0.0, 360.0, 2.0))
    return float(((cut @ np.stack([u, np.cross(u, f)], 1)) @ np.stack([np.cos(t), np.sin(t)])).max(0).sum() * np.radians(2.0))


def poses(name):
    with open(os.path.join(HERE, name)) as f:
        return json.load(f)


def check(s):
    deep = max(ledge(s, p) for p in poses(POSE))
    ok = deep <= LEDGE
    print("[%s] no sheet stands behind his left arm while he walks (deepest notch in its outline %.1f cm, %.1f allowed)" % ("PASS" if ok else "FAIL", deep * 100.0, LEDGE * 100.0))
    size = girth(s, poses(QUAD))
    full = BULK[0] <= size / GIRTH <= BULK[1]
    print("[%s] his arm keeps its bulk on the quad (%.0f cm round, it was %.0f)" % ("PASS" if full else "FAIL", size * 100.0, GIRTH * 100.0))
    bad = (not ok) + (not full)
    print("EP2_ARM_ROUND: 2 checks, %d FAIL" % bad)
    return 1 if bad else 0


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else GLB
    s = Skin(Glb(path))
    if "--check" in sys.argv:
        return check(s)
    if max(ledge(s, p) for p in poses(POSE)) <= LEDGE:
        print("his arm is round already")
        return check(s)
    new, m = rounded(s)
    new = new.astype(np.float32)
    s.store(even_weights(s, m), np.nonzero(m > 0.0)[0])
    store(s, new, m)
    fresh = lay_squeezed(s.g, new, m)
    move_cap(s.pos, new)
    s.g.save(path)
    print("%d vertices of his arm moved, %.1f cm at most, %d triangles laid on fur afresh" % ((m > 0.0).sum(), np.linalg.norm(new - s.pos, axis=1).max() * 100.0, fresh))
    return check(Skin(Glb(path)))


if __name__ == "__main__":
    sys.exit(main())
