#!/usr/bin/env python3
"""Give a Meshy 24-bone character real fingers: thumb, index, middle, ring and pinky, three joints each, both hands.

    python3 tools/ep2_forge/add_finger_bones.py body.glb [more.glb ...] [--out dir] [--check]

The GLB is edited in place (or written to --out): only joints, inverse binds and the hand vertices' weights change; mesh, textures and
clips keep their bytes. The body must be in the Meshy T-pose (arms along x, palms down, thumbs forward) with separate fingers.
Bones: <Left|Right>Hand<Thumb|Index|Middle|Ring|Pinky><1|2|3>. Each bone's +y runs to its tip and a positive turn about its local x
curls it into the palm, on both hands. --check only prints the fingers it finds.
"""
import argparse
import json
import struct
import sys
from pathlib import Path

import numpy as np

FINGERS = ["Index", "Middle", "Ring", "Pinky"]
SPLITS = {"Thumb": (0.0, 0.40, 0.72), "Index": (0.0, 0.46, 0.74), "Middle": (0.0, 0.46, 0.74), "Ring": (0.0, 0.46, 0.74), "Pinky": (0.0, 0.46, 0.74)}
KNUCKLE = [0.53, 0.54, 0.525, 0.49]      # where each finger's first joint sits, as a part of wrist -> longest fingertip
BLEND = 0.0075          # m either side of a joint over which the skin passes from one bone to the next
TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, path):
        d = Path(path).read_bytes()
        n, = struct.unpack_from("<I", d, 12)
        self.j = json.loads(d[20:20 + n])
        m, = struct.unpack_from("<I", d, 20 + n)
        self.b = bytearray(d[28 + n:28 + n + m])

    def read(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        t, w = np.dtype(TYPES[a["componentType"]]), WIDTH[a["type"]]
        off, stride = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", t.itemsize * w)
        return np.array([np.frombuffer(self.b, t, w, off + k * stride) for k in range(a["count"])]) if stride != t.itemsize * w \
            else np.frombuffer(self.b, t, w * a["count"], off).reshape(-1, w).copy()

    def add(self, arr, ctype, kind):
        self.b += b"\0" * (-len(self.b) % 4)
        raw = arr.astype(TYPES[ctype]).tobytes()
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.b), "byteLength": len(raw)})
        self.b += raw
        self.j["accessors"].append({"bufferView": len(self.j["bufferViews"]) - 1, "componentType": ctype, "count": len(arr), "type": kind})
        return len(self.j["accessors"]) - 1

    def save(self, path):
        self.b += b"\0" * (-len(self.b) % 4)
        self.j["buffers"][0]["byteLength"] = len(self.b)
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        Path(path).write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(self.b)) + struct.pack("<I4s", len(js), b"JSON") + js
                               + struct.pack("<I4s", len(self.b), b"BIN\0") + bytes(self.b))


def find_fingers(P, tris, hand, wrist, sx):
    """{finger: (root, tip)}: a line fitted down each of the four fingers (they may share a web of skin) and one down the thumb."""
    on = np.zeros(len(P), bool)
    on[hand] = True
    t = P[tris[on[tris].all(1)]]
    area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1)
    rng = np.random.default_rng(7)                                # the skin sampled evenly, so big and small triangles count by their size
    pick = rng.choice(len(t), 24000, p=area / area.sum())
    r = np.sqrt(rng.random((24000, 1)))
    k = rng.random((24000, 1))
    q = t[pick, 0] * (1 - r) + t[pick, 1] * r * (1 - k) + t[pick, 2] * r * k
    u = (q[:, 0] - wrist[0]) * sx
    L = ((P[hand][:, 0] - wrist[0]) * sx).max()
    far = (u > 0.66 * L) & (u < 0.84 * L)                         # where all four run side by side
    uf, zf, yf = u[far], q[far][:, 2], q[far][:, 1]
    lo, hi = zf.min(), zf.max()
    fit = np.array([[hi - (hi - lo) * (i + 0.5) / 4, 0.0] for i in range(4)])          # z = a + b (u - 0.8 L), index first
    for _ in range(60):
        near = np.abs(zf[:, None] - fit[:, 0] - fit[:, 1] * (uf[:, None] - 0.8 * L)).argmin(1)
        fit = np.array([np.polyfit(uf[near == i] - 0.8 * L, zf[near == i], 1)[::-1] for i in range(4)])
        fit[:, 1] = np.polyval(np.polyfit(range(4), fit[:, 1], 1), range(4))          # they fan out evenly
    out = {}
    gaps = -np.diff(fit[:, 0])
    if gaps.min() < 0.011 or gaps.max() > 0.034:
        raise SystemExit(f"these are not four separate fingers (spacing {gaps * 100} cm)")
    for i, (name, knuckle) in enumerate(zip(FINGERS, KNUCKLE)):
        m = near == i
        yl = np.polyfit(uf[m] - 0.8 * L, yf[m], 1)
        by = (q[:, 2] - fit[i, 0] - fit[i, 1] * (u - 0.8 * L)) / gaps.mean()
        mine = (by < -0.12) & (by > -0.6) if name == "Pinky" else np.abs(by) < 0.35       # the pinky by its outer side only
        end = u[mine & (u > 0.6 * L)].max()

        def at(v):
            return np.array([wrist[0] + sx * v, yl[1] + yl[0] * (v - 0.8 * L), fit[i, 0] + fit[i, 1] * (v - 0.8 * L)])
        out[name] = (at(knuckle * L), at(end))
    edge = fit[0, 0] + fit[0, 1] * (u - 0.8 * L) + gaps.mean() * 0.62
    front = q[(q[:, 2] > edge) & (u < 0.70 * L) & (u > 0.15 * L)]
    score = front[:, 2] + 0.6 * (front[:, 0] - wrist[0]) * sx
    tip = front[score > score.max() - 0.004].mean(0)
    body = front[np.linalg.norm(front - tip, axis=1) < 0.19 * L]
    d = np.linalg.svd(body - body.mean(0))[2][0]
    d *= np.sign(np.dot(tip - body.mean(0), d))
    c = body.mean(0)
    tip = c + d * np.dot(tip - c, d)
    out["Thumb"] = (tip - d * 0.36 * L, tip)
    return out, L


def rig(path, out, check=False):
    g = Glb(path)
    j = g.j
    names = {n.get("name"): i for i, n in enumerate(j["nodes"])}
    if "LeftHandIndex1" in names:
        print(f"{Path(path).name}: already has fingers")
        return
    skin = j["skins"][0]
    ibm = g.read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(np.float64)
    prim = j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    P = g.read(at["POSITION"]).astype(np.float64)
    J, W = g.read(at["JOINTS_0"]).astype(int), g.read(at["WEIGHTS_0"]).astype(np.float64)
    whole = {5121: 255.0, 5123: 65535.0, 5126: 1.0}                # weights may be stored as parts of a whole number
    W /= whole[j["accessors"][at["WEIGHTS_0"]]["componentType"]]
    tris = g.read(prim["indices"]).reshape(-1, 3).astype(int)
    uniq, ids = np.unique(np.round(P, 5), axis=0, return_inverse=True)
    ids = ids.reshape(-1)
    new_ibm = [m for m in ibm]
    full = np.zeros((len(P), len(skin["joints"]) + 30))
    np.add.at(full, (np.repeat(np.arange(len(P)), 4), J.reshape(-1)), W.reshape(-1))
    for side, sx in (("Left", 1.0), ("Right", -1.0)):
        hn = names[side + "Hand"]
        hj = skin["joints"].index(hn)
        HG = np.linalg.inv(ibm[hj])
        wrist = HG[:3, 3]
        hand = np.where(full[:, hj] > 0.5)[0]
        fingers, L = find_fingers(P, tris, hand, wrist, sx)
        print(f"{Path(path).name} {side}: hand {L * 100:.1f} cm; " + ", ".join(
            f"{k} {np.linalg.norm(t - r) * 100:.1f} cm" for k, (r, t) in fingers.items()))
        if check:
            continue
        palm = np.array([0.0, -1.0, 0.0])
        share = {}                                                 # welded vertex -> {joint: part of the hand's weight}
        frames = {}
        for name in ["Thumb"] + FINGERS:
            root, tip = fingers[name]
            y = (tip - root) / np.linalg.norm(tip - root)
            n = palm if name != "Thumb" else np.array([sx * 0.55, -0.75, -0.35])   # the thumb closes across the palm
            z = n - y * np.dot(n, y)
            z /= np.linalg.norm(z)
            B = np.column_stack([np.cross(y, z), y, z])
            parent, PG = hn, HG
            chain = []
            for k, s in enumerate(SPLITS[name]):
                G = np.eye(4)
                G[:3, :3], G[:3, 3] = B, root + (tip - root) * s
                M = np.linalg.inv(PG) @ G
                node = {"name": f"{side}Hand{name}{k + 1}", "matrix": M.T.reshape(-1).tolist()}
                node["rotation"], node["translation"] = quat(M[:3, :3]), M[:3, 3].tolist()
                del node["matrix"]
                j["nodes"].append(node)
                me = len(j["nodes"]) - 1
                j["nodes"][parent].setdefault("children", []).append(me)
                skin["joints"].append(me)
                new_ibm.append(np.linalg.inv(G))
                chain.append((len(skin["joints"]) - 1, np.linalg.norm(tip - root) * s))
                parent, PG = me, G
            frames[name] = (root, y, chain)
        zi, bi = fingers["Index"]
        for i in np.unique(ids[hand]):
            p = uniq[i]
            near = []
            for nm, (root, y, _) in frames.items():
                t = np.dot(p - root, y)
                near.append((np.linalg.norm(p - root - y * max(t, 0.0)), nm))
            u = (p[0] - wrist[0]) * sx
            index_z = zi[2] + (bi[2] - zi[2]) * (p[0] - zi[0]) / (bi[0] - zi[0])
            if p[2] < index_z + 0.009 or u > 0.68 * L:              # the thumb only takes what stands in front of the index finger
                near = near[1:]
            elif near[0][0] < 0.030:
                near = near[:1]
            dist, name = min(near)
            if dist > 0.034:
                continue
            root, y, chain = frames[name]
            t = np.dot(p - root, y)
            part, left = {}, 1.0
            for joint, s in reversed(chain):
                b = BLEND * (1.6 if s == 0.0 else 1.0)
                k = np.clip((t - s + b) / (2 * b), 0.0, 1.0)
                k = k * k * (3 - 2 * k)
                part[joint] = left * k
                left *= 1.0 - k
            share[int(i)] = part
        for v in np.where(full[:, hj] > 0.0)[0]:
            part = share.get(int(ids[v]))
            if part:
                w = full[v, hj]
                full[v, hj] = w * (1.0 - sum(part.values()))
                for joint, k in part.items():
                    full[v, joint] += w * k
    if check:
        return
    order = np.argsort(-full, axis=1)[:, :4]
    w4 = np.take_along_axis(full, order, 1)
    w4 /= w4.sum(1, keepdims=True)
    order[w4 <= 0.0] = 0
    for acc, arr in ((at["JOINTS_0"], order), (at["WEIGHTS_0"], w4)):        # same count and type: written over the old bytes
        a = j["accessors"][acc]
        v = j["bufferViews"][a["bufferView"]]
        kind = TYPES[a["componentType"]]
        if acc == at["WEIGHTS_0"] and kind != np.float32:
            arr = np.floor(arr * whole[a["componentType"]] + 0.5)
            arr[:, 0] += whole[a["componentType"]] - arr.sum(1)              # rounding goes to the strongest bone
        size = np.dtype(kind).itemsize * 4
        off, stride = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", size)
        rows = arr.astype(kind)
        for i in range(a["count"]):
            g.b[off + i * stride:off + i * stride + size] = rows[i].tobytes()
    skin["inverseBindMatrices"] = g.add(np.array(new_ibm).transpose(0, 2, 1).reshape(-1, 16), 5126, "MAT4")
    g.save(Path(out) / Path(path).name if out else path)


def quat(m):
    t = np.trace(m)
    if t > 0:
        s = np.sqrt(t + 1) * 2
        q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, s / 4]
    else:
        i = int(np.argmax(np.diag(m)))
        k, l = (i + 1) % 3, (i + 2) % 3
        s = np.sqrt(1 + m[i, i] - m[k, k] - m[l, l]) * 2
        q = [0, 0, 0, (m[l, k] - m[k, l]) / s]
        q[i], q[k], q[l] = s / 4, (m[k, i] + m[i, k]) / s, (m[l, i] + m[i, l]) / s
    q = np.array(q)
    return (q / np.linalg.norm(q)).tolist()


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("glb", nargs="+")
    ap.add_argument("--out")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    for p in a.glb:
        rig(p, a.out, a.check)
