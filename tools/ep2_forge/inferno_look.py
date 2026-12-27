#!/usr/bin/env python3
"""The gate for Inferno's whole look: he wears the founder's T-pose picture, and his back is the same man as his front.

It reads every surface of his body with the texture that surface really draws, so repainting one part cannot pass while another goes wrong.

  python3 tools/ep2_forge/inferno_look.py [glb] --check      # EP2_INFERNO_LOOK, numpy + PIL
"""
import io
import os
import sys

import numpy as np
from PIL import Image

import fix_inferno_shoulder_m2 as m2
import inferno_back as ibk

PICTURE = "design/ep2/inferno_paint/tpose_founder.jpg"
LUM = np.array([0.3, 0.59, 0.11])
SAME_MAX = 0.02             # mean difference between his sheet and the founder's picture, outside his fur
FRONT, BACK = 0.5, -0.4     # normal z of what counts as front and back
TONE = (0.60, 1.65)         # brightness of the back over the front of the same material
HUE_MAX = 0.10              # and the most its colour balance may differ
GRAIN_MIN = 0.45            # detail (light and dark within a triangle) on the back over the front
FUR_GRAIN = 0.010           # his fur has hairs: least detail on bare skin
PULL = 3.0                  # a texture stretched this much more one way than the other is a smear
PULL_MAX = 0.02
STRAP_MAX = 0.01            # bare shoulders and arms: share that shows strap, brass or anything coloured
PATCH_MAX = 0.05            # share of the arms standing out as a light patch
ARMS = [s + b for s in ("Left", "Right") for b in ("Shoulder", "Arm")]


def read_body(path):
    """Every body triangle: corners, normal, area, kind, shoulder/arm weight, texture samples and how unevenly its texture is pulled."""
    d, j, off = m2.read(path)
    names = [m["name"] for m in j["materials"]]
    bones = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
    arm = [bones.index(b) for b in ARMS]
    pos, col, pull, weight = [], [], [], []
    sheets = {}
    for i, im in enumerate(j["images"]):
        bv = j["bufferViews"][im["bufferView"]]
        s = off + bv.get("byteOffset", 0)
        sheets[im["name"]] = d[s:s + bv["byteLength"]]
    bary = np.array(m2._bary(5))
    for p in j["meshes"][0]["primitives"]:
        if names[p["material"]] not in ("InfernoNew", ibk.MATERIAL):
            continue
        at, t = ibk.prim_arrays(d, j, off, p)
        mat = j["materials"][p["material"]]["pbrMetallicRoughness"]
        im = j["images"][j["textures"][mat["baseColorTexture"]["index"]]["source"]]["name"]
        tex = np.asarray(Image.open(io.BytesIO(sheets[im])).convert("RGB"), np.float32) / 255
        P, U = at["POSITION"][t].astype(float), at["TEXCOORD_0"][t].astype(float)
        c = np.stack([m2.sample(tex, np.mod(np.einsum("nij,i->nj", U, b), 1.0)) for b in bary], 1)
        if "COLOR_0" in at:
            c = c * np.einsum("nij,bi->nbj", at["COLOR_0"][t][..., :3].astype(float) / 65535, bary)
        w = np.where(np.isin(at["JOINTS_0"], arm), at["WEIGHTS_0"], 0).sum(1)[t].min(1)
        pos.append(P), col.append(c), weight.append(w)
        e1, e2 = P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]
        l1 = np.maximum(np.linalg.norm(e1, axis=1), 1e-9)
        px = (e1 * e2).sum(1) / l1
        py = np.maximum(np.linalg.norm(np.cross(e1, e2), axis=1) / l1, 1e-9)
        d1, d2 = U[:, 1] - U[:, 0], U[:, 2] - U[:, 0]
        J = np.stack([d1 / l1[:, None], (d2 - d1 * (px / l1)[:, None]) / py[:, None]], 2)
        sv = np.linalg.svd(J, compute_uv=False)
        same = np.abs(U - U[:, :1]).max((1, 2)) < 1e-6             # one texel: a triangle nobody can see
        pull.append(np.where(same, 0, sv[:, 0] / np.maximum(sv[:, 1], 1e-9)))
    pos, col, pull, weight = (np.concatenate(x) for x in (pos, col, pull, weight))
    flat = pos.reshape(-1, 3)
    tris = np.arange(len(flat)).reshape(-1, 3)
    kind, _, fn, _ = ibk.parts(flat, tris)
    area = ibk.face_normals(flat, tris)[1]
    return {"pos": pos, "col": col, "pull": pull, "arm": weight, "kind": kind, "n": fn, "area": area, "sheets": sheets, "hidden": pull == 0}


def shows_strap(b):
    """Share (by area) of bare shoulder and arm skin that shows something coloured: leather, brass, a smudge."""
    m = (b["kind"] == "skin") & (b["arm"] > 0.5) & ~b["hidden"] & (b["pos"][..., 1].mean(1) > 1.45)
    c = b["col"][m]
    hit = (c.max(2) - c.min(2) > 0.13).mean(1)
    return float((hit * b["area"][m]).sum() / b["area"][m].sum()), int(m.sum())


def same_man(b, kinds, low, high):
    """(brightness, colour balance, detail) of the back against the front of one material."""
    y = b["pos"][..., 1].mean(1)
    out = []
    for side in (b["n"][:, 2] > FRONT, b["n"][:, 2] < BACK):
        m = np.isin(b["kind"], kinds) & side & (y > low) & (y < high) & ~b["hidden"]
        a, c = b["area"][m], b["col"][m]
        mean = (c.mean(1) * a[:, None]).sum(0) / a.sum()
        out.append((mean, ((c @ LUM).std(1) * a).sum() / a.sum()))
    (f, fg), (k, kg) = out
    return (k @ LUM) / (f @ LUM), float(np.abs(k / k.sum() - f / f.sum()).max()), kg / fg


def picture_kept(b):
    """Mean difference between his sheet and the founder's picture, over everything that is not fur or background."""
    a = np.asarray(Image.open(PICTURE).convert("RGB"), float) / 255
    s = np.asarray(Image.open(io.BytesIO(b["sheets"]["tpose_ref"])).convert("RGB"), float) / 255
    m = (a.max(2) - a.min(2) > 0.12) & (a.min(2) < 0.75)
    return float(np.abs(a - s)[m].mean())


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else m2.GLB
    b = read_body(path)
    res = []
    diff = picture_kept(b)
    res.append(("his front is the founder's picture: %.3f away on average (<= %.2f)" % (diff, SAME_MAX), diff <= SAME_MAX))
    for label, kinds, low, high in (("trousers", ["legs"], 0.45, 1.20), ("harness and pouches", ["strap", "gear"], 0.7, 1.95), ("fur", ["skin"], 1.2, 1.95)):
        tone, hue, detail = same_man(b, kinds, low, high)
        res.append(("%s, back against front: brightness x%.2f (%.2f to %.2f), colour %.3f off (<= %.2f), detail x%.2f (>= %.2f)"
                    % (label, tone, *TONE, hue, HUE_MAX, detail, GRAIN_MIN), TONE[0] <= tone <= TONE[1] and hue <= HUE_MAX and detail >= GRAIN_MIN))
    skin = (b["kind"] == "skin") & ~b["hidden"]
    hairs = float(((b["col"][skin] @ LUM).std(1) * b["area"][skin]).sum() / b["area"][skin].sum())
    res.append(("his fur has hairs: detail %.3f (>= %.3f)" % (hairs, FUR_GRAIN), hairs >= FUR_GRAIN))
    seen = ~b["hidden"]
    pulled = float(b["area"][seen & (b["pull"] > PULL)].sum() / b["area"][seen].sum())
    res.append(("smeared texture: %.1f%% of him (<= %.0f%%)" % (100 * pulled, 100 * PULL_MAX), pulled <= PULL_MAX))
    strap, n = shows_strap(b)
    res.append(("bare shoulders and arms showing strap or brass: %.2f%% of %d triangles (<= %.0f%%)" % (100 * strap, n, 100 * STRAP_MAX), n > 500 and strap <= STRAP_MAX))
    m = skin & (b["arm"] > 0.5)
    lum = b["col"][m].mean(1) @ LUM
    patch = float(b["area"][m][lum > np.median(lum) + 0.10].sum() / b["area"][m].sum())
    res.append(("light patches on his arms: %.1f%% (<= %.0f%%)" % (100 * patch, 100 * PATCH_MAX), patch <= PATCH_MAX))
    loose = os.path.splitext(path)[0]
    same = all(os.path.exists("%s_%s.jpg" % (loose, k)) and open("%s_%s.jpg" % (loose, k), "rb").read() == v for k, v in b["sheets"].items())
    res.append(("the pictures beside the model are the ones inside it", same))
    for text, ok in res:
        print("[%s] %s" % ("PASS" if ok else "FAIL", text))
    fails = sum(not ok for _, ok in res)
    print("EP2_INFERNO_LOOK: %d checks, %d FAIL" % (len(res), fails))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
