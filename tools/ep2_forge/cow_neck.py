#!/usr/bin/env python3
"""Gives the ranch cow a neck that reaches the grass and a chest that stays whole.

The neck gets two joints instead of one (Spine > Neck > Neck2 > Head), and every weight in front of the shoulder follows one smooth
coordinate that runs from the withers-to-brisket line to the poll-to-throat line, so no two neighbouring points are pulled apart. Mesh,
normals, UVs and pictures are left as they are; only the joints, their rest places and the weights change.

  python3 tools/ep2_forge/cow_neck.py src/episode2/extras/ufo/ranch_cow.glb [--check]
--check changes nothing: exit 1 when Neck2 is missing or two joined points differ by more than MAX_STEP in their neck weight.
"""
import json
import struct
import sys

import numpy as np

# game frame: x ahead, y up (m). A line is two points down her side; the coordinate is 0 on BASE and 1 on POLL.
BASE = ((0.22, 1.42), (0.45, 0.66))
POLL = ((0.68, 1.52), (0.75, 1.15))
JOINTS = {"Neck": (0.36, 1.02), "Neck2": (0.56, 1.17), "Head": (0.76, 1.33)}
BLEND = {"Neck": (0.0, 0.70), "Neck2": (0.30, 1.00), "Head": (0.72, 1.12)}      # where along the coordinate each joint takes over
SMOOTH_ROUNDS = 30
MAX_STEP = 0.30
FMT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read(path):
    raw = open(path, "rb").read()
    n = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + n]), bytearray(raw[28 + n:])


def write(path, g, blob):
    g["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(g, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob = bytes(blob) + b"\0" * (-len(blob) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def get(g, blob, i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    assert "byteStride" not in v
    w = WIDE[a["type"]]
    at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(bytes(blob), FMT[a["componentType"]], a["count"] * w, at).reshape(a["count"], w)


def put(g, blob, i, arr, kind):
    """Accessor `i` now holds `arr`: written over its own bytes when they fit, else at the end of the file."""
    a = g["accessors"][i]
    comp = {np.dtype(np.uint8): 5121, np.dtype(np.float32): 5126}[arr.dtype]
    data = arr.tobytes()
    v = g["bufferViews"][a["bufferView"]]
    if len(data) <= v["byteLength"] and a.get("byteOffset", 0) == 0:
        blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + len(data)] = data
    else:
        blob.extend(b"\0" * (-len(blob) % 4))
        g["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
        a["bufferView"] = len(g["bufferViews"]) - 1
        a.pop("byteOffset", None)
        blob.extend(data)
    a.update(componentType=comp, count=len(arr), type=kind)


def local(n):
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                 [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def ease(a, b, x):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


def ahead(line, p):
    """How far a point is ahead of a line down her side (m)."""
    (x0, y0), (x1, y1) = line
    n = np.array([y0 - y1, x1 - x0])
    return ((p[:, 0] - x0) * n[0] + (p[:, 1] - y0) * n[1]) / np.hypot(*n)


def neck_steps(p, faces, neck):
    e = np.vstack([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
    front = (p[e][:, :, 0] > 0.2).all(1)
    e = e[front]
    return np.abs(neck[e[:, 0]] - neck[e[:, 1]]).max()


def main():
    path = sys.argv[1]
    g, blob = read(path)
    skin = g["skins"][0]
    nodes = g["nodes"]
    names = [nodes[j]["name"] for j in skin["joints"]]
    prim = [m for m in g["meshes"] if "JOINTS_0" in m["primitives"][0]["attributes"]][0]["primitives"][0]
    at = prim["attributes"]
    p = get(g, blob, at["POSITION"]).astype(float)
    j = get(g, blob, at["JOINTS_0"]).astype(int)
    w = get(g, blob, at["WEIGHTS_0"]).astype(float)
    faces = get(g, blob, prim["indices"]).reshape(-1, 3).astype(int)
    W = np.zeros((len(p), len(names) + (0 if "Neck2" in names else 1)))
    for k in range(4):
        np.add.at(W, (np.arange(len(p)), j[:, k]), w[:, k])
    if "--check" in sys.argv:
        parts = [names.index(n) for n in ("Neck", "Neck2", "Head", "Ear_L", "Ear_R") if n in names]
        step = neck_steps(p, faces, W[:, parts].sum(1))
        ok = "Neck2" in names and step <= MAX_STEP
        print("COW_NECK %s: joints %s, largest step between joined points %.2f (limit %.2f)" % ("OK" if ok else "FAIL", "Neck2" in names, step, MAX_STEP))
        sys.exit(0 if ok else 1)
    assert "Neck2" not in names, "already done"

    parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}

    def world(i):
        return (world(parent[i]) if i in parent else np.eye(4)) @ local(nodes[i])
    by = {n: skin["joints"][k] for k, n in enumerate(names)}
    rest = {i: world(i) for i in skin["joints"]}
    neck, head = by["Neck"], by["Head"]
    nodes.append({"name": "Neck2", "children": [head], "rotation": [0, 0, 0, 1], "translation": [0, 0, 0]})
    neck2 = len(nodes) - 1
    nodes[neck]["children"] = [neck2 if c == head else c for c in nodes[neck]["children"]]
    parent[head], parent[neck2] = neck2, neck
    skin["joints"].append(neck2)
    names.append("Neck2")
    by["Neck2"] = neck2
    rest[neck2] = rest[neck].copy()
    for n, (x, y) in JOINTS.items():
        rest[by[n]][:3, 3] = [x, y, 0.0]
    for i in skin["joints"]:                          # every joint keeps the way it lies; its place is told anew from its parent
        up = parent.get(i)
        base = rest[up] if up in rest else (world(up) if up is not None else np.eye(4))
        nodes[i]["translation"] = [float(c) for c in (np.linalg.inv(base) @ rest[i])[:3, 3]]
    put(g, blob, skin["inverseBindMatrices"], np.stack([np.linalg.inv(rest[i]).T.reshape(16) for i in skin["joints"]]).astype(np.float32), "MAT4")

    col = {n: k for k, n in enumerate(names)}
    back, front = ahead(BASE, p), ahead(POLL, p)
    t = np.where(back <= 0, 0.0, back / np.maximum(back - np.minimum(front, 0.0), 1e-6)) + np.maximum(front, 0.0) * 4.0
    t[p[:, 0] < 0.2] = 0.0
    on = {n: ease(*BLEND[n], t) for n in BLEND}
    share = {"Neck": on["Neck"] * (1 - on["Neck2"]), "Neck2": on["Neck2"] * (1 - on["Head"]), "Head": on["Head"]}
    body = W.copy()
    for n in ("Neck", "Neck2", "Head", "Ear_L", "Ear_R"):
        body[:, col[n]] = 0
    lost = body.sum(1) < 1e-6
    body[lost, col["Spine"]] = 1.0
    body /= body.sum(1, keepdims=True)
    # the body's own weights are made to run into each other over the welded surface (the tail keeps its hard edge: it hangs beside the legs)
    _, weld = np.unique(p.round(5), axis=0, return_inverse=True)
    weld = weld.ravel()
    f = weld[faces]
    a = np.concatenate([f[:, 0], f[:, 1], f[:, 2], f[:, 1], f[:, 2], f[:, 0]])
    b = np.concatenate([f[:, 1], f[:, 2], f[:, 0], f[:, 0], f[:, 1], f[:, 2]])
    B = np.zeros((weld.max() + 1, W.shape[1]))
    B[weld] = body
    pw = np.zeros((len(B), 3))
    pw[weld] = p
    soft = (pw[:, 0] > -0.1) & (pw[:, 1] > 0.45)
    deg = np.bincount(a, minlength=len(B))[:, None]
    for _ in range(SMOOTH_ROUNDS):
        s = np.zeros_like(B)
        np.add.at(s, a, B[b])
        B[soft] = 0.5 * B[soft] + 0.5 * (s / np.maximum(deg, 1))[soft]
    body = B[weld]
    W = body * (1 - on["Neck"])[:, None]
    left = on["Neck"] / np.maximum(sum(share.values()), 1e-9)
    for n in share:
        W[:, col[n]] += share[n] * left
    side = np.abs(p[:, 2])
    ear = ease(0.115, 0.165, side) * (p[:, 0] < 0.83) * (p[:, 0] > 0.69) * (p[:, 1] < 1.535) * (p[:, 1] > 1.36) * ~((p[:, 1] > 1.50) & (side < 0.14))
    for n, sgn in (("Ear_L", -1), ("Ear_R", 1)):        # glTF z runs to her right
        k = ear * (np.sign(p[:, 2]) == sgn)
        W *= (1 - k)[:, None]
        W[:, col[n]] += k
    top = np.argsort(-W, axis=1)[:, :4]
    ww = np.take_along_axis(W, top, 1)
    ww /= ww.sum(1, keepdims=True)
    put(g, blob, at["JOINTS_0"], np.where(ww > 0, top, 0).astype(np.uint8), "VEC4")
    put(g, blob, at["WEIGHTS_0"], ww.astype(np.float32), "VEC4")
    write(path, g, blob)
    print("COW_NECK written %s: %d joints" % (path, len(names)))


if __name__ == "__main__":
    main()
