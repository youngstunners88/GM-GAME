"""Give a rigged character a mouth that opens: four lip bones under the head, a cut along the lip line, and an inside.

Usage: mouth.py [--out DIR] [name ...]   (no name = the whole cast; without --out the GLBs are edited in place)
A model that already has a working mouth is refused: start again from the version in git. Lip bones that carry no skin (a rebuild of the
mesh dropped it) are taken out first and the mouth is cut anew."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cast import CAST  # noqa: E402
from face_view import head_frame, key, surfaces  # noqa: E402
from glb import Glb  # noqa: E402

BONES = ["LipJaw", "LipTop", "LipLeft", "LipRight"]
SKIN_ROW, ROOF, BACK, FLOOR = (.3, .09, .08), (.18, .045, .045), (.035, .01, .01), (.44, .15, .15)
TOOTH_ROOT, TOOTH_EDGE = (.42, .33, .26), (.74, .68, .56)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Face:
    """The lip line and the weight fields, in head units: x along the mouth, y up, z out of the face."""

    def __init__(self, g, spec):
        self.head, self.sx, self.su, self.sf = head_frame(g, spec.get("turn", 0.0))
        pts = np.concatenate([g.read(p["attributes"]["POSITION"]) for p in surfaces(g)])
        self.tall = np.ptp(pts @ self.su)
        cx, cy = spec["centre"]
        lip = np.array([(cx + (fx - .5) * spec["span"], cy + (.5 - fy) * spec["span"]) for fx, fy in spec["lip"]]) * self.tall
        self.lx, self.ly = lip[:, 0], lip[:, 1]
        self.hw = (self.lx[-1] - self.lx[0]) / 2
        self.xc = (self.lx[-1] + self.lx[0]) / 2
        self.unit = self.hw * spec.get("unit", 1.0)
        self.held_x = (cx + (spec["held"] - .5) * spec["span"]) * self.tall if "held" in spec else None
        self.held_up = spec.get("held_up", .8)
        self._depth(g)

    def local(self, pos):
        d = np.asarray(pos, np.float64) - self.head
        return np.stack([d @ self.sx, d @ self.su, d @ self.sf], 1)

    def world(self, q):
        return self.head + np.outer(q[:, 0], self.sx) + np.outer(q[:, 1], self.su) + np.outer(q[:, 2], self.sf)

    def line(self, x):
        return np.interp(x, self.lx, self.ly)

    def _depth(self, g):
        """The face's own surface along the lip line, z(x): the outermost skin, with anything held in the lips left out."""
        tris = []
        for p in surfaces(g):
            q = self.local(g.read(p["attributes"]["POSITION"]))
            tris.append(q[g.read(p["indices"]).reshape(-1, 3).astype(np.int64)])
        t = np.concatenate(tris)
        near = (t[:, :, 0].max(1) > self.lx[0]) & (t[:, :, 0].min(1) < self.lx[-1]) & (np.abs(t[:, :, 1].mean(1) - self.ly.mean()) < self.hw * 2)
        t = t[near]
        xs, zs = [], []
        for x in np.linspace(self.lx[0], self.lx[-1], 31):
            if self.held_x is not None and x > self.held_x - self.hw * .1:
                continue
            y = float(self.line(x)) - self.hw * .06
            a, b, c = t[:, 0], t[:, 1], t[:, 2]
            d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1])
            d = np.where(np.abs(d) < 1e-14, 1e-14, d)
            l0 = ((b[:, 1] - c[:, 1]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (y - c[:, 1])) / d
            l1 = ((c[:, 1] - a[:, 1]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (y - c[:, 1])) / d
            hit = (l0 >= 0) & (l1 >= 0) & (l0 + l1 <= 1)
            if hit.any():
                xs.append(x)
                zs.append((l0 * a[:, 2] + l1 * b[:, 2] + (1 - l0 - l1) * c[:, 2])[hit].max())
        u = (np.array(xs) - self.xc) / self.hw
        zs = np.array(zs)
        for _ in range(3):
            fit = np.polyfit(u, zs, 2)
            off = np.abs(np.polyval(fit, u) - zs)
            ok = off <= max(np.median(off) * 3, self.hw * .02)
            u, zs = u[ok], zs[ok]
        self.fit = np.polyfit(u, zs, 2)

    def skin(self, x):
        return np.polyval(self.fit, np.clip((x - self.xc) / self.hw, -1.6, 1.6))

    def held(self, q):
        if self.held_x is None:
            return np.zeros(len(q), bool)
        x, y, z = q.T
        return (x > self.held_x) & (z > self.skin(x) + self.hw * .14) & (y < self.line(x) + self.hw * self.held_up) & (y > self.line(x) - self.hw * 4)

    def cuttable(self, q):
        x, y, z = q.T
        return (np.abs(z - self.skin(x)) < self.hw * .75) & (np.abs(x - self.xc) < self.hw * 1.6) & ~self.held(q)

    def upper(self, y, x):
        """Which side of the lip line; a point exactly on it counts as upper, the same rule the cut uses."""
        return y - self.line(x) > -self.hw * 1e-4

    def firm(self, q):
        """1 round the mouth, 0 away from it: how far the skin there must follow the head alone (some rigs tie a face to the neck)."""
        x, y, z = q.T
        rr = np.hypot((x - self.xc) / self.hw, (y - self.line(x)) / (self.unit * 1.3))
        return (1 - smooth(1.3, 2.6, rr)) * (1 - smooth(self.unit * 1.2, self.unit * 2.2, np.abs(self.skin(x) - z)))

    def weights(self, q, above):
        """[jaw, top, left, right] for points `q`; `above` says which lip a point on the cut belongs to."""
        x, y, z = q.T
        line = self.line(x)
        hw, un = self.hw, self.unit
        off = x - self.xc
        below = np.maximum(line - y, 0)
        over = np.maximum(y - line, 0)
        wide = hw * (1 + .7 * smooth(0, un * 1.5, below))
        lat = np.clip(1 - (off / wide) ** 2, 0, 1) ** .7
        deep = 1 - smooth(un * .7, un * 2.3, self.skin(x) - z)
        jaw = lat * deep * (1 - smooth(un * 1.5, un * 2.6, below)) * ~above
        lat0 = np.clip(1 - (off / hw) ** 2, 0, 1) ** .7
        shallow = 1 - smooth(un * .4, un * 1.2, np.abs(self.skin(x) - z))
        top = lat0 * shallow * (1 - smooth(0, un * .75, over)) * above
        corner = []
        for ex, ey in ((self.lx[-1], self.ly[-1]), (self.lx[0], self.ly[0])):
            r2 = ((x - ex) ** 2 + (y - ey) ** 2) / (un * .55) ** 2
            corner.append(.75 * np.exp(-r2) * shallow)
        w = np.stack([jaw, top, corner[0], corner[1]], 1)
        w[:, 2:] *= (1 - .6 * np.maximum(jaw, top))[:, None]
        over1 = w.sum(1)
        w /= np.maximum(over1, 1)[:, None]
        w[w < .004] = 0
        h = self.held(q)
        w[h] = (.45, 0, 0, 0)
        return w


def front_depth(g, face, n=160):
    """What a viewer in front of the closed mouth sees: a depth picture of the region, and a function from points to that depth."""
    x0, x1 = face.lx[0] - face.hw * .4, face.lx[-1] + face.hw * .4
    y0, y1 = face.ly.min() - face.unit * 1.2, face.ly.max() + face.unit * 1.2
    zb = np.full((n, n), -1e9)
    for p in surfaces(g):
        q = face.local(g.read(p["attributes"]["POSITION"]))
        q = np.stack([(q[:, 0] - x0) / (x1 - x0) * n, (q[:, 1] - y0) / (y1 - y0) * n, q[:, 2]], 1)
        t = q[g.read(p["indices"]).reshape(-1, 3).astype(np.int64)]
        t = t[(t[:, :, 0].max(1) > 0) & (t[:, :, 0].min(1) < n) & (t[:, :, 1].max(1) > 0) & (t[:, :, 1].min(1) < n)]
        for a, b, c in t:
            d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(d) < 1e-9:
                continue
            i0, i1 = int(max(0, min(a[0], b[0], c[0]))), int(min(n - 1, max(a[0], b[0], c[0]) + 1))
            k0, k1 = int(max(0, min(a[1], b[1], c[1]))), int(min(n - 1, max(a[1], b[1], c[1]) + 1))
            gx, gy = np.meshgrid(np.arange(i0, i1 + 1) + .5, np.arange(k0, k1 + 1) + .5)
            l0 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / d
            l1 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / d
            z = np.where((l0 >= 0) & (l1 >= 0) & (l0 + l1 <= 1), l0 * a[2] + l1 * b[2] + (1 - l0 - l1) * c[2], -1e9)
            np.maximum(zb[k0:k1 + 1, i0:i1 + 1], z, out=zb[k0:k1 + 1, i0:i1 + 1])

    def at(q):
        i = np.clip(((q[:, 0] - x0) / (x1 - x0) * n).astype(int), 0, n - 1)
        k = np.clip(((q[:, 1] - y0) / (y1 - y0) * n).astype(int), 0, n - 1)
        return zb[k, i]
    return at


def clear_behind(sheet, face, depth):
    """Drop the scraps of mesh hidden behind the closed lips: they would hang in the open mouth."""
    q = face.local(sheet.positions())
    x, y, z = q.T
    gone = (np.abs(x - face.xc) < face.hw * 1.05) & (np.abs(y - face.line(x)) < face.unit * .8) & (depth(q) - z > face.unit * .1) \
        & (face.skin(x) - z < face.unit * 2) & ~face.held(q)
    m = q[sheet.tri].mean(1)
    dead = gone[sheet.tri].all(1) & (depth(m) - m[:, 2] > face.unit * .1)
    sheet.tri = sheet.tri[~dead]


def split_edges(tri, mark):
    """Conforming split: `mark` maps an edge (a, b) with a < b to its new vertex. Returns the new triangle list."""
    out = []
    for a, b, c in tri:
        m = [mark.get((min(e), max(e))) for e in ((a, b), (b, c), (c, a))]
        n = sum(v is not None for v in m)
        if n == 0:
            out.append((a, b, c))
            continue
        while (n == 1 and m[0] is None) or (n == 2 and m[2] is not None):
            a, b, c, m = b, c, a, [m[1], m[2], m[0]]
        if n == 1:
            out += [(a, m[0], c), (m[0], b, c)]
        elif n == 2:
            out += [(m[0], b, m[1]), (a, m[0], m[1]), (a, m[1], c)]
        else:
            out += [(a, m[0], m[2]), (m[0], b, m[1]), (m[2], m[1], c), (m[0], m[1], m[2])]
    return out


class Sheet:
    """One primitive's vertices while they are cut; new vertices are blends of two old ones."""

    def __init__(self, g, prim):
        self.g, self.prim = g, prim
        self.data = {k: g.read_float(v).astype(np.float64) if k not in ("JOINTS_0", "WEIGHTS_0") else None for k, v in prim["attributes"].items()}
        self.joints = g.read(prim["attributes"]["JOINTS_0"]).astype(np.int64)
        self.w = g.read_float(prim["attributes"]["WEIGHTS_0"]).astype(np.float64)
        self.tri = g.read(prim["indices"]).reshape(-1, 3).astype(np.int64)
        self.extra = {k: [] for k in self.data}
        self.old = len(self.joints)
        self.count = self.old
        self.dense = {}

    def influences(self, i):
        if i in self.dense:
            return self.dense[i]
        d = {}
        for j, w in zip(self.joints[i], self.w[i]):
            if w > 0:
                d[int(j)] = d.get(int(j), 0) + float(w)
        return d

    def value(self, k, i):
        return self.data[k][i] if i < self.old else self.extra[k][i - self.old]

    def blend(self, a, b, t):
        for k in self.data:
            if self.data[k] is None:
                continue
            v = self.value(k, a) * (1 - t) + self.value(k, b) * t
            if k in ("NORMAL", "TANGENT"):
                n = np.linalg.norm(v[:3])
                v[:3] /= n if n > 1e-9 else 1
                if k == "TANGENT":
                    v[3] = np.sign(self.value(k, a)[3])
            self.extra[k].append(v)
        d = {}
        for src, f in ((self.influences(a), 1 - t), (self.influences(b), t)):
            for j, w in src.items():
                d[j] = d.get(j, 0) + w * f
        self.dense[self.count] = d
        self.count += 1
        return self.count - 1

    def positions(self):
        e = self.extra["POSITION"]
        return np.concatenate([self.data["POSITION"], np.array(e).reshape(-1, 3)])


def cut(sheet, face):
    """Refine the triangles round the mouth, then part them along the lip line. Returns {vertex: True upper / False lower} for the lips."""
    un, hw = face.unit, face.hw
    for _ in range(4):
        q = face.local(sheet.positions())
        ok = face.cuttable(q) & (q[:, 1] < face.line(q[:, 0]) + un * .7) & (q[:, 1] > face.line(q[:, 0]) - un * 1.5)
        near = np.nonzero(ok[sheet.tri].any(1) & ~face.held(q)[sheet.tri].any(1))[0]
        mark = {}
        for t in sheet.tri[near]:
            for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
                k = (min(a, b), max(a, b))
                mid = abs((q[a, 1] + q[b, 1]) / 2 - face.line((q[a, 0] + q[b, 0]) / 2))
                if k not in mark and np.linalg.norm(q[a] - q[b]) > hw * .2 + mid * .5:
                    mark[k] = sheet.blend(k[0], k[1], .5)
        if not mark:
            break
        sheet.tri = np.array(split_edges(sheet.tri.tolist(), mark), np.int64)
    q = face.local(sheet.positions())
    s = q[:, 1] - face.line(q[:, 0])
    s = np.where(np.abs(s) <= hw * 1e-4, hw * 1e-4, s)
    ok = face.cuttable(q)
    cand = np.nonzero(ok[sheet.tri].all(1) & (s[sheet.tri].max(1) > 0) & (s[sheet.tri].min(1) < 0))[0]
    pairs, side = {}, {}
    kept, new = np.ones(len(sheet.tri), bool), []
    for i in cand:
        t = [int(v) for v in sheet.tri[i]]
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            k = (min(a, b), max(a, b))
            if k in pairs or s[a] * s[b] > 0:
                continue
            f = s[k[0]] / (s[k[0]] - s[k[1]])
            x = q[k[0], 0] * (1 - f) + q[k[1], 0] * f
            if not face.lx[0] < x < face.lx[-1]:
                pairs[k] = None
                continue
            up, low = sheet.blend(*k, f), sheet.blend(*k, f)
            pairs[k] = (up, low)
            side[up], side[low] = True, False
    rows = np.nonzero((s[sheet.tri].max(1) > 0) & (s[sheet.tri].min(1) < 0))[0] if pairs else []
    for i in rows:
        t = [int(v) for v in sheet.tri[i]]
        mark = {k: pairs[k] for k in ((min(e), max(e)) for e in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))) if pairs.get(k)}
        if not mark:
            continue
        kept[i] = False
        for pick in split_edges([t], {k: ("cut", k) for k in mark}):
            real = [v for v in pick if not isinstance(v, tuple)]
            upper = np.mean([s[v] for v in real]) > 0 if len({s[v] > 0 for v in real}) == 1 or len(mark) == 2 else None
            if upper is None:                       # a lip corner: one cut edge, the far vertex keeps both sides together
                upper = next(s[v] for v in real if any(v in k for k in mark)) > 0
            new.append([v if not isinstance(v, tuple) else mark[v[1]][0 if upper else 1] for v in pick])
    if new:
        sheet.tri = np.concatenate([sheet.tri[kept], np.array(new, np.int64)])
    return side


def loose_face(g, face, head_joint):
    """True when the skin round the lips is partly tied to the neck or the shoulders instead of the head."""
    held = total = 0.0
    for p in surfaces(g):
        q = face.local(g.read(p["attributes"]["POSITION"]))
        near = face.firm(q) > .9
        w = g.read_float(p["attributes"]["WEIGHTS_0"])[near]
        held += (w * np.isin(g.read(p["attributes"]["JOINTS_0"])[near], head_joint)).sum()
        total += w.sum()
    return held < total * .97


def write_sheet(sheet, face, side, base, head_joint, loose):
    g, prim = sheet.g, sheet.prim
    pos = sheet.positions()
    q = face.local(pos)
    above = face.upper(q[:, 1], q[:, 0])
    firm = face.firm(q) * loose
    for v, up in side.items():
        above[v] = up
    lip = face.weights(q, above)
    n = sheet.count
    joints = np.zeros((n, 4), np.int64)
    joints[:sheet.old] = sheet.joints
    w = np.zeros((n, 4))
    w[:sheet.old] = sheet.w
    touched = np.nonzero((lip.sum(1) > 0) | (firm > .004))[0].tolist() + list(range(sheet.old, n))
    moved = 0
    for v in set(touched):
        d = dict(sheet.influences(v))
        total = sum(d.values()) or 1
        share = sum(d.get(j, 0) for j in head_joint) / total     # a collar or a lapel under the chin stays where it is
        if share < .999 and firm[v] > .004:
            d = {j: x * (1 - firm[v]) for j, x in d.items()}
            d[head_joint[0]] = d.get(head_joint[0], 0) + total * firm[v]
            share = share * (1 - firm[v]) + firm[v]
        l = lip[v] * share
        e = {j: x * (1 - lip[v].sum()) if j in head_joint else x for j, x in d.items()}      # the lips take only from the head
        for k in range(4):
            if l[k] > 0:
                e[base + k] = l[k] * total
        best = sorted(e.items(), key=lambda kv: -kv[1])[:4]
        tot = sum(x for _, x in best)
        joints[v] = [j for j, _ in best] + [0] * (4 - len(best))
        w[v] = [x / tot for _, x in best] + [0] * (4 - len(best))
        moved += l.sum() > .05
    att = prim["attributes"]
    for k, old in list(att.items()):
        acc = g.j["accessors"][old]
        if k == "JOINTS_0":
            arr = joints.astype(np.uint8 if joints.max() < 256 else np.uint16)
            att[k] = g.add(arr, "VEC4", 34962)
        elif k == "WEIGHTS_0":
            raw = g.read(old)
            if acc.get("normalized"):
                top = np.iinfo(raw.dtype).max
                whole = np.round(w * top).astype(np.int64)
                whole[np.arange(n), w.argmax(1)] += top - whole.sum(1)
                att[k] = g.add(whole.astype(raw.dtype), "VEC4", 34962, True)
            else:
                att[k] = g.add(w.astype(np.float32), "VEC4", 34962)
        elif sheet.count > sheet.old:
            raw = g.read(old)
            add = np.array(sheet.extra[k]).reshape(len(sheet.extra[k]), -1)
            if acc.get("normalized"):
                add = np.round(add * np.iinfo(raw.dtype).max)
            att[k] = g.add(np.concatenate([raw, add.astype(raw.dtype)]), acc["type"], 34962, acc.get("normalized", False), k == "POSITION")
    idx = sheet.tri.reshape(-1, 1)
    prim["indices"] = g.add(idx.astype(np.uint16 if n < 65535 else np.uint32), "SCALAR", 34963)
    return moved, n - sheet.old


def inside(g, face, spec, mesh, base, head_joint):
    """The dark of the mouth and the upper teeth, its rims carried by the same lip bones as the skin. Its own mesh, so the game can draw it
    only while its owner talks."""
    hw, un = face.hw, face.unit
    cols = 15
    x = face.xc + np.linspace(-.985, .985, cols) * hw
    lat = np.clip(1 - ((x - face.xc) / hw) ** 2, 0, 1) ** .5
    y, z = face.line(x), face.skin(x)
    pts, wts, col, tri = [], [], [], []

    def row(dy, dz, colour, which):
        q = np.stack([x, y + dy * un * lat, z - dz * un], 1)
        on = np.stack([x, y, z], 1)
        if which == "head":
            w = np.zeros((cols, 4))
        elif which == "teeth":                       # hidden above the closed lip line, let down a little as the jaw drops
            w = np.zeros((cols, 4))
            w[:, 0] = .27
        else:
            w = face.weights(on, np.full(cols, which == "up"))
            h = face.held(on)
            w[h] = 0
        pts.append(q)
        wts.append(w)
        col.append(np.tile(colour, (cols, 1)))
        return len(pts) - 1

    def skin_rows(a, b):
        for i in range(cols - 1):
            p, r = a * cols + i, b * cols + i
            tri.extend([(p, r, p + 1), (p + 1, r, r + 1)])

    r = [row(.05, .05, SKIN_ROW, "up"), row(.22, .5, ROOF, "head"), row(.0, 1.25, BACK, "head"), row(-.12, .55, FLOOR, "low"), row(-.05, .05, SKIN_ROW, "low")]
    for a, b in zip(r, r[1:]):
        skin_rows(a, b)
    if spec.get("teeth", True):
        keep = x.copy()
        x = face.xc + (x - face.xc) * .78
        y, z = face.line(x), face.skin(x)
        t0, t1 = row(.3, .3, TOOTH_ROOT, "teeth"), row(.05, .26, TOOTH_EDGE, "teeth")
        skin_rows(t0, t1)
        x = keep
    q, w, c = np.concatenate(pts), np.concatenate(wts), np.concatenate(col)
    pos = face.world(q)
    head_w = 1 - w.sum(1)
    full = np.concatenate([head_w[:, None], w], 1)
    ids = np.array([head_joint[0], base, base + 1, base + 2, base + 3])
    order = np.argsort(-full, 1)[:, :4]
    jn = ids[order]
    wn = np.take_along_axis(full, order, 1)
    wn /= wn.sum(1, keepdims=True)
    tri = np.array(tri)
    nor = np.tile(face.sf, (len(pos), 1))
    g.j.setdefault("materials", []).append({"name": "mouth_inside", "doubleSided": True,
                                            "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": .7}})
    rgba = np.concatenate([c, np.ones((len(c), 1))], 1)
    prim = {"attributes": {
        "POSITION": g.add(pos.astype(np.float32), "VEC3", 34962, bounds=True),
        "NORMAL": g.add(nor.astype(np.float32), "VEC3", 34962),
        "TEXCOORD_0": g.add(np.stack([q[:, 0] / hw, q[:, 1] / hw + q[:, 2] / hw], 1).astype(np.float32), "VEC2", 34962),
        "COLOR_0": g.add(rgba.astype(np.float32), "VEC4", 34962),
        "JOINTS_0": g.add(jn.astype(np.uint8 if jn.max() < 256 else np.uint16), "VEC4", 34962),
        "WEIGHTS_0": g.add(wn.astype(np.float32), "VEC4", 34962)},
        "indices": g.add(tri.reshape(-1, 1).astype(np.uint16), "SCALAR", 34963), "material": len(g.j["materials"]) - 1}
    g.j["meshes"].append({"name": "MouthInside", "primitives": [prim]})
    skin_node = next(i for i, n in enumerate(g.j["nodes"]) if n.get("mesh") == g.j["meshes"].index(mesh))
    g.j["nodes"].append({"name": "MouthInside", "mesh": len(g.j["meshes"]) - 1, "skin": g.j["nodes"][skin_node]["skin"]})
    new = len(g.j["nodes"]) - 1
    home = next((n for n in g.j["nodes"] if skin_node in n.get("children", [])), None)
    (home["children"] if home is not None else g.j["scenes"][g.j.get("scene", 0)]["nodes"]).append(new)


def quat(m):
    w = np.sqrt(max(0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    if w > 1e-4:
        return [(m[2, 1] - m[1, 2]) / (4 * w), (m[0, 2] - m[2, 0]) / (4 * w), (m[1, 0] - m[0, 1]) / (4 * w), w]
    i = int(np.argmax(np.diag(m)))
    j, k = (i + 1) % 3, (i + 2) % 3
    s = np.sqrt(max(1e-12, 1 + m[i, i] - m[j, j] - m[k, k])) * 2
    out = [0, 0, 0, (m[k, j] - m[j, k]) / s]
    out[i], out[j], out[k] = s / 4, (m[j, i] + m[i, j]) / s, (m[k, i] + m[i, k]) / s
    return out


def bones(g, face, skin):
    """Append the lip bones under Head. Each one's axes are the face's own: x along the mouth, y up, z out of the face."""
    s = g.j["skins"][skin]
    ibm = g.read(s["inverseBindMatrices"])
    slot = next(i for i, n in enumerate(s["joints"]) if key(g.j["nodes"][n].get("name")) == "head")
    head_ibm = ibm[slot].reshape(4, 4).T.astype(np.float64)
    hw, un = face.hw, face.unit
    mid = float(face.line(face.xc))
    front = float(face.skin(face.xc))
    ends = [np.array([e, float(face.line(e)), float(face.skin(e))]) for e in (face.lx[-1], face.lx[0])]
    at = [np.array([face.xc, mid + un * .6, front - un * 3.0]), np.array([face.xc, mid, front]), ends[0], ends[1]]
    base = len(s["joints"])
    rot = np.stack([face.sx, face.su, face.sf], 1)
    for name, p in zip(BONES, at):
        d = np.eye(4)
        d[:3, :3] = rot
        d[:3, 3] = face.world(p[None])[0]
        local = head_ibm @ d
        scale = np.cbrt(np.linalg.det(local[:3, :3]))
        g.j["nodes"].append({"name": name, "translation": local[:3, 3].tolist(), "rotation": [float(v) for v in quat(local[:3, :3] / scale)], "scale": [float(scale)] * 3})
        g.j["nodes"][s["joints"][slot]].setdefault("children", []).append(len(g.j["nodes"]) - 1)
        s["joints"].append(len(g.j["nodes"]) - 1)
        ibm = np.concatenate([ibm, np.linalg.inv(d).T.reshape(1, 16).astype(np.float32)])
    s["inverseBindMatrices"] = g.add(ibm.astype(np.float32), "MAT4")
    ups = {n: i for i, node in enumerate(g.j["nodes"]) for n in node.get("children", [])}
    family = []
    for i, n in enumerate(s["joints"][:base]):
        while n is not None and n != s["joints"][slot]:
            n = ups.get(n)
        if n is not None:
            family.append(i)
    return base, [slot] + [i for i in family if i != slot]


def lip_slots(g):
    joints = g.j["skins"][0]["joints"]
    return [i for i, n in enumerate(joints) if g.j["nodes"][n].get("name") in BONES]


def lip_skin(g):
    """How many vertices follow the jaw bone. 0 = the bones are there and nothing moves with them."""
    joints = g.j["skins"][0]["joints"]
    jaw = [i for i, n in enumerate(joints) if g.j["nodes"][n].get("name") == BONES[0]]
    count = 0
    for p in surfaces(g):
        on = np.isin(g.read(p["attributes"]["JOINTS_0"]), jaw)
        count += int(((g.read_float(p["attributes"]["WEIGHTS_0"]) * on).sum(1) > .05).sum())
    return count


def strip_hollow(g):
    """Take the lip bones out of a model whose skin does not know them, so the mouth can be cut as on a new one."""
    skin = g.j["skins"][0]
    slots = lip_slots(g)
    keep = [i for i in range(len(skin["joints"])) if i not in slots]
    to = np.zeros(len(skin["joints"]), np.int64)
    to[keep] = np.arange(len(keep))
    for m in g.j["meshes"]:
        for p in m["primitives"]:
            if "JOINTS_0" in p["attributes"]:
                j = g.read(p["attributes"]["JOINTS_0"])
                p["attributes"]["JOINTS_0"] = g.add(to[j].astype(j.dtype), "VEC4", 34962)
    skin["inverseBindMatrices"] = g.add(g.read(skin["inverseBindMatrices"])[keep], "MAT4")
    dead = {skin["joints"][i] for i in slots}
    skin["joints"] = [skin["joints"][i] for i in keep]
    place = {old: new for new, old in enumerate(i for i in range(len(g.j["nodes"])) if i not in dead)}
    for sk in g.j["skins"]:
        sk["joints"] = [place[n] for n in sk["joints"]]
        if "skeleton" in sk:
            sk["skeleton"] = place[sk["skeleton"]]
    for row in g.j["nodes"]:
        if "children" in row:
            row["children"] = [place[n] for n in row["children"] if n in place]
            if not row["children"]:
                del row["children"]
    for sc in g.j["scenes"]:
        sc["nodes"] = [place[n] for n in sc["nodes"] if n in place]
    for an in g.j.get("animations", []):
        an["channels"] = [c for c in an["channels"] if c["target"].get("node") in place]
        for c in an["channels"]:
            c["target"]["node"] = place[c["target"]["node"]]
    g.j["nodes"] = [n for i, n in enumerate(g.j["nodes"]) if i not in dead]


def build(spec, out=None):
    g = Glb(spec["path"])
    if lip_slots(g):
        if lip_skin(g) > 0:
            return spec["path"], "already has a mouth: restore it from git first"
        strip_hollow(g)
    face = Face(g, spec)
    base, head_joint = bones(g, face, 0)
    first, moved, added, cuts = None, 0, 0, 0
    depth = front_depth(g, face)
    loose = loose_face(g, face, head_joint)
    for mesh in g.j["meshes"]:
        for prim in list(mesh["primitives"]):
            if "JOINTS_0" not in prim["attributes"]:
                continue
            sheet = Sheet(g, prim)
            q = face.local(sheet.positions())
            box = (np.abs(q[:, 0] - face.xc) < face.hw * 6) & (np.abs(q[:, 1] - face.line(q[:, 0])) < face.hw * 6) & (q[:, 2] > face.skin(q[:, 0]) - face.hw * 3)
            if not box.any():
                continue
            side = cut(sheet, face)
            clear_behind(sheet, face, depth)
            m, a = write_sheet(sheet, face, side, base, head_joint, loose)
            moved, added, cuts = moved + m, added + a, cuts + len(side) // 2
            if side and first is None:
                first = mesh
    assert first is not None, "no lips were cut: " + spec["path"]
    inside(g, face, spec, first, base, head_joint)
    path = os.path.join(out, os.path.basename(spec["path"])) if out else spec["path"]
    before = os.path.getsize(spec["path"])
    g.save(path)
    return spec["path"], "cut %d, moved %d, +%d verts, %+d KB, mouth %.1f%% of height%s" % (cuts, moved, added, (os.path.getsize(path) - before) // 1024, face.hw * 200 / face.tall, ", face tied to the head" if loose else "")


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    args = sys.argv[1:]
    out = None
    if args[:1] == ["--out"]:
        out, args = args[1], args[2:]
        os.makedirs(out, exist_ok=True)
    todo = [c for c in CAST if not args or os.path.basename(c["path"])[:-4] in args]
    with ProcessPoolExecutor(4) as ex:
        for path, note in ex.map(build, todo, [out] * len(todo)):
            print("%-34s %s" % (os.path.basename(path), note))
