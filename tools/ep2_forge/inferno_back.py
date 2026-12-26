#!/usr/bin/env python3
"""Inferno's sides, top and back are made of what his front shows: brass helmet, horn, fur, leather, denim.

He is painted by a front projection of the T-pose sheet, so any face that does not look at the sheet smears it into stripes. Those faces get
their own surface: a neutral tiling grain times a colour per vertex, taken from the front of the same part. Bare skin on the torso takes the
sheet's fur patch. The harness is told from skin by its sculpted edges. Shape, skin weights and clips stay.

  python3 tools/ep2_forge/inferno_back.py [glb] --check     # the gate (EP2_BACK), numpy + PIL
  python3 tools/ep2_forge/inferno_back.py [glb]             # rewrite in place, after inferno_bandana.py (needs scipy)
"""
import io
import sys

import numpy as np
from PIL import Image, ImageFilter

import fix_inferno_shoulder_m2 as m2
import inferno_bandana as ib

MATERIAL = "InfernoBack"
IMAGE = "back_grain"
TEX = 256
TILE_M = 0.16                       # metres of surface per grain tile
GRAIN_MEAN = 0.80                   # average of the grain, divided out of the colours
FRONT = 0.30                        # a face looking at the sheet at least this much keeps the sheet
EDGE_DEG = 38.0                     # a sharper fold than this parts the harness from the skin
HEAD_Y = 1.93                       # above: face, ears and neck fur
HAT_Y = 2.10                        # shells wholly above: helmet, band, rivets, horns
KNEE_Y = 0.45                       # trousers and gear above this are repainted
LEATHER = np.array([0.27, 0.145, 0.075])
BAND = np.array([0.20, 0.115, 0.065])
HELMET_TINT = np.array([1.42, 0.92, 0.44])   # worn brass, unit luminance
BRASS = np.array([0.50, 0.34, 0.14])
FUR = np.array([0.050, 0.040, 0.036])
BELT_Y = 1.20                       # his belt is part of the trousers shell above this
CHEEK_Z = 0.24                      # face fur further back than this is repainted: the sheet has smoke there
HIDE_MAX = 0.16                     # brightest fur on the neck (keeps cigar smoke out)
SMEAR = 3.0                         # sheet picture stretched more than this is a stripe
STRIPES_MAX = 0.02                  # share of the rear surface that may still be stripes


def linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((np.maximum(c, 0) + 0.055) / 1.055) ** 2.4)


def screen(c):
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 0) ** (1 / 2.4) - 0.055)


def face_normals(pos, tris):
    n = np.cross(pos[tris[:, 1]] - pos[tris[:, 0]], pos[tris[:, 2]] - pos[tris[:, 0]]).astype(np.float64)
    a = np.linalg.norm(n, axis=1)
    return n / np.maximum(a, 1e-12)[:, None], a / 2


def harness(pos, tris, torso, fn):
    """(all strap, the braces alone) of the torso shell: flood over soft edges, the largest flood is skin, small ones join their neighbours."""
    ids = np.nonzero(torso)[0]
    inv = np.unique(np.round(pos / 1e-5).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
    w = inv[tris[ids]]
    e = np.sort(np.concatenate([w[:, [0, 1]], w[:, [1, 2]], w[:, [2, 0]]]), 1)
    owner = np.tile(np.arange(len(ids)), 3)
    order = np.lexsort((e[:, 1], e[:, 0]))
    e, owner = e[order], owner[order]
    same = (e[1:] == e[:-1]).all(1)
    a, b = owner[:-1][same], owner[1:][same]
    soft = (fn[ids[a]] * fn[ids[b]]).sum(1) > np.cos(np.radians(EDGE_DEG))
    lab = np.arange(len(ids))
    while True:
        new = lab.copy()
        np.minimum.at(new, a[soft], lab[b[soft]])
        np.minimum.at(new, b[soft], lab[a[soft]])
        new = new[new]
        if (new == lab).all():
            break
        lab = new
    names, count = np.unique(lab, return_counts=True)
    big = names[np.argsort(-count)[:2]]
    kind = np.full(len(lab), -1)                 # 0 skin, 1 strap
    kind[lab == big[0]], kind[lab == big[1]] = 0, 1
    for _ in range(12):
        todo = np.unique(lab[kind < 0])
        if not len(todo):
            break
        votes = np.zeros((len(lab), 2))
        for x, y in ((a, b), (b, a)):
            k = kind[y] >= 0
            np.add.at(votes, (lab[x[k]], kind[y[k]]), 1)
        for i in todo:
            if votes[i].sum():
                kind[lab == i] = int(votes[i, 1] >= votes[i, 0])
    out, brace = np.zeros(len(tris), bool), np.zeros(len(tris), bool)
    out[ids[kind == 1]] = True
    brace[ids[lab == big[1]]] = True
    return out, brace


def parts(pos, tris):
    """What each triangle is: 'horn', 'hat', 'head', 'skin', 'strap', 'gear' (small shells on the torso and belt), 'belt',
    'legs', or '' (left alone); the shell ids, the face normals and the braces."""
    fn, _ = face_normals(pos, tris)
    sh = ib.shells(pos, tris)
    c = pos[tris].mean(1)
    kind = np.full(len(tris), "", dtype=object)
    ids, count = np.unique(sh, return_counts=True)
    torso = sh == ids[np.argmax(count)]
    legs = sh == ids[np.argsort(-count)[1]]
    strap, brace = harness(pos, tris, torso, fn)
    kind[torso] = "skin"
    kind[torso & (c[:, 1] > HEAD_Y) & ~strap] = "head"
    kind[strap] = "strap"
    kind[legs & (c[:, 1] > KNEE_Y)] = "legs"
    kind[legs & (c[:, 1] > BELT_Y)] = "belt"
    for i in ids:
        m = sh == i
        if torso[m][0] or legs[m][0]:
            continue
        p = pos[tris[m]].reshape(-1, 3)
        lo, hi = p.min(0), p.max(0)
        if hi[1] > 2.36 and hi[0] - lo[0] > 0.2:
            kind[m] = "horn"
        elif lo[1] > HAT_Y:
            size = hi - lo
            kind[m] = "rivet" if size.max() < 0.04 else "band" if hi[1] < 2.26 and size[1] < 0.11 and hi[2] < 0.43 else "hat"
        elif lo[1] > KNEE_Y and hi[1] < 2.0 and abs(p[:, 0].mean() + 0.04) < 0.40 and not (hi[1] > 1.35 and abs(p[:, 0].mean() + 0.04) > 0.33):
            kind[m] = "gear"
    return kind, sh, fn, brace


def stretch(pos, uv, tris):
    """How far the sheet is pulled across each triangle: longest metre per uv, against the sheet's own scale."""
    e1, e2 = pos[tris[:, 1]] - pos[tris[:, 0]], pos[tris[:, 2]] - pos[tris[:, 0]]
    l1 = np.maximum(np.linalg.norm(e1, axis=1), 1e-9)
    px = (e1 * e2).sum(1) / l1
    py = np.maximum(np.linalg.norm(np.cross(e1, e2), axis=1) / l1, 1e-9)
    d1, d2 = uv[tris[:, 1]] - uv[tris[:, 0]], uv[tris[:, 2]] - uv[tris[:, 0]]
    J = np.stack([d1 / l1[:, None], (d2 - d1 * (px / l1)[:, None]) / py[:, None]], 2)
    return m2.SCALE / np.maximum(np.linalg.svd(J, compute_uv=False)[:, 1], 1e-9)


def grain():
    rng = np.random.default_rng(11)

    def noise(scale, squash=1.0):
        f = np.fft.fftfreq(TEX) * TEX
        fx, fy = np.meshgrid(f, f)
        n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((TEX, TEX))) * np.exp(-(np.hypot(fx * squash, fy) / scale) ** 2)).real
        return (n - n.mean()) / n.std()

    g = GRAIN_MEAN * (1 + 0.05 * noise(5) + 0.05 * noise(30) + 0.07 * noise(110))
    g = np.clip(g, 0.3, 1)
    img = np.stack([g, g * 0.99, g * 0.97], 2)
    out = io.BytesIO()
    Image.fromarray((img * 255).astype(np.uint8)).save(out, "JPEG", quality=86)
    return out.getvalue()


def fill(sheet):
    """True where the sheet is background fill: stripes, flat along one axis over a whole block."""
    g = np.asarray(sheet.convert("RGB"), float).max(2)
    h = g.shape[0] // 8
    b = g.reshape(h, 8, h, 8)
    flat = np.minimum(b.std(1).mean(2), b.std(3).mean(1)) < 1.6
    n = np.zeros((h, h))
    pad = np.pad(flat, 2, mode="edge")
    for y in range(5):
        for x in range(5):
            n += pad[y:y + h, x:x + h]
    return (n >= 15).repeat(8, 0).repeat(8, 1)[..., None].astype(float)


def soft_normals(pos, tris, fn):
    """Triangle normals smoothed over their neighbours."""
    inv = np.unique(np.round(pos / 1e-5).astype(np.int64), axis=0, return_inverse=True)[1].ravel()[tris]
    v = fn.copy()
    for _ in range(4):
        s = np.zeros((inv.max() + 1, 3))
        n = np.zeros(inv.max() + 1)
        for k in range(3):
            np.add.at(s, inv[:, k], v)
            np.add.at(n, inv[:, k], 1)
        v = (s / np.maximum(n, 1)[:, None])[inv].mean(1)
    return v


def box_uv(p, fn):
    """Lay the grain on each triangle from the axis it faces."""
    ax = np.abs(fn).argmax(1)
    pick = np.array([[2, 1], [0, 2], [0, 1]])[ax]
    return np.take_along_axis(p, pick[:, None, :].repeat(3, 1), 2) / TILE_M


def colours(kind, sh, pos, uv, tris, fn, sheet, new):
    """sRGB colour at each corner of the new triangles, from the front of the same material."""
    from scipy.spatial import cKDTree
    soft = np.asarray(sheet.filter(ImageFilter.GaussianBlur(7)), float) / 255
    p = pos[tris].astype(np.float64)
    out = np.zeros((len(tris), 3, 3))
    front = (fn[:, 2] > 0.55) & (stretch(pos, uv, tris) < 2.5)
    c = p.mean(1)
    col = m2.sample(soft, uv[tris].mean(1))
    lum = col @ [0.3, 0.59, 0.11]

    def spread(kinds, src, k, sigma, ids, squash):
        src = src & np.isin(kind, kinds)
        q = p[ids].reshape(-1, 3) * squash
        d, i = cKDTree(c[src] * squash).query(q, k=min(k, src.sum()))
        w = np.exp(-((d - d[:, :1]) / sigma) ** 2)
        return ((col[src][i] * w[..., None]).sum(1) / w.sum(1)[:, None]).reshape(-1, 3, 3)

    for name, k, sigma, squash in (("horn", 12, 0.03, [1, 1, 0.3]), ("hat", 24, 0.05, [1, 1, 0.3]), ("legs", 40, 0.07, [1, 1, 0.8])):
        ids = np.nonzero(new & (kind == name))[0]
        ok = front & (lum > (0.03 if name == "horn" else 0.06))
        if name == "hat":
            ok &= (lum < 0.50) & (c[:, 2] < 0.43)          # not the lamp's glow
        if name == "legs":
            ok &= (col.max(1) - col.min(1) < 0.18) & (c[:, 1] < BELT_Y - 0.06)   # denim, not the gear painted over it
        out[ids] = spread([name], ok, k, sigma, ids, np.array(squash))
        if name == "hat":
            out[ids] = np.clip(out[ids] @ [0.3, 0.59, 0.11], 0.16, 0.34)[..., None] * HELMET_TINT
    # his fur is taken from his right cheek for both sides: the sheet has cigar smoke over his left
    ids = np.nonzero(new & (kind == "head"))[0]
    mirror = p.copy()
    mid = -0.04
    mirror[..., 0] = mid - np.abs(mirror[..., 0] - mid)
    keep, p = p, mirror
    fur = spread(["head"], front & (c[:, 0] < mid - 0.02) & (lum < HIDE_MAX) & (col[:, 0] < col[:, 2] + 0.10), 30, 0.05, ids, np.array([1, 1, 0.3]))
    p = keep
    low = np.clip((p[ids][..., 1] - 1.98) / 0.14, 0, 1)[..., None]
    out[ids] = np.minimum(fur, HIDE_MAX) * low + FUR * (1 - low)
    out[new & (kind == "strap")] = LEATHER
    out[new & (kind == "belt")] = LEATHER * 0.85
    out[new & (kind == "band")] = BAND
    out[new & (kind == "rivet")] = BRASS
    good = (stretch(pos, uv, tris) < SMEAR) & (m2.sample(fill(sheet), uv[tris].mean(1))[:, 0] < 0.5)
    for i in np.unique(sh[new & (kind == "gear")]):
        m = sh == i
        own = col[m & good].mean(0) if (m & good).sum() > 8 else LEATHER
        out[m & new] = 0.5 * own + 0.5 * LEATHER
    return out


def brass_gear(pos, tris, sh, kind):
    """Buckles and rings: the small open frames that sit on the harness, not his necklace."""
    out = np.zeros(len(tris), bool)
    for i in np.unique(sh[kind == "gear"]):
        m = sh == i
        p = pos[tris[m]].reshape(-1, 3)
        size = p.max(0) - p.min(0)
        area = face_normals(pos, tris[m])[1].sum()
        if p[:, 1].mean() > 1.45 and area < 0.9 * size[0] * size[1] * 2 and 0.05 < size.max() < 0.16 and (p[:, 2].mean() < 0 or abs(p[:, 0].mean() + 0.04) > 0.14):
            out |= m
    return out


def striped(tex, fills, pos, uv, tris, rear):
    """Rear triangles whose picture is pulled into stripes and is not plain fur."""
    s = stretch(pos, uv, tris) > SMEAR
    idx = np.nonzero(rear)[0]
    top = np.zeros(len(tris))
    for b in m2.BARY:
        c = m2.sample(tex, (uv[tris[idx]] * np.array(b)[None, :, None]).sum(1))
        top[idx] = np.maximum(top[idx], c.max(1))
    return rear & (top > 0.13) & (s | m2.stretched(pos, uv, tris, rear) | (m2.sample(fills, uv[tris].mean(1))[:, 0] > 0.5))


def prim_arrays(d, j, off, pr):
    return ({k: m2.accessor(d, j, off, i)[0] for k, i in pr["attributes"].items()},
            m2.accessor(d, j, off, pr["indices"])[0].reshape(-1, 3).astype(np.int64))


def check(d, j, off):
    names = [m["name"] for m in j["materials"]]
    prims = j["meshes"][0]["primitives"]
    at, tris = prim_arrays(d, j, off, prims[0])
    own = [p for p in prims if names[p["material"]] == MATERIAL]
    pos, uv = at["POSITION"], at["TEXCOORD_0"]
    _, area = face_normals(pos, tris)
    fn, _ = face_normals(pos, tris)
    c = pos[tris].mean(1)
    zone = (fn[:, 2] < 0.0) & (c[:, 1] > KNEE_Y) & (np.abs(c[:, 0] + 0.04) < 0.24)
    hat = (fn[:, 2] < 0.0) & (c[:, 1] > HAT_Y + 0.04)
    tex, fills = m2.texture(d, j, off), fill(ib.image(d, j, off, 0))
    total = area[zone].sum()
    if own:
        oa, ot = prim_arrays(d, j, off, own[0])
        total += face_normals(oa["POSITION"], ot)[1].sum()
    bad = striped(tex, fills, pos, uv, tris, zone)
    share = area[bad].sum() / total
    hat_bad = striped(tex, fills, pos, uv, tris, hat)
    n = len(ot) if own else 0
    res = [("the rear has one surface of its own: %d triangles" % n, len(own) == 1 and n > 3000),
           ("stripes left on his back: %.1f%% of the surface" % (100 * share), share <= STRIPES_MAX),
           ("stripes left on the back of the helmet and horns: %d triangles" % hat_bad.sum(), hat_bad.sum() == 0)]
    for text, ok in res:
        print("[%s] %s" % ("PASS" if ok else "FAIL", text))
    fails = sum(not ok for _, ok in res)
    print("EP2_BACK: %d checks, %d FAIL" % (len(res), fails))
    return 1 if fails else 0


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else m2.GLB
    d, j, off = m2.read(path)
    if "--check" in sys.argv:
        return check(d, j, off)
    names = [m["name"] for m in j["materials"]]
    prims = j["meshes"][0]["primitives"]
    if any(names[p["material"]] == MATERIAL for p in prims):
        print("his back already has its own surface")
        return 0
    at, tris = prim_arrays(d, j, off, prims[0])
    others = [prim_arrays(d, j, off, p) + (p["material"],) for p in prims[1:]]
    pos, uv = at["POSITION"], at["TEXCOORD_0"].copy()
    tex = m2.texture(d, j, off)
    kind, sh, fn, brace = parts(pos, tris)
    side = fn[:, 2] < FRONT
    c = pos[tris].mean(1)
    st = stretch(pos, uv, tris)
    sheet = ib.image(d, j, off, 0)
    bad = (st > SMEAR) | (m2.sample(fill(sheet), uv[tris].mean(1))[:, 0] > 0.5)
    soft = soft_normals(pos, tris, fn)
    new = side & np.isin(kind, ["horn", "hat", "band", "rivet"])
    new |= (kind == "head") & ((c[:, 2] < CHEEK_Z) | (soft[:, 2] < 0.12))
    new |= (kind == "legs") & (soft[:, 2] < 0.15)
    new |= (kind == "belt") & side
    _, area = face_normals(pos, tris)
    metal = brass_gear(pos, tris, sh, kind)
    for i in np.unique(sh[kind == "gear"]):
        m = sh == i
        rim = m & side
        if pos[tris[m]][..., 2].max() < 0.12:             # wholly on his back: the sheet never shows it
            new |= m
        elif area[rim & bad].sum() > 0.4 * area[rim].sum():
            new |= rim                                     # all its sides or none, so a pouch never mixes the two
    new |= metal
    chest = (c[:, 2] > 0.2) & (c[:, 1] < 1.72)            # the bandolier keeps the sheet where it shows it
    new |= brace | ((kind == "strap") & ~(chest & ~side))
    print({k: int((new & (kind == k)).sum()) for k in np.unique(kind) if k})

    rgb = colours(kind, sh, pos, uv, tris, fn, sheet, new)
    rgb[new & metal] = BRASS
    ids = np.nonzero(new)[0]
    corner = pos[tris[ids]].astype(np.float64)
    lay = soft.copy()
    for i in np.unique(sh[new & np.isin(kind, ["gear", "band", "rivet"])]):                          # a small part is laid out from one side: fewer split vertices
        lay[sh == i] = np.abs(fn[sh == i]).mean(0)
    guv = box_uv(corner, lay[ids]).reshape(-1, 2).astype(np.float32)
    # the Compatibility renderer reads vertex colour as sRGB, so it is stored that way
    lin = np.clip(screen(linear(rgb[ids]) / linear(np.array(GRAIN_MEAN))), 0, 1).reshape(-1, 3)
    c4 = np.concatenate([(lin * 65535).round().astype(np.uint16), np.full((len(lin), 1), 65535, np.uint16)], 1)
    src = tris[ids].ravel()
    # share vertices that agree in everything
    key = np.concatenate([src[:, None], np.round(guv * 4096).astype(np.int64), c4.astype(np.int64)], 1)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    back = {k: a[src[first]] for k, a in at.items()}
    back["TEXCOORD_0"], back["COLOR_0"] = guv[first], c4[first]
    bt = inv.reshape(-1, 3)

    # bare skin on the torso that shows anything but fur goes to the fur patch, laid out by width and height
    rest = tris[~new]
    skin = (kind[~new] == "skin") & (fn[~new, 2] < FRONT) & (pos[rest].mean(1)[:, 1] > 1.0)
    look = np.zeros(len(rest))
    for b in m2.BARY:
        look[skin] = np.maximum(look[skin], m2.sample(tex, (uv[rest[skin]] * np.array(b)[None, :, None]).sum(1)).max(1))
    move = skin & (look > 0.13)
    print("torso skin moved to fur: %d triangles" % move.sum())
    vs, vi = np.unique(rest[move], return_inverse=True)
    fuv = m2.planar(pos[vs][:, [0, 1, 1]].astype(np.float64), "Right", (0.0, 1.4)).astype(np.float32)
    rest = rest.copy()
    rest[move] = len(pos) + vi.reshape(-1, 3)
    full = {k: np.concatenate([a, a[vs]]) for k, a in at.items()}
    full["TEXCOORD_0"] = np.concatenate([uv, fuv]).astype(np.float32)
    used, rt = np.unique(rest, return_inverse=True)
    body = {k: a[used] for k, a in full.items()}

    j["textures"].append({"sampler": 0, "source": len(j["images"])})
    j["materials"].append({"name": MATERIAL, "doubleSided": True, "pbrMetallicRoughness": {
        "baseColorTexture": {"index": len(j["textures"]) - 1}, "metallicFactor": 0, "roughnessFactor": 0.78}})
    ib.write(path, d, j, off, [(body, rt.reshape(-1, 3), prims[0]["material"])] + others + [(back, bt, len(j["materials"]) - 1)], [(IMAGE, grain())])
    print("rear surface: %d triangles, %d vertices" % (len(bt), len(first)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
