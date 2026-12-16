#!/usr/bin/env python3
"""K5 (FIX THE SHIT 5, founder 2026-12-15, image5: the red circle on Dude's mouth): the pale mouth slit.

Measured: the triangles of his grin (rest space |x| < 0.018 m, y 0.876-0.897 m, front of the head) sample
a flat, pale pink-white bar in the Tripo albedo (about 190,160,151, brighter than the skin round it).
Under the yard's blue-sky ambient it reads as a pale grey slit cut across his face. Nothing in the
bar says lips or teeth.

Fix, on those texels only:
  - the bar is darkened toward warm ivory (teeth in the shade of his lips);
  - its top rows get the upper lip's shadow.
The rest of the face, the beard and every other texel are byte-identical. The loose PNG (which the
engine renders, and which is tracked) and the GLB's embedded copy are written together, so they
never disagree.

    python3 tools/ep2_forge/dude_face_k5_mouth.py <glb> <albedo.png>         # in place
    python3 tools/ep2_forge/dude_face_k5_mouth.py --check <glb> <albedo.png>  # exit 1 while the pale slit is there
"""
import json
import os
import struct
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

BOX = dict(x=0.024, y0=0.876, y1=0.897, z0=0.03)
BRIGHT = 118.0       # texel mean that counts as the pale bar (lit by the blue sky it reads paler still)
TOP = 0.62           # bar texels pulled to this fraction of their brightness
WARM = np.array([1.0, 0.93, 0.80])     # ivory, not pink-white
PALE_MAX = 110.0     # --check: the bar mean texel; the shipped asset has ~137

DT = {5126: "f4", 5123: "u2", 5125: "u4"}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}


def load(path):
    d = open(path, "rb").read()
    jl = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + jl])
    bl = struct.unpack("<I", d[20 + jl:24 + jl])[0]
    return j, d[28 + jl:28 + jl + bl]


def acc(j, b, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    n = NC[a["type"]]
    o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    r = np.frombuffer(b, DT[a["componentType"]], a["count"] * n, o)
    return r.reshape(-1, n) if n > 1 else r


def bar_mask(glb, size):
    j, b = load(glb)
    prim = j["meshes"][0]["primitives"][0]
    P = acc(j, b, prim["attributes"]["POSITION"])
    UV = acc(j, b, prim["attributes"]["TEXCOORD_0"])
    I = acc(j, b, prim["indices"]).astype(np.int64).reshape(-1, 3)
    c = P[I].mean(1)
    sel = (np.abs(c[:, 0]) < BOX["x"]) & (c[:, 1] > BOX["y0"]) & (c[:, 1] < BOX["y1"]) & (c[:, 2] > BOX["z0"])
    W, H = size
    m = Image.new("L", size, 0)
    dr = ImageDraw.Draw(m)
    for t in np.where(sel)[0]:
        dr.polygon([(float(u % 1.0) * W, float(v % 1.0) * H) for u, v in UV[I[t]]], fill=255)
    return np.asarray(m.filter(ImageFilter.MaxFilter(3))) > 127


def pale(a, k):
    px = a[k]
    lum = px.mean(1)
    return float(lum[lum > 100].mean()) if (lum > 100).any() else 0.0


def main():
    if sys.argv[1] == "--check":
        glb, png = sys.argv[2:4]
        a = np.asarray(Image.open(png).convert("RGB"), dtype=np.float64)
        p = pale(a, bar_mask(glb, (a.shape[1], a.shape[0])))
        ok = p <= PALE_MAX
        print(f"K5 mouth bar mean {p:.1f} (max {PALE_MAX}): {'PASS' if ok else 'FAIL'}")
        sys.exit(0 if ok else 1)
    glb, png = sys.argv[1:3]
    img = Image.open(png)
    mode = img.mode
    a = np.asarray(img.convert("RGB"), dtype=np.float64)
    k = bar_mask(glb, (a.shape[1], a.shape[0]))
    before = pale(a, k)
    lum = a.mean(2)
    hit = k & (lum > BRIGHT)
    # Upper-lip shadow: bar texels whose row-above neighbour is not bar get an extra 15 %.
    top = hit & ~np.roll(hit, 1, axis=0)
    out = a.copy()
    out[hit] = out[hit] * TOP * WARM
    out[top] *= 0.85
    res = Image.fromarray(np.clip(out, 0, 255).round().astype(np.uint8))
    if mode == "RGBA":
        res.putalpha(img.getchannel("A"))
    res.save(png, optimize=True)
    print(f"bar texels {int(hit.sum())}, mean {before:.1f} -> {pale(np.asarray(res.convert('RGB'), float), k):.1f}")
    swap = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ep2_blender", "glb_swap_image.py")
    j, _ = load(glb)
    idx = j["textures"][j["materials"][j["meshes"][0]["primitives"][0]["material"]]
                        ["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
    with tempfile.TemporaryDirectory() as td:
        tmp = os.path.join(td, "o.glb")
        subprocess.check_call([sys.executable, swap, glb, str(idx), png, tmp])
        os.replace(tmp, glb)


if __name__ == "__main__":
    main()
