#!/usr/bin/env python3
"""L4 (FIX THE SHIT 6, founder 2026-12-17, image l4: "Dude's face is still scared fucked up!!!"), the part a texture cannot fix.

His circle is a thin vertical mark beside the LEFT corner of the grin. In the yard (the real renderer) it is a dark drip from the corner
of the mouth down into the beard. Measured with one ray per 1 mm from the front on the rest pose of the shipped GLB: the face shell has
a crack there, one ray wide, running from rest (x 0.0095, y 0.877) up to (0.0175, 0.891). Every ray down that crack goes 9 cm into the
head and lands on the back of a triangle inside it (z -0.034), which the head's own shadow keeps dark whatever its texels say. All the
rays round the crack land on his skin 4.6-5.8 cm in front of the head's centre.

Fix: close the crack with a patch - one quad (4 new vertices, 2 triangles) laid 3-4 mm behind the skin along the crack, facing the
front, carrying one skin texel's UV (his cheek beside the corner) and that skin vertex's own joints and weights, so it moves with his
face in every clip and is only ever seen where the crack was. Nothing else in the GLB changes (other views are copied byte for byte).

    python3 tools/ep2_forge/dude_face_l4_patch.py <glb>            # in place (refuses to add a second patch)
    python3 tools/ep2_forge/dude_face_l4_patch.py --check <glb>    # exit 1 while the crack is open
"""
import json
import struct
import sys

import numpy as np

# the quad round the crack, rest space (glTF, y up, +z out of his face): bottom-left, bottom-right, top-right, top-left
QUAD = np.array([[0.0070, 0.8755, 0.0545], [0.0120, 0.8755, 0.0545], [0.0200, 0.8925, 0.0470], [0.0150, 0.8925, 0.0470]], np.float32)
SKIN_AT = np.array([0.0118, 0.8848, 0.0566])     # the skin vertex beside the crack whose UV, joints and weights the patch takes
# --check looks down every 1 mm of the box round the corner (the shipped asset: 17 of them see into the head)
CRACK = [(0.006 + 0.001 * i, 0.873 + 0.001 * k) for k in range(23) for i in range(17)]


def load(path):
    d = open(path, "rb").read()
    jlen, = struct.unpack_from("<I", d, 12)
    doc = json.loads(d[20:20 + jlen])
    blen, = struct.unpack_from("<I", d, 20 + jlen)
    return doc, bytearray(d[28 + jlen:28 + jlen + blen])


def save(path, doc, blob):
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    while len(blob) % 4:
        blob.append(0)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A))
        f.write(text)
        f.write(struct.pack("<II", len(blob), 0x004E4942))
        f.write(bytes(blob))


DT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read(doc, blob, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    k = NC[a["type"]]
    dt = np.dtype(DT[a["componentType"]])
    assert v.get("byteStride", dt.itemsize * k) == dt.itemsize * k and a.get("byteOffset", 0) == 0, "tightly packed views only"
    return np.frombuffer(bytes(blob[v["byteOffset"]:v["byteOffset"] + a["count"] * k * dt.itemsize]), dt).reshape(a["count"], k)


def body(doc):
    return doc["meshes"][0]["primitives"][0]


def crack_open(doc, blob):
    """How many of the CRACK points still look straight into the head (first front hit deeper than 2 cm)."""
    prim = body(doc)
    P = read(doc, blob, prim["attributes"]["POSITION"]).astype(np.float64)
    I = read(doc, blob, prim["indices"]).astype(np.int64).reshape(-1, 3)
    T = P[I]
    open_ = 0
    for x, y in CRACK:
        # triangles whose xy footprint holds (x, y): barycentric in the xy plane, then their z there
        a, b, c = T[:, 0, :2], T[:, 1, :2], T[:, 2, :2]
        v0, v1, v2 = c - a, b - a, np.array([x, y]) - a
        d00 = (v0 * v0).sum(1); d01 = (v0 * v1).sum(1); d11 = (v1 * v1).sum(1); d20 = (v2 * v0).sum(1); d21 = (v2 * v1).sum(1)
        den = d00 * d11 - d01 * d01
        ok = np.abs(den) > 1e-14
        u = np.where(ok, (d11 * d20 - d01 * d21) / np.where(ok, den, 1), -1)
        w = np.where(ok, (d00 * d21 - d01 * d20) / np.where(ok, den, 1), -1)
        inside = ok & (u >= 0) & (w >= 0) & (u + w <= 1)
        z = T[:, 0, 2] + u * (T[:, 2, 2] - T[:, 0, 2]) + w * (T[:, 1, 2] - T[:, 0, 2])
        front = z[inside].max() if inside.any() else -1.0
        if front < 0.02:
            open_ += 1
    return open_


def main() -> int:
    if sys.argv[1] == "--check":
        doc, blob = load(sys.argv[2])
        n = crack_open(doc, blob)
        ok = n == 0
        print(f"L4 crack by the mouth corner: {n} of {len(CRACK)} points still look into the head: {'PASS' if ok else 'FAIL'}")
        return 0 if ok else 1
    path = sys.argv[1]
    doc, blob = load(path)
    if crack_open(doc, blob) == 0:
        print("L4 patch: the crack is already closed, nothing to do")
        return 0
    prim = body(doc)
    A = prim["attributes"]
    P = read(doc, blob, A["POSITION"])
    src = int(np.argmin(np.linalg.norm(P.astype(np.float64) - SKIN_AT, axis=1)))
    new = {
        "POSITION": QUAD,
        "NORMAL": np.tile(np.array([[0.0, 0.0, 1.0]], np.float32), (4, 1)),
        "TEXCOORD_0": np.tile(read(doc, blob, A["TEXCOORD_0"])[src:src + 1], (4, 1)),
        "JOINTS_0": np.tile(read(doc, blob, A["JOINTS_0"])[src:src + 1], (4, 1)),
        "WEIGHTS_0": np.tile(read(doc, blob, A["WEIGHTS_0"])[src:src + 1], (4, 1)),
    }
    base = len(P)
    idx_dt = DT[doc["accessors"][prim["indices"]]["componentType"]]
    assert base + 4 < np.iinfo(idx_dt).max, "index type too small for the patch"
    tris = np.array([base, base + 1, base + 2, base, base + 2, base + 3], idx_dt)
    grow = {doc["accessors"][A[k]]["bufferView"]: (A[k], new[k]) for k in new}
    grow[doc["accessors"][prim["indices"]]["bufferView"]] = (prim["indices"], tris)
    out = bytearray()
    for i, view in enumerate(doc["bufferViews"]):
        start = view.get("byteOffset", 0)
        data = bytes(blob[start:start + view["byteLength"]])
        if i in grow:
            acc_i, extra = grow[i]
            a = doc["accessors"][acc_i]
            data = data[:a["count"] * np.dtype(DT[a["componentType"]]).itemsize * NC[a["type"]]] + extra.astype(DT[a["componentType"]]).tobytes()
            a["count"] += len(extra) if a["type"] != "SCALAR" else extra.size
            if "min" in a and a["type"] == "VEC3":
                a["min"] = np.minimum(a["min"], extra.min(0)).tolist()
                a["max"] = np.maximum(a["max"], extra.max(0)).tolist()
        while len(out) % 4:
            out.append(0)
        view["byteOffset"] = len(out)
        view["byteLength"] = len(data)
        out += data
    doc["buffers"][0]["byteLength"] = len(out) + (-len(out) % 4)
    save(path, doc, out)
    doc2, blob2 = load(path)
    print(f"L4 patch: 4 vertices + 2 triangles behind the crack (skin of vertex {src}); crack points open now {crack_open(doc2, blob2)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
