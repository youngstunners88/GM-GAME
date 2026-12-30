#!/usr/bin/env python3
"""Give the Grand Hotel's three window women legs that move.

Their boots, shins and thighs were skinned to the hips, so no walk could move them. This finds each leg by growing up the mesh from the
boot inside a tube round the leg, skins it to thigh, shin, foot and toe, puts the knee and ankle joints inside the leg, and lets the skirt
follow the thighs softly. The leg tracks of the model's own clips (made for the old joints) are dropped: the legs stand as modelled.
Geometry and pictures are untouched; triangles that glued a leg to the skirt behind it go.

    python3 tools/ep2_rig/hotel_window_legs.py <in.glb> <out.glb>
"""
import json
import struct
import sys

import numpy as np

CT = {5121: ("u1", 1), 5123: ("<u2", 2), 5125: ("<u4", 4), 5126: ("<f4", 4)}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
KNEE_Y = 0.485
ANKLE_Y = 0.105
LEG_TOP = 0.62            # above this the thigh is inside the skirt
LEG = ["UpLeg", "Leg", "Foot", "ToeBase"]
SKIRT_FOLLOW = 0.80       # share of the thigh's swing the hem takes


def smooth(a, b, x):
    k = np.clip((x - a) / (b - a), 0.0, 1.0)
    return k * k * (3.0 - 2.0 * k)


class Glb:
    def __init__(self, path):
        d = open(path, "rb").read()
        n = struct.unpack("<I", d[12:16])[0]
        self.j = json.loads(d[20:20 + n])
        self.b = bytearray(d[28 + n:])

    def view(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        t, z = CT[a["componentType"]]
        n = NC[a["type"]]
        return np.ndarray((a["count"], n), t, buffer=self.b, offset=v.get("byteOffset", 0) + a.get("byteOffset", 0),
                          strides=(v.get("byteStride", z * n), z))

    def save(self, path):
        head = json.dumps(self.j, separators=(",", ":")).encode()
        head += b" " * (-len(head) % 4)
        body = bytes(self.b) + b"\0" * (-len(self.b) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(body)))
            f.write(struct.pack("<II", len(head), 0x4E4F534A) + head + struct.pack("<II", len(body), 0x4E4942) + body)


def local(n):
    if "matrix" in n:
        return np.array(n["matrix"], float).reshape(4, 4).T
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def main(src, dst):
    g = Glb(src)
    nodes = g.j["nodes"]
    parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}

    def world(i):
        m = local(nodes[i])
        return world(parent[i]) @ m if i in parent else m

    skin = g.j["skins"][0]
    names = [nodes[i]["name"] for i in skin["joints"]]
    at = {n: k for k, n in enumerate(names)}
    ibm = g.view(skin["inverseBindMatrices"])
    bind = np.linalg.inv(ibm.reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
    prim = g.j["meshes"][0]["primitives"][0]
    att = prim["attributes"]
    v = g.view(att["POSITION"]).astype(float)
    weld = np.unique(v.round(4), axis=0, return_inverse=True)[1].ravel()
    tri = g.view(prim["indices"]).reshape(-1, 3)
    near = [[] for _ in range(weld.max() + 1)]
    for t in weld[tri]:
        for a, b in ((0, 1), (1, 2), (2, 0)):
            near[t[a]].append(t[b])
            near[t[b]].append(t[a])
    spot = np.zeros((weld.max() + 1, 3))
    spot[weld] = v

    place = {}
    side_of = np.zeros(len(spot), int)                      # 1 the left leg, 2 the right
    for k, side in enumerate(("Left", "Right")):
        way = 1.0 if side == "Left" else -1.0
        shin = spot[(spot[:, 1] > 0.09) & (spot[:, 1] < 0.19) & (spot[:, 0] * way > 0.02) & (spot[:, 2] > -0.075)]
        ankle = np.array([np.mean([shin[:, 0].min(), shin[:, 0].max()]), ANKLE_Y, np.mean([shin[:, 2].min(), shin[:, 2].max()])])
        hip = bind[at[side + "UpLeg"]][:3, 3]
        knee = ankle + (hip - ankle) * (KNEE_Y - ANKLE_Y) / (hip[1] - ANKLE_Y) + np.array([0.0, 0.0, 0.012])
        sole = spot[(spot[:, 1] < 0.05) & (spot[:, 0] * way > 0)]
        ball = np.array([sole[:, 0].mean(), 0.03, sole[:, 2].min() + 0.66 * np.ptp(sole[:, 2])])
        place[side] = {"UpLeg": hip, "Leg": knee, "Foot": ankle, "ToeBase": ball}

        def inside(p):
            if p[0] * way < 0.012 or p[1] > LEG_TOP:
                return False
            if p[1] < 0.13:
                return True
            a, b = (ankle, knee) if p[1] < KNEE_Y else (knee, hip)
            c = a + (b - a) * (p[1] - a[1]) / (b[1] - a[1])
            return np.hypot(p[0] - c[0], p[2] - c[2]) < np.interp(p[1], [0.13, 0.28, 0.62], [0.066, 0.070, 0.082])

        grow = [i for i in range(len(spot)) if spot[i, 1] < 0.11 and spot[i, 0] * way > 0]
        for i in grow:
            side_of[i] = k + 1
        while grow:
            for b in near[grow.pop()]:
                if side_of[b] == 0 and inside(spot[b]):
                    side_of[b] = k + 1
                    grow.append(b)

    jt = g.view(att["JOINTS_0"])
    wt = g.view(att["WEIGHTS_0"])
    side_v = side_of[weld]
    y = v[:, 1]
    hip_y = place["Left"]["UpLeg"][1]
    legs = 0
    for k, side in enumerate(("Left", "Right")):
        for i in np.flatnonzero(side_v == k + 1):
            legs += 1
            foot = 1.0 - smooth(ANKLE_Y - 0.02, ANKLE_Y + 0.045, y[i])
            thigh = smooth(KNEE_Y - 0.06, KNEE_Y + 0.06, y[i])
            ball_z = place[side]["ToeBase"][2]
            toe = foot * smooth(ball_z - 0.02, ball_z + 0.025, v[i, 2])
            w = [thigh, max(0.0, 1.0 - thigh - foot), foot - toe, toe]
            jt[i] = [at[side + b] for b in LEG]
            wt[i] = np.array(w) / sum(w)
    skirt = np.flatnonzero((side_v == 0) & (y < hip_y) & (np.abs(v[:, 0]) < 0.36))
    for i in skirt:
        follow = SKIRT_FOLLOW * smooth(hip_y - 0.04, 0.34, y[i])
        left = smooth(-0.13, 0.13, v[i, 0])
        jt[i] = [at["Hips"], at["LeftUpLeg"], at["RightUpLeg"], 0]
        wt[i] = [1.0 - follow, follow * left, follow * (1.0 - left), 0.0]

    kind = side_v[tri]
    glued = (kind.min(1) != kind.max(1)) & (y[tri].max(1) < LEG_TOP - 0.03)
    keep = tri[~glued].copy()
    tri[:len(keep)] = keep
    acc = g.j["accessors"][prim["indices"]]
    acc["count"] = int(len(keep) * 3)

    # joints: same turn at rest, new places; the bind matrices follow
    hips_node = skin["joints"][at["Hips"]]
    to_mesh = bind[at["Hips"]] @ np.linalg.inv(world(hips_node))
    for side in ("Left", "Right"):
        up_node = skin["joints"][at[side + "UpLeg"]]
        turn = {up_node: to_mesh @ world(up_node)}
        for b in LEG[1:]:
            i = skin["joints"][at[side + b]]
            old = to_mesh @ world(i)
            turn[i] = old
        for b in LEG[1:]:
            i = skin["joints"][at[side + b]]
            new = turn[i].copy()
            new[:3, 3] = place[side][b]
            up = turn[parent[i]]
            nodes[i]["translation"] = [float(c) for c in (np.linalg.inv(up) @ new)[:3, 3]]
            turn[i] = new
            ibm[at[side + b]] = np.linalg.inv(new).T.reshape(-1)
    leg_nodes = {skin["joints"][at[s + b]] for s in ("Left", "Right") for b in LEG}
    for a in g.j.get("animations", []):
        a["channels"] = [c for c in a["channels"] if c["target"].get("node") not in leg_nodes]
    g.save(dst)
    print("%s: %d leg corners, %d skirt corners, %d glued triangles gone of %d; ankles %s %s" % (src.split("/")[-1], legs, len(skirt), glued.sum(), len(tri),
          place["Left"]["Foot"].round(3).tolist(), place["Right"]["Foot"].round(3).tolist()))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
