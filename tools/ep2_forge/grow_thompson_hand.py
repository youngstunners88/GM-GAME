#!/usr/bin/env python3
"""Make the right glove of the Golden Thompson's scan as large as its left one.

    python3 tools/ep2_forge/grow_thompson_hand.py            # writes src/episode2/extras/armory/meshy/thompson_gold.glb in place, once

The scan's right hand is smaller than its left. The glove grows by GROW about the middle of the pistol grip; the leather that is joined to the
gun stays where it is and the growth fades in over FADE metres from there, so no gap opens. Prints where the cuff, mouth and bracer of
Ep2LilBluntArms.SCAN_ARMS go. A file that has been grown is marked in its asset extras and is left alone.
"""
import json
import pathlib
import struct
import sys

import numpy as np

GLB = pathlib.Path(__file__).resolve().parents[2] / "src/episode2/extras/armory/meshy/thompson_gold.glb"
GROW = 0.58 / 0.48
FADE = 0.018
RIGHT_OF_Z = 0.0          # the right hand is the one behind this
MARK = "right_hand_grown"
POINTS = {"cuff": (-0.078, -0.094, -0.217), "mouth": (-0.080, -0.107, -0.282), "bracer": (-0.081, -0.115, -0.317)}


def main() -> int:
    raw = bytearray(GLB.read_bytes())
    n = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + n])
    if doc["asset"].get("extras", {}).get(MARK):
        print("already grown")
        return 0
    data = bytearray(raw[28 + n:])
    prims = {doc["materials"][p["material"]]["name"]: p for m in doc["meshes"] for p in m["primitives"]}

    def view(index: int, dtype, width: int):
        acc = doc["accessors"][index]
        bv = doc["bufferViews"][acc["bufferView"]]
        assert bv.get("byteStride", 0) in (0, width * np.dtype(dtype).itemsize)
        return np.frombuffer(data, dtype, acc["count"] * width, bv.get("byteOffset", 0) + acc.get("byteOffset", 0)).reshape(-1, width)

    kinds = {5123: np.uint16, 5125: np.uint32}
    used = {k: np.unique(view(p["indices"], kinds[doc["accessors"][p["indices"]]["componentType"]], 1)) for k, p in prims.items()}
    assert len({p["attributes"]["POSITION"] for p in prims.values()}) == 1
    acc = doc["accessors"][prims["LilBluntGlove"]["attributes"]["POSITION"]]
    points = view(prims["LilBluntGlove"]["attributes"]["POSITION"], np.float32, 3)
    glove = np.array([i for i in used["LilBluntGlove"] if points[i][2] < RIGHT_OF_Z])
    on_gun = {tuple(np.round(points[i], 5)) for i in used["Material_0"]}
    seam = np.array([points[i] for i in glove if tuple(np.round(points[i], 5)) in on_gun])
    middle = (seam.min(0) + seam.max(0)) * 0.5
    near = np.array([np.linalg.norm(seam - points[i], axis=1).min() for i in glove])
    k = np.clip(near / FADE, 0.0, 1.0)
    k = k * k * (3.0 - 2.0 * k)
    points[glove] = points[glove] + (points[glove] - middle) * (GROW - 1.0) * k[:, None]
    acc["min"], acc["max"] = points.min(0).tolist(), points.max(0).tolist()
    doc["asset"].setdefault("extras", {})[MARK] = round(GROW, 4)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    out = struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text
    GLB.write_bytes(out + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data))
    print("%d corners of the glove, %d on the gun, grown %.3f about %s" % (len(glove), len(seam), GROW, middle.round(4)))
    for name, p in POINTS.items():
        print(name, (middle + (np.array(p) - middle) * GROW).round(3).tolist())
    return 0


if __name__ == "__main__":
    sys.exit(main())
