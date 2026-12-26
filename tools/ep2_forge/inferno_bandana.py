#!/usr/bin/env python3
"""Inferno's bandana is one red cloth all the way round.

The bandana is a closed-off shell of his body mesh. This gives that shell its own surface: a low-distortion unwrap, a small tiling red
weave in the T-pose sheet's own red, and crease shading per vertex from the sculpted folds. Shape, skin and clips stay.

  python3 tools/ep2_forge/inferno_bandana.py [glb] --check     # the gate (EP2_BANDANA), numpy + PIL
  python3 tools/ep2_forge/inferno_bandana.py [glb]             # rewrite in place (needs scipy); safe to run again
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image

import fix_inferno_shoulder_m2 as m2

MATERIAL = "InfernoBandana"
IMAGE = "bandana_cloth"
SEED = np.array([-0.04, 1.80, 0.30])       # the shell whose box holds this point and spans the neck
MIN_TRIS = 1000
TEX = 512
TILE_M = 0.30                              # metres of cloth per texture tile
CREASE = 0.22                              # light left in the deepest crease; a crest keeps 1.0
DEEPEN = 0.80                              # the sheet red is measured on lit cloth
SHEET_BOX = (904, 390, 1174, 606)          # the bandana on the 2048 sheet
RED_RATIO = 2.2                            # red over the larger of green and blue
SPREAD_MAX = 0.25                          # luminance spread of the cloth, relative to its mean


def shells(pos, tris):
    """Connected shell id of every triangle, vertices welded by position."""
    _, inv = np.unique(np.round(pos / 1e-5).astype(np.int64), axis=0, return_inverse=True)
    wt = inv.ravel()[tris]
    lab = np.arange(wt.max() + 1)
    while True:
        new, low = lab.copy(), lab[wt].min(1)
        for k in range(3):
            np.minimum.at(new, wt[:, k], low)
        new = new[new]
        if (new == lab).all():
            return lab[wt[:, 0]]
        lab = new


def find_cloth(pos, tris):
    ids = shells(pos, tris)
    for i, n in zip(*np.unique(ids, return_counts=True)):
        if n < MIN_TRIS:
            continue
        p = pos[tris[ids == i]].reshape(-1, 3)
        lo, hi = p.min(0), p.max(0)
        if (lo < SEED).all() and (hi > SEED).all() and hi[1] - lo[1] < 0.6 and lo[1] > 1.5:
            return ids == i
    return np.zeros(len(tris), bool)


def unwrap(p, t):
    """Flatten the shell, cut at the back, with as little stretch as possible (as-rigid-as-possible). Returns (source vertex, triangles, metres uv)."""
    import scipy.sparse as sp
    from scipy.sparse.csgraph import connected_components, dijkstra
    from scipy.sparse.linalg import splu
    c = (p.min(0) + p.max(0)) / 2
    ang = np.arctan2(p[:, 0] - c[0], p[:, 2] - c[2])
    corner = ang[t]
    wraps = corner.max(1) - corner.min(1) > np.pi
    shift = wraps[:, None] & (corner < 0)
    key = t + shift * len(p)
    used, nt = np.unique(key, return_inverse=True)
    nt = nt.reshape(-1, 3)
    src = used % len(p)
    q = p[src]
    a = ang[src] + (used >= len(p)) * 2 * np.pi
    e = np.unique(np.sort(np.concatenate([nt[:, [0, 1]], nt[:, [1, 2]], nt[:, [2, 0]]]), 1), axis=0)
    g = sp.coo_matrix((np.linalg.norm(q[e[:, 0]] - q[e[:, 1]], axis=1), (e[:, 0], e[:, 1])), shape=(len(q),) * 2).tocsr()
    top = np.nonzero(q[:, 1] > np.interp(a, *_rim(a, q[:, 1])) - 0.01)[0]
    far = dijkstra(g, directed=False, indices=top, min_only=True)
    far[~np.isfinite(far)] = 0
    uv = np.stack([a * 0.18, far], 1)
    # rest shape of each triangle in its own plane
    x1, x2 = q[nt[:, 1]] - q[nt[:, 0]], q[nt[:, 2]] - q[nt[:, 0]]
    l1 = np.maximum(np.linalg.norm(x1, axis=1), 1e-7)
    ex = x1 / l1[:, None]
    px = (x2 * ex).sum(1)
    py = np.maximum(np.linalg.norm(x2 - ex * px[:, None], axis=1), 1e-7)
    rest = np.zeros((len(nt), 3, 2))
    rest[:, 1, 0], rest[:, 2, 0], rest[:, 2, 1] = l1, px, py
    # one winding for the flat map
    d1, d2 = uv[nt[:, 1]] - uv[nt[:, 0]], uv[nt[:, 2]] - uv[nt[:, 0]]
    if np.median(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]) < 0:
        rest[:, :, 1] *= -1
    cot, rows = [], []
    for k in range(3):
        i, j, o = k, (k + 1) % 3, (k + 2) % 3
        va, vb = rest[:, i] - rest[:, o], rest[:, j] - rest[:, o]
        w = (va * vb).sum(1) / np.maximum(np.abs(va[:, 0] * vb[:, 1] - va[:, 1] * vb[:, 0]), 1e-9)
        cot.append(np.clip(w, 0.05, 10) * 0.5)
        rows.append((nt[:, i], nt[:, j], rest[:, i] - rest[:, j]))
    n = len(q)
    L = sp.coo_matrix((n, n)).tocsr()
    for w, (i, j, _) in zip(cot, rows):
        L = L + sp.coo_matrix((np.r_[w, w, -w, -w], (np.r_[i, j, i, j], np.r_[i, j, j, i])), shape=(n, n)).tocsr()
    solve = splu((L + 1e-6 * sp.eye(n)).tocsc())
    for _ in range(120):
        S = np.zeros((len(nt), 2, 2))
        for w, (i, j, r) in zip(cot, rows):
            S += w[:, None, None] * (uv[i] - uv[j])[:, :, None] * r[:, None, :]
        U, _, V = np.linalg.svd(S)
        flip = np.linalg.det(U @ V) < 0
        U[flip, :, 1] *= -1
        R = U @ V
        rhs = 1e-6 * uv
        for w, (i, j, r) in zip(cot, rows):
            b = w[:, None] * np.einsum("nij,nj->ni", R, r)
            np.add.at(rhs, i, b)
            np.add.at(rhs, j, -b)
        uv = solve.solve(rhs)
    d1, d2 = uv[nt[:, 1]] - uv[nt[:, 0]], uv[nt[:, 2]] - uv[nt[:, 0]]
    J = np.stack([d1, d2], 2) @ np.linalg.inv(np.stack([rest[:, 1], rest[:, 2]], 2))
    sv = np.linalg.svd(J, compute_uv=False)
    print("unwrap: %d pieces, stretch 5/50/95%%: %s" % (connected_components(g, directed=False)[0], np.percentile(sv, [5, 50, 95]).round(2)))
    return src, nt, uv


def _rim(a, y):
    bins = np.linspace(a.min(), a.max(), 33)
    k = np.clip(np.digitize(a, bins) - 1, 0, 31)
    return (bins[:-1] + bins[1:]) / 2, np.array([y[k == b].max() if (k == b).any() else y.max() for b in range(32)])


def creases(p, t):
    """0..1 light per vertex: folds that sink in are darker, crests stay full."""
    inv, wp, nb, wt = m2.weld(p, t)
    fn = np.cross(wp[wt[:, 1]] - wp[wt[:, 0]], wp[wt[:, 2]] - wp[wt[:, 0]])
    vn = np.zeros_like(wp)
    for k in range(3):
        np.add.at(vn, wt[:, k], fn)
    vn /= np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-9)
    if np.median((vn * (wp - wp.mean(0)))[:, [0, 2]].sum(1)) < 0:
        vn = -vn
    smooth = wp.copy()
    for _ in range(6):
        smooth = np.array([smooth[n].mean(0) if len(n) else smooth[i] for i, n in enumerate(nb)])
    depth = ((smooth - wp) * vn).sum(1)
    for _ in range(1):
        depth = np.array([(depth[i] + depth[n].mean()) / 2 if len(n) else depth[i] for i, n in enumerate(nb)])
    lo, hi = np.percentile(depth, [6, 94])
    lit = 1 - np.clip((depth - lo) / (hi - lo), 0, 1)
    lit = lit * lit * (3 - 2 * lit)
    return (CREASE + (1 - CREASE) * lit)[inv]


def noise(rng, scale):
    """Tiling noise, unit spread."""
    f = np.fft.fftfreq(TEX) * TEX
    r = np.hypot(*np.meshgrid(f, f))
    n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((TEX, TEX))) * np.exp(-(r / scale) ** 2)).real
    return (n - n.mean()) / n.std()


def sheet_red(sheet):
    s = np.asarray(sheet.convert("RGB").crop(SHEET_BOX), float) / 255
    px = s.reshape(-1, 3)
    px = px[(px[:, 0] > 0.35) & (px[:, 0] > 2.2 * px[:, 1:].max(1))]
    return np.median(px, 0)


def cloth(red):
    rng = np.random.default_rng(7)
    y, x = np.mgrid[0:TEX, 0:TEX] / TEX
    thread = 0.5 * np.sin(2 * np.pi * 128 * x) * np.sin(2 * np.pi * 128 * y)
    light = 1 + 0.07 * noise(rng, 5) + 0.06 * noise(rng, 60) + 0.06 * thread
    # a faint tone-on-tone print: rings with a dot, staggered
    cells = 6
    row = np.floor(y * cells)
    dx = (x * cells + 0.5 * (row % 2)) % 1 - 0.5
    dy = (y * cells) % 1 - 0.5
    r = np.hypot(dx, dy)
    mark = np.exp(-((r - 0.22) / 0.035) ** 2) + np.exp(-(r / 0.07) ** 2)
    light *= 1 - 0.16 * mark
    img = red[None, None] * light[..., None]
    img[..., 1:] += 0.02 * (light[..., None] - 1)
    out = io.BytesIO()
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(out, "JPEG", quality=88)
    return out.getvalue()


def write(path, d, j, off, prims, images):
    """Rebuild the GLB: prims are (attributes, indices, material) of mesh 0; images are appended."""
    keep = {}
    for mesh in j["meshes"][1:]:
        for pr in mesh["primitives"]:
            for i in list(pr["attributes"].values()) + [pr["indices"]]:
                keep[i] = 1
    for an in j.get("animations", []):
        for s in an["samplers"]:
            keep[s["input"]] = keep[s["output"]] = 1
    for sk in j.get("skins", []):
        if "inverseBindMatrices" in sk:
            keep[sk["inverseBindMatrices"]] = 1
    acc, views, blob = [], [], bytearray()

    def view(chunk, extra=None):
        while len(blob) % 4:
            blob.append(0)
        views.append({**(extra or {}), "buffer": 0, "byteOffset": len(blob), "byteLength": len(chunk)})
        blob.extend(chunk)
        return len(views) - 1

    vmap = {}

    def old_view(i):
        if i not in vmap:
            bv = j["bufferViews"][i]
            s = off + bv.get("byteOffset", 0)
            vmap[i] = view(d[s:s + bv["byteLength"]], {k: v for k, v in bv.items() if k not in ("buffer", "byteOffset", "byteLength")})
        return vmap[i]

    amap = {}
    for i in sorted(keep):
        a = dict(j["accessors"][i])
        a["bufferView"] = old_view(a["bufferView"])
        amap[i] = len(acc)
        acc.append(a)
    for im in j["images"]:
        im["bufferView"] = old_view(im["bufferView"])
    for name, data in images:
        j["images"].append({"bufferView": view(data), "mimeType": "image/jpeg", "name": name})
    for mesh in j["meshes"][1:]:
        for pr in mesh["primitives"]:
            pr["attributes"] = {k: amap[v] for k, v in pr["attributes"].items()}
            pr["indices"] = amap[pr["indices"]]
    for an in j.get("animations", []):
        for s in an["samplers"]:
            s["input"], s["output"] = amap[s["input"]], amap[s["output"]]
    for sk in j.get("skins", []):
        if "inverseBindMatrices" in sk:
            sk["inverseBindMatrices"] = amap[sk["inverseBindMatrices"]]
    code = {np.dtype(np.float32): 5126, np.dtype(np.uint16): 5123, np.dtype(np.uint8): 5121, np.dtype(np.uint32): 5125}

    def add(a, name):
        e = {"bufferView": view(a.tobytes(), {"target": 34963 if name == "indices" else 34962}), "componentType": code[a.dtype], "count": len(a),
             "type": {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4"}[a.shape[1]]}
        if name == "POSITION":
            e["min"], e["max"] = a.min(0).tolist(), a.max(0).tolist()
        if name == "COLOR_0" or (name == "WEIGHTS_0" and a.dtype != np.float32):
            e["normalized"] = True
        acc.append(e)
        return len(acc) - 1

    j["meshes"][0]["primitives"] = [{"attributes": {k: add(v, k) for k, v in at.items()},
                                     "indices": add(t.reshape(-1, 1).astype(np.uint16 if t.max() < 65535 else np.uint32), "indices"),
                                     "material": mat} for at, t, mat in prims]
    j["accessors"], j["bufferViews"] = acc, views
    while len(blob) % 4:
        blob.append(0)
    j["buffers"][0]["byteLength"] = len(blob)
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js
                + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


def image(d, j, off, i):
    bv = j["bufferViews"][j["images"][i]["bufferView"]]
    s = off + bv.get("byteOffset", 0)
    return Image.open(io.BytesIO(d[s:s + bv["byteLength"]])).convert("RGB")


def check(d, j, off):
    prims = j["meshes"][0]["primitives"]
    names = [m["name"] for m in j["materials"]]
    res = []
    at = prims[0]["attributes"]
    left = find_cloth(m2.accessor(d, j, off, at["POSITION"])[0], m2.accessor(d, j, off, prims[0]["indices"])[0].reshape(-1, 3).astype(np.int64))
    res.append(("no bandana cloth is left on the body sheet: %d triangles" % left.sum(), left.sum() == 0))
    own = [p for p in prims if names[p["material"]] == MATERIAL]
    n = j["accessors"][own[0]["indices"]]["count"] // 3 if own else 0
    res.append(("the bandana is one surface of its own: %d triangles" % n, len(own) == 1 and n >= MIN_TRIS))
    if own:
        tex_i = j["materials"][own[0]["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
        tex = np.asarray(image(d, j, off, j["textures"][tex_i]["source"]), float) / 255
        uv = m2.accessor(d, j, off, own[0]["attributes"]["TEXCOORD_0"])[0]
        t = m2.accessor(d, j, off, own[0]["indices"])[0].reshape(-1, 3).astype(np.int64)
        c = np.concatenate([m2.sample(tex, (uv[t] * np.array(b)[None, :, None]).sum(1) % 1.0) for b in m2.BARY])
        red = c[:, 0] > RED_RATIO * c[:, 1:].max(1)
        res.append(("every sample of the cloth is red: %.2f%%" % (100 * red.mean()), red.all()))
        lum = c @ [0.3, 0.59, 0.11]
        res.append(("the cloth is even: spread %.2f of its mean" % (lum.std() / lum.mean()), lum.std() / lum.mean() <= SPREAD_MAX))
    else:
        res += [("every sample of the cloth is red", False), ("the cloth is even", False)]
    for text, ok in res:
        print("[%s] %s" % ("PASS" if ok else "FAIL", text))
    bad = sum(not ok for _, ok in res)
    print("EP2_BANDANA: %d checks, %d FAIL" % (len(res), bad))
    return 1 if bad else 0


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else m2.GLB
    d, j, off = m2.read(path)
    if "--check" in sys.argv:
        return check(d, j, off)
    prims = j["meshes"][0]["primitives"]
    if len(prims) > 1:
        print("the bandana already has its own surface")
        return 0
    at = {k: m2.accessor(d, j, off, i)[0] for k, i in prims[0]["attributes"].items()}
    tris = m2.accessor(d, j, off, prims[0]["indices"])[0].reshape(-1, 3).astype(np.int64)
    mask = find_cloth(at["POSITION"], tris)
    if mask.sum() < MIN_TRIS:
        raise SystemExit("bandana shell not found")

    def subset(sel):
        v, t = np.unique(tris[sel], return_inverse=True)
        return {k: a[v] for k, a in at.items()}, t.reshape(-1, 3)

    body, bt = subset(~mask)
    c, ct = subset(mask)
    # one vertex per position, so the unwrap has no old cuts in it
    inv, wp, _, wt = m2.weld(c["POSITION"], ct)
    first = np.zeros(len(wp), np.int64)
    first[inv[::-1]] = np.arange(len(inv))[::-1]
    solid = (wt[:, 0] != wt[:, 1]) & (wt[:, 1] != wt[:, 2]) & (wt[:, 2] != wt[:, 0])
    wt = wt[solid]
    light = creases(wp, wt)
    src, t, uv = unwrap(wp, wt)
    new = {k: a[first[src]] for k, a in c.items()}
    new["TEXCOORD_0"] = (uv / TILE_M).astype(np.float32)
    grey = (np.clip(light[src], 0, 1) * 255).round().astype(np.uint8)
    new["COLOR_0"] = np.stack([grey, grey, grey, np.full_like(grey, 255)], 1)
    red = sheet_red(image(d, j, off, 0))
    print("sheet red", (red * 255).round(), "cloth: %d triangles, %d vertices" % (len(t), len(src)))
    j["textures"].append({"sampler": 0, "source": len(j["images"])})
    j["materials"].append({"name": MATERIAL, "doubleSided": True, "pbrMetallicRoughness": {
        "baseColorTexture": {"index": len(j["textures"]) - 1}, "metallicFactor": 0, "roughnessFactor": 0.9}})
    write(path, d, j, off, [(body, bt, prims[0]["material"]), (new, t, len(j["materials"]) - 1)], [(IMAGE, cloth(red * DEEPEN))])
    return 0


if __name__ == "__main__":
    sys.exit(main())
