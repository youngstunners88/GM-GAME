#!/usr/bin/env python3
"""Inferno's straps and scarf stay on his body while his head turns: the weights of the skin round his neck.

A sloping line under his jaw divides him: below it the skin goes with his chest and shoulders, above it with his head, and between
the two it passes through the `neck` joint. The change lies under the scarf, of which only the upper folds follow the neck a little.
Only vertices that hung on `neck` or the head, or lie above the line, are touched. The skin of his neck that the scarf covers while he
looks ahead has one flat colour in the picture; it comes out as he turns, so it is laid on his own fur. All other paint stays as it is.
For a re-exported model this runs last, after inferno_hidden_fur.py. It can run again on its own result.

  python3 tools/ep2_forge/inferno_neck_skin.py [glb] --check     # the gate (EP2_NECK_SKIN)
  python3 tools/ep2_forge/inferno_neck_skin.py [glb]             # rewrite in place
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ep2_lips"))
from glb import Glb  # noqa: E402
import inferno_hidden_fur as fur  # noqa: E402

GLB = "src/episode2/assets/inferno_bull_rigged.glb"
SLOPE = 0.5                 # the line drops this much per metre forward: his scarf hangs lower in front
WIDE = (0.15, 1.5)          # his straps lie further than this from his middle: the line rises by this much per metre beyond it...
EARS = (1.96, 2.04)         # ...up to his ears
MIDDLE = -0.03
LOW, HIGH = 1.95, 2.09      # native metres, height on that line: all body / all head
SCARF = 0.35                # how far up from body (0) to head (1) the scarf's top fold goes
SCARF_LOW = 1.85
SMOOTH = 20                 # rounds in which that skin takes the mean of its neighbours' body weights, so none is pulled two ways
FLOOR = 1.60                # nothing below this height is touched
SPREAD = 0.04               # how far the body's weights are averaged for skin that had none of its own
FLAT = ((53, 48, 52), 3)    # the picture's fill where the painter saw nothing, and how near a texel must be to it
TURN = (48.0, -48.0)        # --check: his head turned this far (degrees), half at the neck and half at the head
STRETCH = 0.09              # --check: the most an edge of his straps or scarf may grow (native metres)


def ramp(q, a, b):
    s = np.clip((q - a) / (b - a), 0.0, 1.0)
    return s * s * (3.0 - 2.0 * s)


def line(p):
    """Height of each point over the sloping line."""
    out = np.maximum(np.abs(p[:, 0] - MIDDLE) - WIDE[0], 0.0) * WIDE[1]
    return p[:, 1] + SLOPE * p[:, 2] - out * (1.0 - ramp(p[:, 1], *EARS))


class Skin:
    """Every skinned vertex of the model in one table."""

    def __init__(self, g):
        self.g = g
        skin = g.j["skins"][0]
        self.names = [g.j["nodes"][n]["name"] for n in skin["joints"]]
        self.bind = np.linalg.inv(g.read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1))
        self.prims = [p for m in g.j["meshes"] for p in m["primitives"] if "JOINTS_0" in p["attributes"]]
        pos, wgt, tri, scarf = [], [], [], []
        self.start = [0]
        for p in self.prims:
            a = p["attributes"]
            v, j, w = g.read(a["POSITION"]), g.read(a["JOINTS_0"]), g.read_float(a["WEIGHTS_0"])
            full = np.zeros((len(v), len(self.names)))
            for k in range(4):
                np.add.at(full, (np.arange(len(v)), j[:, k]), w[:, k])
            pos.append(v)
            wgt.append(full)
            tri.append(g.read(p["indices"]).reshape(-1, 3).astype(int) + self.start[-1])
            scarf.append(np.full(len(v), g.j["materials"][p["material"]].get("name") == "InfernoBandana"))
            self.start.append(self.start[-1] + len(v))
        self.pos, self.wgt, self.tri, self.scarf = map(np.concatenate, (pos, wgt, tri, scarf))
        self.neck = self.names.index("neck")
        self.head = [i for i, n in enumerate(self.names) if n in ("Head", "head_end", "headfront") or n.startswith("Lip")]
        self.body = [i for i in range(len(self.names)) if i != self.neck and i not in self.head]

    def share(self):
        """How far each vertex goes from his body (0) to his head (1)."""
        q = line(self.pos)
        return np.where(self.scarf, SCARF * ramp(q, SCARF_LOW, HIGH), ramp(q, LOW, HIGH))

    def body_near(self, at):
        """The body's own weights round each point of `at`."""
        near = (self.pos[:, 1] > FLOOR - 0.1) & (self.wgt[:, self.body].sum(1) > 0.0)
        pts, own = self.pos[near], self.wgt[near][:, self.body]
        out = np.zeros((len(at), len(self.body)))
        for i in range(0, len(at), 256):
            d = ((at[i:i + 256, None] - pts[None]) ** 2).sum(2)
            d -= d.min(1, keepdims=True)
            out[i:i + 256] = np.exp(-d / (2.0 * SPREAD ** 2)) @ own
        return out / out.sum(1, keepdims=True)

    def smooth(self, body, rows):
        """Body weights that change evenly over the skin `rows`; the skin round it stays as it is."""
        _, at = np.unique(np.round(self.pos, 5), axis=0, return_inverse=True)
        at = at.ravel()
        full = np.zeros((at.max() + 1, body.shape[1]))
        full[at] = self.wgt[:, self.body]
        full[at[rows]] = body
        full /= np.maximum(full.sum(1, keepdims=True), 1e-9)
        free = np.zeros(len(full), bool)
        free[at[rows]] = True
        e = np.concatenate([self.tri[:, [0, 1]], self.tri[:, [1, 2]], self.tri[:, [2, 0]]])
        e = np.unique(np.sort(at[e], 1), axis=0)
        e = np.concatenate([e, e[:, ::-1]])
        e = e[free[e[:, 0]] & (full[e[:, 1]].sum(1) > 0.0)]
        count = np.maximum(np.bincount(e[:, 0], minlength=len(full)), 1)[:, None]
        for _ in range(SMOOTH):
            mean = np.zeros_like(full)
            np.add.at(mean, e[:, 0], full[e[:, 1]])
            full[free] = 0.5 * full[free] + 0.5 * (mean / count)[free]
            full /= np.maximum(full.sum(1, keepdims=True), 1e-9)
        return full[at[rows]]

    def reweight(self):
        w = self.wgt
        h = self.share()
        top = w[:, self.head + [self.neck]].sum(1)
        rows = np.nonzero((self.pos[:, 1] > FLOOR) & (top < 0.999) & ((top > 0.0) | (h > 0.0)) | (self.pos[:, 1] > FLOOR) & (top >= 0.999) & (h < 1.0))[0]
        here, inv = np.unique(np.round(self.pos[rows], 5), axis=0, return_inverse=True)
        body = w[rows][:, self.body] + top[rows, None] * self.body_near(here)[inv.ravel()]
        body = self.smooth(body, rows)
        room = np.where(h[rows] > 0.0, 3, 4)[:, None]           # one of a vertex's four places is for the neck
        body[np.argsort(np.argsort(-body, 1), 1) >= room] = 0.0
        body /= body.sum(1, keepdims=True)
        face = w[rows][:, self.head]
        none = face.sum(1) < 1e-6
        face[none, self.head.index(self.names.index("Head"))] = 1.0
        face[np.argsort(np.argsort(-face, 1), 1) >= 3] = 0.0
        face /= face.sum(1, keepdims=True)
        h = h[rows, None]
        out = np.zeros((len(rows), w.shape[1]))
        out[:, self.body] = body * np.clip(1.0 - 2.0 * h, 0.0, 1.0)
        out[:, self.neck] = 1.0 - np.abs(2.0 * h[:, 0] - 1.0)
        out[:, self.head] = face * np.clip(2.0 * h - 1.0, 0.0, 1.0)
        new = w.copy()
        new[rows] = out
        return new, rows

    def store(self, new, rows):
        for k, p in enumerate(self.prims):
            a = p["attributes"]
            j, w = self.g.read(a["JOINTS_0"]), self.g.read(a["WEIGHTS_0"])
            assert w.dtype == np.float32
            for r in rows[(rows >= self.start[k]) & (rows < self.start[k + 1])]:
                top = np.argsort(-new[r])[:4]
                j[r - self.start[k]] = np.where(new[r, top] > 0.0, top, 0)
                w[r - self.start[k]] = new[r, top] / new[r, top].sum()
            for key, arr in (("JOINTS_0", j), ("WEIGHTS_0", w)):
                acc = self.g.j["accessors"][a[key]]
                at = self.g.j["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0)
                self.g.bin[at:at + arr.nbytes] = arr.tobytes()

    def turned(self, w, yaw):
        """The skin drawn with his head turned by `yaw` degrees in the bind pose."""
        t = np.radians(yaw) * 0.5
        r = np.array([[np.cos(t), 0.0, np.sin(t)], [0.0, 1.0, 0.0], [-np.sin(t), 0.0, np.cos(t)]])

        def about(o):
            m = np.eye(4)
            m[:3, :3] = r
            m[:3, 3] = o - r @ o
            return m
        at_neck = about(self.bind[self.neck][:3, 3])
        at_head = at_neck @ about(self.bind[self.names.index("Head")][:3, 3])
        x = np.c_[self.pos, np.ones(len(self.pos))]
        return (x * w[:, self.body].sum(1)[:, None] + x @ at_neck.T * w[:, [self.neck]] + x @ at_head.T * w[:, self.head].sum(1)[:, None])[:, :3]


def stretch(s, w, yaw):
    """Growth (m) of the longest-pulled edge of his straps, his scarf and the skin under them."""
    e = np.concatenate([s.tri[:, [0, 1]], s.tri[:, [1, 2]], s.tri[:, [2, 0]]])
    mid = s.pos[e].mean(1)
    e = e[(mid[:, 1] > FLOOR) & (line(mid) < HIGH)]
    now = s.turned(w, yaw)
    return float((np.linalg.norm(now[e[:, 0]] - now[e[:, 1]], axis=1) - np.linalg.norm(s.pos[e[:, 0]] - s.pos[e[:, 1]], axis=1)).max())


def bare(s):
    """The painted-back surface, its triangles, and which of them are flat-coloured neck skin under the scarf."""
    g = s.g
    prim, pic, tri, pos, *_ = fur.look(g)
    size = np.array([pic.shape[1], pic.shape[0]])
    uv = g.read_float(prim["attributes"]["TEXCOORD_0"])[tri]
    t = np.clip((np.concatenate([uv, uv.mean(1, keepdims=True)], 1) * size).astype(int), 0, size - 1)
    flat = (np.abs(pic[t[..., 1], t[..., 0]].astype(int) - FLAT[0]).max(2) <= FLAT[1]).all(1)
    mid = pos.mean(1)
    flat &= (mid[:, 1] > FLOOR) & (np.abs(mid[:, 0] - MIDDLE) < 0.25)
    rows = np.nonzero(flat)[0]
    flat[rows] = ~fur.in_the_open(pos[rows], s.pos[s.tri[s.scarf[s.tri].all(1)]].astype(float))
    return prim, pic, tri, pos, flat


def lay_on_fur(s):
    prim, pic, tri, pos, rows = bare(s)
    if rows.any():
        lay(s.g, prim, pic, tri, pos, rows)
    return int(rows.sum())


def lay(g, prim, pic, tri, pos, rows):
    """The triangles `rows` get corners of their own that read his fur patch."""
    a = prim["attributes"]
    corners = tri[rows].ravel()
    uv = (np.array(fur.PATCH) + fur.lay_flat(pos[rows]).reshape(-1, 2)) / np.array([pic.shape[1], pic.shape[0]])
    count = g.j["accessors"][a["POSITION"]]["count"]
    for key, index in list(a.items()):
        acc = g.j["accessors"][index]
        old = g.read(index)
        new = old[corners]
        if key == "TEXCOORD_0":
            new = uv.astype(np.float32) if old.dtype == np.float32 else np.round(uv * np.iinfo(old.dtype).max).astype(old.dtype)
        a[key] = g.add(np.concatenate([old, new]), acc["type"], 34962, acc.get("normalized", False), key == "POSITION")
    tri[rows] = count + np.arange(len(corners)).reshape(-1, 3)
    kind = np.uint16 if count + len(corners) < 65535 else np.uint32
    prim["indices"] = g.add(tri.reshape(-1, 1).astype(kind), "SCALAR", 34963)


def check(s):
    worst = max(stretch(s, s.wgt, t) for t in TURN)
    ok = worst <= STRETCH
    print("[%s] his straps and scarf stay whole while his head turns %.0f degrees (an edge grows %.3f m at most)" % ("PASS" if ok else "FAIL", TURN[0], worst))
    q = line(s.pos)
    off = float(s.wgt[(q > HIGH + 0.02) & ~s.scarf][:, s.body].sum(1).max())
    print("[%s] his face goes with his head (most weight left on his body %.3f)" % ("PASS" if off <= 0.02 else "FAIL", off))
    left = int(bare(s)[4].sum())
    print("[%s] the neck under his scarf is fur (%d flat triangles left)" % ("PASS" if left == 0 else "FAIL", left))
    bad = (not ok) + (off > 0.02) + (left > 0)
    print("EP2_NECK_SKIN: 3 checks, %d FAIL" % bad)
    return 1 if bad else 0


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else GLB
    s = Skin(Glb(path))
    if "--check" in sys.argv:
        return check(s)
    new, rows = s.reweight()
    s.store(new, rows)
    laid = lay_on_fur(s)
    s.g.save(path)
    print("%d vertices round his neck, %d triangles under his scarf laid on fur" % (len(rows), laid))
    return check(Skin(Glb(path)))


if __name__ == "__main__":
    sys.exit(main())
