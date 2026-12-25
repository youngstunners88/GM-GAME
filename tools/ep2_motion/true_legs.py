#!/usr/bin/env python3
"""Put a Mixamo-named folk GLB's knee and ankle joints on the leg's own centre line, and take backward knees out of every clip.

The skin at rest does not move: a moved joint gets a matching inverse bind. In each clip the hip-to-ankle direction and the boot's
heading are kept; the knee angle changes only where it is under SOFT_DEG of forward bend, and a boot on the ground is set flat on it.
  python3 tools/ep2_motion/true_legs.py src/episode2/extras/folk/utah_armory2.glb [more.glb ...]
Running it again on a treated file changes nothing it has already fixed.
"""
import json, struct, sys
import numpy as np

MIN_DEG, SOFT_DEG = 4.0, 12.0          # a standing knee keeps at least MIN; bends over SOFT are left exactly as authored
FLAT_UNDER, FREE_OVER = 0.03, 0.10     # ankle height (m) over the clip's lowest: flat on the floor under the one, as authored over the other
OFF_HINGE = 8.0                        # degrees a shin may leave the plane its knee hinges in before the leg is re-hinged along the boot
KNEE_AHEAD = 0.006                     # metres the knee joint sits in front of the hip-to-ankle line at rest
UP, FWD = np.array([0, 1.0, 0]), np.array([0, 0, 1.0])
COMP = {5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def q_mat(q):
    x, y, z, w = q / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def mat_q(m):
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0],
                  [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], m[0, 0] + m[1, 1] + m[2, 2]]]) / 3.0
    return np.linalg.eigh(k, UPLO="L")[1][:, -1]


def axis_mat(axis, a):
    axis = axis / np.linalg.norm(axis)
    return q_mat(np.append(axis * np.sin(a / 2), np.cos(a / 2)))


def between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    c = np.cross(a, b)
    return np.eye(3) if np.linalg.norm(c) < 1e-9 else axis_mat(c, np.arctan2(np.linalg.norm(c), a @ b))


def flat(B, B0, w):
    """The boot's basis B eased by w toward the rest boot B0 turned to B's own heading."""
    d = B @ np.linalg.inv(B0) @ FWD
    target = axis_mat(UP, np.arctan2(d[0], d[2])) @ B0
    a, b = mat_q(B / np.cbrt(np.linalg.det(B))), mat_q(target / np.cbrt(np.linalg.det(target)))
    b = b if a @ b >= 0 else -b
    return q_mat(a * (1 - w) + b * w)


def eased(deg):
    """Forward bend in, forward bend out: identity over SOFT_DEG, easing to MIN_DEG below, with no corner at the join."""
    if deg >= SOFT_DEG:
        return deg
    w = SOFT_DEG - MIN_DEG
    return MIN_DEG + w * np.exp((deg - SOFT_DEG) / w)


class Glb:
    def __init__(self, path):
        self.path, self.raw = path, bytearray(open(path, "rb").read())
        n = struct.unpack("<I", self.raw[12:16])[0]
        self.j, self.head = json.loads(self.raw[20:20 + n]), n
        self.bin = self.raw[28 + n:]
        self.nodes = self.j["nodes"]
        self.idx = {x.get("name", "").split(":")[-1]: i for i, x in enumerate(self.nodes)}
        self.parent = {c: i for i, x in enumerate(self.nodes) for c in x.get("children", [])}

    def _where(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        dt, w = np.dtype(COMP[a["componentType"]]), WIDTH[a["type"]]
        return a, dt, w, v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", dt.itemsize * w)

    def read(self, i):
        a, dt, w, o, st = self._where(i)
        out = np.stack([np.frombuffer(self.bin, dt, w, o + k * st) for k in range(a["count"])]).astype(float)
        return out / np.iinfo(dt).max if a.get("normalized") else out

    def write(self, i, rows):
        a, dt, w, o, st = self._where(i)
        for k, r in enumerate(rows):
            r = np.asarray(r) if dt.kind == "f" else np.round(np.clip(r, -1, 1) * np.iinfo(dt).max)
            self.bin[o + k * st:o + k * st + dt.itemsize * w] = r.astype(dt).tobytes()

    def local(self, i, rot=None, pos=None):
        n = self.nodes[i]
        m = np.eye(4)
        m[:3, :3] = q_mat(np.array(n.get("rotation", [0, 0, 0, 1.0]) if rot is None else rot)) * np.array(n.get("scale", [1.0, 1, 1]))
        m[:3, 3] = n.get("translation", [0, 0, 0]) if pos is None else pos
        return m

    def world(self, i, rots={}, poss={}):
        m = np.eye(4)
        while i is not None:
            m = self.local(i, rots.get(i), poss.get(i)) @ m
            i = self.parent.get(i)
        return m

    def save(self):
        t = json.dumps(self.j, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        body = bytes(self.bin)
        open(self.path, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(body)) + struct.pack("<I4s", len(t), b"JSON") + t
                                    + struct.pack("<I4s", len(body), b"BIN\0") + body)


def shaft_centre(g, joints, side, y):
    """Middle (z) of the leg's skin at height y."""
    zs = []
    ids = [k for k, n in enumerate(joints) if g.nodes[n]["name"].split(":")[-1] in (side + "UpLeg", side + "Leg", side + "Foot")]
    for m in g.j["meshes"]:
        for p in m["primitives"]:
            at = p["attributes"]
            pos, w, jn = g.read(at["POSITION"]), g.read(at["WEIGHTS_0"]), g.read(at["JOINTS_0"]).astype(int)
            on = ((w * np.isin(jn, ids)).sum(1) > 0.6) & (abs(pos[:, 1] - y) < 0.035)
            zs += list(pos[on, 2])
    return (min(zs) + max(zs)) / 2


def recentre(g):
    skin = g.j["skins"][0]
    joints = skin["joints"]
    binds = [m.reshape(4, 4).T for m in g.read(skin["inverseBindMatrices"])]
    for side in ("Left", "Right"):
        hip, knee, foot = (g.idx[side + n] for n in ("UpLeg", "Leg", "Foot"))
        old = {i: g.world(i) for i in (hip, knee, foot)}
        for i in (knee, foot):
            assert np.allclose(old[i] @ binds[joints.index(i)], np.eye(4), atol=2e-3), "the rest pose is not the bind pose"
        new = {i: m.copy() for i, m in old.items()}
        new[foot][2, 3] = 0.5 * (shaft_centre(g, joints, "Left", 0.22) + shaft_centre(g, joints, "Right", 0.22))
        h, a, k = new[hip][:3, 3], new[foot][:3, 3], new[knee][:3, 3]
        new[knee][2, 3] = h[2] + (a[2] - h[2]) * (h[1] - k[1]) / (h[1] - a[1]) + KNEE_AHEAD
        kids = {c: g.world(c) for c in g.nodes[foot].get("children", [])}
        for i, up in ((knee, hip), (foot, knee)):
            g.nodes[i]["translation"] = [float(v) for v in (np.linalg.inv(new[up]) @ new[i])[:3, 3]]
            binds[joints.index(i)] = np.linalg.inv(new[i])
            print("  %-10s z %+.3f -> %+.3f" % (g.nodes[i]["name"].split(":")[-1], old[i][2, 3], new[i][2, 3]))
        for c, m in kids.items():
            g.nodes[c]["translation"] = [float(v) for v in (np.linalg.inv(new[foot]) @ m)[:3, 3]]
    g.write(skin["inverseBindMatrices"], [b.T.reshape(-1) for b in binds])


def bend(g, side, W, rest):
    """Signed forward bend of a knee in degrees, about the axis the thigh carries, and that axis."""
    h, k, a = (W[n][:3, 3] for n in ("UpLeg", "Leg", "Foot"))
    r = W["UpLeg"][:3, :3] @ np.linalg.inv(rest[side]["UpLeg"][:3, :3]) @ np.cross(UP, FWD)
    r /= np.linalg.norm(r)
    t, s = k - h, a - k
    return np.degrees(np.arctan2(np.cross(t, s) @ r, t @ s - (t @ r) * (s @ r))), r


def off_hinge(W, side, rest):
    """Degrees the shin leaves the plane the thigh's own hinge swings in."""
    r = bend(None, side, W, rest)[1]
    s = W["Foot"][:3, 3] - W["Leg"][:3, 3]
    return abs(np.degrees(np.arcsin(np.clip(s @ r / np.linalg.norm(s), -1, 1))))


def hinged(W, rest):
    """The leg's bend (signed, degrees), and thigh and shin bases for any bend, hinging straight over the boot's own heading."""
    h, k, a = (W[n][:3, 3] for n in ("UpLeg", "Leg", "Foot"))
    u = (h - a) / np.linalg.norm(h - a)
    toe = W["Foot"][:3, :3] @ np.linalg.inv(rest["Foot"][:3, :3]) @ FWD
    r = np.cross(u, toe)
    r /= np.linalg.norm(r)
    t, s = k - h, a - k
    x = np.degrees(np.arccos(np.clip(t @ s / np.linalg.norm(t) / np.linalg.norm(s), -1, 1)))
    if x < 15 and np.cross(t, s) @ r < 0:
        x = -x
    R = np.stack([r, u, np.cross(r, u)], 1) @ np.linalg.inv(np.stack([np.cross(UP, FWD), UP, np.cross(np.cross(UP, FWD), UP)], 1))
    return x, lambda y: (R @ rest["UpLeg"][:3, :3], axis_mat(r, np.radians(y)) @ R @ rest["Leg"][:3, :3])


def straighten(g):
    rest = {s: {n: g.world(g.idx[s + n]) for n in ("UpLeg", "Leg", "Foot")} for s in ("Left", "Right")}
    for an in g.j["animations"]:
        tr = {(c["target"]["node"], c["target"]["path"]): an["samplers"][c["sampler"]] for c in an["channels"]}
        times = {k: g.read(s["input"])[:, 0] for k, s in tr.items()}
        vals = {k: g.read(s["output"]) for k, s in tr.items()}
        lo, hi, changed = 1e9, 1e9, {}

        def at(key, t):
            T, V = times[key], vals[key]
            i = int(np.clip(np.searchsorted(T, t + 1e-6) - 1, 0, len(T) - 1))
            n = min(i + 1, len(T) - 1)
            u = 0.0 if n == i else np.clip((t - T[i]) / (T[n] - T[i]), 0, 1)
            b = V[n] if key[1] != "rotation" or V[i] @ V[n] >= 0 else -V[n]
            return V[i] * (1 - u) + b * u
        feet = [g.idx[s + "Foot"] for s in ("Left", "Right")]
        low = min(g.world(f, {k[0]: at(k, t) for k in tr if k[1] == "rotation"}, {k[0]: at(k, t) for k in tr if k[1] == "translation"})[1, 3]
                  for f in feet for t in times[(feet[0], "rotation")])
        for side in ("Left", "Right"):
            ids = {n: g.idx[side + n] for n in ("UpLeg", "Leg", "Foot")}
            toe = g.idx[side + "ToeBase"]
            toe_rest = np.array(g.nodes[toe].get("rotation", [0, 0, 0, 1.0]))
            solved, grounded, frames = {}, {}, {}
            for t in sorted({round(float(t), 5) for i in ids.values() for t in times[(i, "rotation")]}):
                rots = {k[0]: at(k, t) for k in tr if k[1] == "rotation"}
                poss = {k[0]: at(k, t) for k in tr if k[1] == "translation"}
                frames[t] = rots, poss, {n: g.world(i, rots, poss) for n, i in ids.items()}
            rehinge = max(off_hinge(f[2], side, rest) for f in frames.values()) > OFF_HINGE
            for t, (rots, poss, W) in frames.items():
                x, axis = bend(g, side, W, rest)
                y = eased(x)
                h, k, a = (W[n][:3, 3] for n in ("UpLeg", "Leg", "Foot"))
                turn = axis_mat(axis, np.radians(y - x))
                aim = between(k - h + turn @ (a - k), a - h)
                up = g.world(g.parent[ids["UpLeg"]], rots, poss)[:3, :3]
                T2, S2 = aim @ W["UpLeg"][:3, :3], aim @ turn @ W["Leg"][:3, :3]
                if rehinge:
                    x, pose = hinged(W, rest[side])
                    y = eased(x)
                    T2, S2 = pose(y)
                    k0 = np.linalg.inv(rest[side]["UpLeg"][:3, :3]) @ (rest[side]["Leg"][:3, 3] - rest[side]["UpLeg"][:3, 3])
                    a0 = np.linalg.inv(rest[side]["Leg"][:3, :3]) @ (rest[side]["Foot"][:3, 3] - rest[side]["Leg"][:3, 3])
                    aim = between(T2 @ k0 + S2 @ a0, a - h)
                    T2, S2 = aim @ T2, aim @ S2
                u = np.clip((a[1] - low - FLAT_UNDER) / (FREE_OVER - FLAT_UNDER), 0, 1)
                grounded[t] = w = 1 - u * u * (3 - 2 * u)
                boot = flat(W["Foot"][:3, :3], rest[side]["Foot"][:3, :3], w)
                solved[t] = {n: mat_q(m / np.cbrt(np.linalg.det(m))) for n, m in (("UpLeg", np.linalg.inv(up) @ T2),
                             ("Leg", np.linalg.inv(T2) @ S2), ("Foot", np.linalg.inv(S2) @ boot))}
                lo, hi = min(lo, x), min(hi, y)
            for n, i in ids.items():
                rows = []
                for t in times[(i, "rotation")]:
                    q = solved[round(float(t), 5)][n]
                    rows.append(q if not rows or q @ rows[-1] >= 0 else -q)
                changed[(i, "rotation")] = rows
            if (toe, "rotation") in tr:
                keys = np.array(sorted(grounded))
                rows = []
                for t, q in zip(times[(toe, "rotation")], vals[(toe, "rotation")]):
                    w = np.interp(t, keys, [grounded[k] for k in keys])
                    m = q * (1 - w) + (toe_rest if q @ toe_rest >= 0 else -toe_rest) * w
                    rows.append(m / np.linalg.norm(m))
                changed[(toe, "rotation")] = rows
        for key, rows in changed.items():
            g.write(tr[key]["output"], rows)
        print("  %-14s least knee bend %+6.1f -> %+5.1f deg" % (an["name"], lo, hi))


for path in sys.argv[1:]:
    glb = Glb(path)
    outs = [s["output"] for an in glb.j["animations"] for s in an["samplers"]]
    assert len(outs) == len(set(outs)), "clips share keys"
    print(path)
    if "true_legs" in glb.j["asset"].get("extras", {}):
        print("  already treated")
        continue
    recentre(glb)
    straighten(glb)
    glb.j["asset"].setdefault("extras", {})["true_legs"] = 1
    glb.save()
