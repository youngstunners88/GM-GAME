"""Make the auction hall's drinks tray whole in the shipped kit: the plate lies flat inside its rolled rim (Tin) and the drink stands in each
glass (Whiskey), both turned about +y. Every other mesh in the kit keeps its bytes. tools/ep2_cad/auction_house_cad.py tray() builds the
plate and the drink about +z, so run this again after the kit is rebuilt from it.

    python3 tools/ep2_forge/auction_tray_whole.py [src/episode2/extras/town/auction_house.glb]
"""
import json
import math
import struct
import sys

import numpy as np

KIT = sys.argv[1] if len(sys.argv) > 1 else "src/episode2/extras/town/auction_house.glb"
SIDES = 40


def lathe(profile, centre, sides):
    """Triangles of (radius, height) `profile` turned about +y, flat across each profile segment and smooth round it."""
    pos, nor, idx = [], [], []
    for (r0, h0), (r1, h1) in zip(profile, profile[1:]):
        n = np.array([h1 - h0, r0 - r1])
        n = n / np.linalg.norm(n)
        base = len(pos)
        for i in range(sides + 1):
            c, s = math.cos(2 * math.pi * i / sides), math.sin(2 * math.pi * i / sides)
            for r, h in ((r0, h0), (r1, h1)):
                pos.append((centre[0] + r * c, centre[1] + h, centre[2] + r * s))
                nor.append((n[0] * c, n[1], n[0] * s))
        for i in range(sides):
            a, b, c, d = (base + 2 * i + k for k in range(4))
            if r0 > 0:
                idx += [a, b, c]
            if r1 > 0:
                idx += [c, b, d]
    return np.array(pos), np.array(nor), np.array(idx)


def joined(parts):
    pos, nor, idx, n = [], [], [], 0
    for p, q, i in parts:
        pos.append(p)
        nor.append(q)
        idx.append(i + n)
        n += len(p)
    return np.concatenate(pos), np.concatenate(nor), np.concatenate(idx)


def tin():
    # under the plate, round the rolled rim (0.012 about radius 0.2, height 0.015), back in over the top
    a0, a1 = math.asin(-1.0), math.pi
    rim = [(0.2 + 0.012 * math.cos(a), 0.015 + 0.012 * math.sin(a)) for a in np.linspace(a0, a1, 10)]
    return lathe([(0.0, 0.0), (0.2, 0.0)] + rim + [(0.0, 0.015)], (0, 0, 0), SIDES)


def whiskey():
    cup = [(0.0, 0.0), (0.0105, 0.0), (0.0274, 0.025), (0.0, 0.025)]
    return joined([lathe(cup, (0.1 * math.cos(i * 2.1), 0.121, 0.1 * math.sin(i * 2.1)), 16) for i in range(3)])


def main():
    raw = open(KIT, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + n])
    size = struct.unpack("<I", raw[20 + n:24 + n])[0]
    body = raw[28 + n:28 + n + size]
    views = [body[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in doc["bufferViews"]]
    geo = next(x for x in doc["nodes"] if x["name"] == "Auc_Tray_geo")
    assert np.allclose(geo["rotation"], [math.sqrt(0.5), 0, 0, math.sqrt(0.5)], atol=1e-5)
    new = {"Tin": tin(), "Whiskey": whiskey()}
    for prim in doc["meshes"][geo["mesh"]]["primitives"]:
        name = doc["materials"][prim["material"]]["name"]
        if name not in new:
            continue
        pos, nor, idx = new[name]
        turn = lambda q: np.stack([q[:, 0], q[:, 2], -q[:, 1]], 1).astype("<f4")   # the node's quarter turn about x, undone
        for key, data in (("POSITION", turn(pos)), ("NORMAL", turn(nor))):
            acc = doc["accessors"][prim["attributes"][key]]
            views[acc["bufferView"]] = data.tobytes()
            acc["count"] = len(data)
            if key == "POSITION":
                acc["min"], acc["max"] = data.min(0).tolist(), data.max(0).tolist()
        acc = doc["accessors"][prim["indices"]]
        views[acc["bufferView"]] = idx.astype({5123: "<u2", 5125: "<u4"}[acc["componentType"]]).tobytes()
        acc["count"] = len(idx)
        print(name, len(pos), "vertices", len(idx) // 3, "triangles")
    out = b""
    for v, data in zip(doc["bufferViews"], views):
        out += b"\0" * (-len(out) % 4)
        v["byteOffset"], v["byteLength"] = len(out), len(data)
        out += data
    out += b"\0" * (-len(out) % 4)
    doc["buffers"][0]["byteLength"] = len(out)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(KIT, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(out)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(out), 0x004E4942) + out)


main()
