#!/usr/bin/env python3
"""Which texels of Lil Blunt's glove model are its own short arm stub, not bracer leather: white = arm skin past the bracer.
Ep2LilBluntArms removes those triangles where his muscled forearm grows. Needs numpy, scipy and Pillow.
  python3 tools/ep2_forge/bake_glove_arm_mask.py
"""
import json
import os
import struct

import numpy as np
from PIL import Image, ImageDraw
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ARMORY = os.path.join(ROOT, "src/episode2/extras/armory/")
MOUTH = np.array([0.262, 0.175, 0.0])
OUT = np.array([0.946, -0.324, 0.0])
SIZE = 512


def main():
    raw = open(ARMORY + "lil_blunt_gun_hand.glb", "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j, bn = json.loads(raw[20:20 + n]), raw[28 + n:]

    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = {5126: "f4", 5123: "u2", 5125: "u4"}[a["componentType"]]
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(bn, "<" + t, a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)

    p = j["meshes"][0]["primitives"][0]
    pos, uv = acc(p["attributes"]["POSITION"]), acc(p["attributes"]["TEXCOORD_0"])
    tri = acc(p["indices"]).reshape(-1, 3).astype(int)
    atlas = np.asarray(Image.open(ARMORY + "lil_blunt_gun_hand_rev_albedo.jpg").convert("RGB")).astype(float)
    h, w, _ = atlas.shape
    past = (pos - MOUTH) @ (OUT / np.linalg.norm(OUT))
    rng = np.random.default_rng(0)
    b = rng.dirichlet([1, 1, 1], 24)
    at = np.einsum("sk,tkc->tsc", b, uv[tri])
    col = atlas[(at[..., 1] * h).astype(int) % h, (at[..., 0] * w).astype(int) % w].mean(1)
    green = (col[:, 1] > col[:, 0] * 1.06) & (col[:, 1] > col[:, 2] * 1.12)
    depth = past[tri].mean(1)
    skin = ((depth > -0.06) & green) | (depth > 0.045)
    # one piece: the skin joined to the arm's far end, so a greenish fleck of leather stays
    _, weld = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
    t = weld.reshape(-1)[tri[skin]]
    m = weld.max() + 1
    g = coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (m, m))
    _, lab = connected_components(g, directed=False)
    far = np.bincount(lab[t[depth[skin] > 0.1][:, 0]]).argmax()
    keep = np.flatnonzero(skin)[lab[t[:, 0]] == far]
    # flecks left floating where the arm was: small loose pieces past the rim
    rest = np.setdiff1d(np.arange(len(tri)), keep)
    t = weld.reshape(-1)[tri[rest]]
    g = coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (m, m))
    _, lab = connected_components(g, directed=False)
    piece = lab[t[:, 0]]
    loose = rest[(np.bincount(piece)[piece] < 40) & (depth[rest] > -0.05)]
    print(len(loose), "loose flecks")
    keep = np.r_[keep, loose]
    mask = Image.new("L", (SIZE, SIZE), 0)
    d = ImageDraw.Draw(mask)
    for k in keep:
        d.polygon([(float(x) % 1 * SIZE, float(y) % 1 * SIZE) for x, y in uv[tri[k]]], fill=255, outline=255)
    # leather that shares an edge texel wins
    for k in np.flatnonzero((depth > -0.08) & ~np.isin(np.arange(len(tri)), keep)):
        c = uv[tri[k]].mean(0) % 1 * SIZE
        mask.putpixel((min(int(c[0]), SIZE - 1), min(int(c[1]), SIZE - 1)), 0)
    mask.save(os.path.join(ROOT, "src/episode2/assets/lil_blunt_glove_arm_mask.png"), optimize=True)
    print(len(keep), "of", len(tri), "triangles are his old arm stub; nearest to the bracer's mouth", depth[keep].min().round(3))


if __name__ == "__main__":
    main()
