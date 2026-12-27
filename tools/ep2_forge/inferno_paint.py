#!/usr/bin/env python3
"""Inferno wears the founder's T-pose picture: his front shows the picture itself, his sides and back its own denim, fur, leather and brass.

Every triangle that squarely faces the picture, and is not hidden behind something in it, samples it directly. All others get a second
texture, baked here at the picture's own scale:
  * where the picture shows the same part (a trouser leg, a boot, a glove), the back carries that part's picture straight through him;
  * everywhere else the surface is grown from a clean patch of the same material in the picture, in the colour the picture has beside it.
Shape, skin weights, clips, bandana and mouth stay.

  python3 tools/ep2_forge/inferno_paint.py [glb]      # repaint in place (needs scipy and blender); safe to run again
  python3 tools/ep2_forge/inferno_look.py --check     # the gate (EP2_INFERNO_LOOK)
"""
import io
import os
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageFilter

import fix_inferno_shoulder_m2 as m2
import inferno_back as ibk
import inferno_bandana as ib

SRC = "design/ep2/inferno_paint/"
PICTURE = SRC + "tpose_founder.jpg"
TPOSE = SRC + "tpose_uv.npz"        # centre, corners and picture position of every triangle, from the first model painted with the picture
MATERIAL = ibk.MATERIAL
IMAGE = ibk.IMAGE
AT = np.array([[0.399, 0.0], [0.0, -0.4075]])   # picture position per metre, outside the arms
AT0 = np.array([0.5213, 0.9897])
SIZE = 2048
FACE = 0.45                         # faces the picture at least this much: shows it directly
FADE = 0.12                         # below this the picture is gone
MID_X = -0.023
PX_M = 2048 * 0.40                  # picture pixels per metre
QUALITY = 90
PATCHES = {"denim": ([(1140, 1330, 1280, 1395), (770, 1412, 910, 1475), (955, 1115, 1020, 1180)], 44),
           "fur": ([(647, 452, 800, 527), (1248, 452, 1400, 527)], 60),
           "leather": ([(1226, 1172, 1285, 1255), (1320, 1160, 1355, 1240)], 24),
           "brass": ([(955, 130, 988, 170), (1074, 128, 1112, 172)], 24)}
SMOKE = (1085, 215, 1240, 400)      # the cigar smoke over his cheek and neck is not his fur
FUR_LUM = (0.10, 0.13)
FUR_EVEN = 0.6                      # how much of the painted light and shade on his bare fur is evened out; the hairs stay
LEATHER = np.array([0.24, 0.14, 0.092])
LEATHER_LUM = (0.10, 0.18)
HELMET_LUM = (0.20, 0.30)
THIGH_Y = (0.68, 0.76)              # above: the straps and pouches of the picture are real parts, so the seat is plain denim
FACE_Y = 1.85
FACE_Z = (0.26, 0.34)               # his face, muzzle and cigar this far forward always show the picture
LUM = np.array([0.3, 0.59, 0.11])


def corners(path):
    """Every triangle of the body mesh as (primitive, attributes at its corners)."""
    d, j, off = m2.read(path)
    out = []
    for p in j["meshes"][0]["primitives"]:
        at, tris = ibk.prim_arrays(d, j, off, p)
        out.append((p["material"], at, tris))
    return d, j, off, out


def picture():
    return Image.open(PICTURE).convert("RGB")


def grown(im):
    """The picture with the figure's own edge colours carried out over the white background, and the solid-figure mask."""
    from scipy.ndimage import binary_erosion, binary_fill_holes, distance_transform_edt, label
    a = np.asarray(im, float) / 255
    white = a.min(2) > 0.90
    lab, _ = label(white)
    edge = np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])
    sizes = np.bincount(lab.ravel())
    out = np.isin(lab, edge[edge > 0]) | (white & (sizes[lab] > 1500))
    solid = binary_erosion(~out, iterations=5)
    idx = distance_transform_edt(~solid, return_distances=False, return_indices=True)
    return a[idx[0], idx[1]], solid


def tpose(pos, kind):
    """Picture position of each triangle corner."""
    from scipy.spatial import cKDTree
    z = np.load(TPOSE)
    c0, p0, u0 = z["centre"].astype(float), z["corner"].astype(float), z["uv"].astype(float)
    dist, i = cKDTree(c0).query(pos.mean(1))
    assert dist.max() < 0.03, "this is not the model the picture positions were taken from"
    k = np.linalg.norm(pos[:, :, None] - p0[i][:, None], axis=3).argmin(2)
    uv = np.take_along_axis(u0[i], k[:, :, None].repeat(2, 2), 1)
    flat = pos[..., :2] @ AT + AT0
    body = np.abs(pos[:, :, 0].mean(1) - MID_X) < 0.19
    plain = body | np.isin(kind, ["horn", "hat", "band", "rivet", "head", "legs", "belt", "gear", "cloth"]) | (pos[..., 1].max(1) < 0.8)
    near = np.linalg.norm(uv - flat, axis=2).max(1) < 0.02
    uv[plain | near] = flat[plain | near]
    return uv, ~(plain | near)


def weld(p):
    return np.unique(np.round(p.reshape(-1, 3) / 1e-5).astype(np.int64), axis=0, return_inverse=True)[1].reshape(-1, 3)


def smooth(v, w, inv):
    """Average a per-triangle value onto its corners, weighted."""
    n = inv.max() + 1
    s, t = np.zeros((n,) + v.shape[1:]), np.zeros(n)
    for k in range(3):
        np.add.at(s, inv[:, k], v * (w if v.ndim == 1 else w[:, None]))
        np.add.at(t, inv[:, k], w)
    return (s / (np.maximum(t, 1e-12) if v.ndim == 1 else np.maximum(t, 1e-12)[:, None]))[inv]


def raster(uv, size):
    """Yield (triangle, rows, cols, barycentric) of the pixels whose centre each triangle covers, slightly grown."""
    p = uv * size - 0.5
    lo = np.clip(np.floor(p.min(1)).astype(int), 0, size - 1)
    hi = np.clip(np.ceil(p.max(1)).astype(int), 0, size - 1)
    a, b, c = p[:, 0], p[:, 1], p[:, 2]
    den = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1])
    for i in np.nonzero(np.abs(den) > 1e-9)[0]:
        ys, xs = np.mgrid[lo[i, 1]:hi[i, 1] + 1, lo[i, 0]:hi[i, 0] + 1]
        ys, xs = ys.ravel(), xs.ravel()
        l0 = ((b[i, 1] - c[i, 1]) * (xs - c[i, 0]) + (c[i, 0] - b[i, 0]) * (ys - c[i, 1])) / den[i]
        l1 = ((c[i, 1] - a[i, 1]) * (xs - c[i, 0]) + (a[i, 0] - c[i, 0]) * (ys - c[i, 1])) / den[i]
        l2 = 1 - l0 - l1
        ok = (l0 > -1e-3) & (l1 > -1e-3) & (l2 > -1e-3)
        if ok.any():
            yield i, ys[ok], xs[ok], np.stack([l0[ok], l1[ok], l2[ok]], 1)


def front_part(uv, pos, part, facing):
    """Which part the picture shows at each of its pixels: the one nearest the viewer."""
    n = 1024
    depth, who = np.full((n, n), -9.0), np.full((n, n), -1)
    use = np.nonzero(facing > 0.02)[0]
    for i, y, x, b in raster(uv[use], n):
        z = b @ pos[use[i], :, 2]
        near = z > depth[y, x]
        depth[y[near], x[near]], who[y[near], x[near]] = z[near], part[use[i]]
    return who


def quilt(im, rects, block, size=640, seed=3):
    """A large sheet of one material: patches of it laid side by side, each cut along the line where it best matches its neighbours."""
    rng = np.random.default_rng(seed)
    src = []
    for r in rects:
        a = np.asarray(im.crop(r), float) / 255
        big = np.asarray(im.crop(r).filter(ImageFilter.GaussianBlur(16)), float) / 255
        src.append(np.clip(a * (big.mean((0, 1)) @ LUM) / np.maximum(big @ LUM, 0.02)[..., None], 0, 1))
    mean = np.mean([s.mean((0, 1)) for s in src], 0)
    src = [s * mean / s.mean((0, 1)) for s in src]
    lap = block // 3
    step = block - lap
    n = size // step + 1
    out = np.zeros((n * step + lap,) * 2 + (3,))

    def cut(err):
        cost = err.copy()
        for y in range(1, len(cost)):
            pad = np.pad(cost[y - 1], 1, constant_values=np.inf)
            cost[y] += np.minimum(np.minimum(pad[:-2], pad[1:-1]), pad[2:])
        m, x = np.zeros(err.shape), int(cost[-1].argmin())
        for y in range(len(cost) - 1, -1, -1):
            m[y, x:] = 1
            if y:
                lo = max(0, x - 1)
                x = lo + int(cost[y - 1, lo:x + 2].argmin())
        return m

    for gy in range(n):
        for gx in range(n):
            y, x = gy * step, gx * step
            old, best = out[y:y + block, x:x + block], []
            for _ in range(60):
                s = src[rng.integers(len(src))]
                sy, sx = rng.integers(s.shape[0] - block + 1), rng.integers(s.shape[1] - block + 1)
                c = s[sy:sy + block, sx:sx + block]
                e = ((c - old) ** 2).sum(2)
                best.append(((e[:lap].sum() if gy else 0) + (e[:, :lap].sum() if gx else 0), len(best), c, e))
            _, _, c, e = min(best[:60], key=lambda b: b[0])
            m = np.ones((block, block))
            if gx:
                m[:, :lap] *= cut(e[:, :lap])
            if gy:
                m[:lap] *= cut(e[:lap].T).T
            out[y:y + block, x:x + block] = c * m[..., None] + old * (1 - m[..., None])
    out = out[:size, :size]
    return out / (out.mean((0, 1)) @ LUM)


def bilinear(a, x, y):
    h, w = a.shape[:2]
    x, y = np.clip(x, 0, w - 1.001), np.clip(y, 0, h - 1.001)
    i, k = x.astype(int), y.astype(int)
    f, g = (x - i), (y - k)
    if a.ndim == 3:
        f, g = f[:, None], g[:, None]
    return (a[k, i] * (1 - f) + a[k, i + 1] * f) * (1 - g) + (a[k + 1, i] * (1 - f) + a[k + 1, i + 1] * f) * g


def grown_from(tile, p, nrm, turn):
    """The material tile laid on the surface from the three axes, blended by where it faces."""
    s = tile.shape[0]
    w = np.abs(nrm) ** 5 + 1e-9
    w /= w.sum(1)[:, None]
    out = np.zeros((len(p), 3))
    q = p * PX_M
    for k, (a, b, o) in enumerate(((2, 1, 91.0), (0, 2, 37.0), (0, 1, 173.0))):
        x, y = q[:, a] + o + 3 * s, -q[:, b] + o + 9 * s
        if turn:
            x, y = y, x
        fold = lambda v: np.where(np.mod(v, 2 * s) >= s, 2 * s - 1 - np.mod(v, 2 * s), np.mod(v, 2 * s))
        out += bilinear(tile, fold(x), fold(y)) * w[:, k:k + 1]
    return out


def material(kind, colour, cy):
    lum = colour @ LUM
    sat = colour.max(1) - colour.min(1)
    m = np.full(len(kind), "leather", dtype=object)
    m[np.isin(kind, ["skin", "head"])] = "fur"
    m[(kind == "legs")] = "denim"
    m[np.isin(kind, ["hat", "horn"])] = "brass"
    m[(kind == "rivet")] = "brass"
    m[(m == "leather") & (kind == "gear") & (lum > 0.34) & (sat > 0.15)] = "brass"
    return m


def main():
    from scipy.ndimage import binary_dilation, distance_transform_edt, gaussian_filter
    from scipy.spatial import cKDTree
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else m2.GLB
    d, j, off, prims = corners(path)
    names = [m["name"] for m in j["materials"]]
    body = [p for p in prims if names[p[0]] in ("InfernoNew", MATERIAL)]
    rest = [p for p in prims if names[p[0]] not in ("InfernoNew", MATERIAL)]
    keys = ["POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"]
    at = {k: np.concatenate([a[k][t].reshape((-1,) + a[k].shape[1:]) for _, a, t in body]) for k in keys}
    n = len(at["POSITION"]) // 3
    tris = np.arange(3 * n).reshape(-1, 3)
    kind, shell, fn, brace = ibk.parts(at["POSITION"], tris)
    pos = at["POSITION"].reshape(n, 3, 3).astype(float)
    # below the knee and on the forearms: the trouser shell is denim down to the boot
    legs_shell = np.bincount(shell[kind == "legs"]).argmax()
    cy = pos[..., 1].mean(1)
    kind[(shell == legs_shell) & (kind == "") & (cy > 0.20)] = "legs"
    kind[(shell == legs_shell) & (cy <= 0.20)] = "boot"
    kind[kind == ""] = "limb"
    uv, arm = tpose(pos, kind)

    area = ibk.face_normals(at["POSITION"], tris)[1]
    e1, e2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    faces = np.clip(-(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]) / 2 / (np.maximum(area, 1e-10) * 0.399 * 0.4075), -1, 1)
    inv = weld(pos)
    face_c = smooth(faces, area, inv)
    nrm_c = smooth(fn, area, inv)

    # the parts: a shell, and on the torso also skin / harness
    code = {k: i for i, k in enumerate(np.unique(kind))}
    group = {"strap": "strap", "skin": "skin", "head": "head"}
    part = shell * 8 + np.array([{"strap": 1, "head": 2, "belt": 3, "boot": 4}.get(k, 0) for k in kind])
    cloth = [p for p in rest if "TEXCOORD_0" in p[1] and names[p[0]] == ib.MATERIAL]
    cp = np.concatenate([a["POSITION"][t] for _, a, t in cloth]).astype(float)
    cuv = cp[..., :2] @ AT + AT0
    who = front_part(np.concatenate([uv, cuv]), np.concatenate([pos, cp]), np.concatenate([part, np.full(len(cp), -5)]),
                     np.concatenate([faces, np.full(len(cp), 0.5)]))
    im = picture()
    full, solid = grown(im)
    fur_px = np.isin(who, part[(kind == "skin")]).repeat(2, 0).repeat(2, 1) & (full.max(2) - full.min(2) < 0.10)
    ease_in = gaussian_filter(fur_px.astype(float), 3) * fur_px
    base = np.stack([gaussian_filter(full[..., k] * fur_px, 22) for k in range(3)], 2) @ LUM / np.maximum(gaussian_filter(fur_px.astype(float), 22), 1e-3)
    fur_mean = full[fur_px].mean(0)
    fur_mean = fur_mean / (fur_mean @ LUM)
    even = (np.mean(FUR_LUM) / np.maximum(base, 0.02)) ** FUR_EVEN
    full = np.clip(full * (1 + (np.clip(even, 0.4, 2.2) - 1) * ease_in)[..., None], 0, 1)
    pic8 = Image.fromarray((full * 255).round().astype(np.uint8))
    soft = np.asarray(pic8.filter(ImageFilter.GaussianBlur(9)), float) / 255
    good = solid.copy()
    good[SMOKE[1]:SMOKE[3], SMOKE[0]:SMOKE[2]] &= ~((full.min(2) > 0.13) & (full.max(2) - full.min(2) < 0.14))[SMOKE[1]:SMOKE[3], SMOKE[0]:SMOKE[2]]
    # a strap's edge that falls on his bare shoulder or arm in the picture is not his fur
    outer = np.abs((np.arange(2048) + 0.5) / 2048 - 0.512) > 0.10
    bare = np.isin(who, part[kind == "skin"]).repeat(2, 0).repeat(2, 1) & outer[None]
    good &= ~(binary_dilation(bare & (full.max(2) - full.min(2) > 0.11), iterations=2) & bare)

    def shown(u, pr):
        """The picture shows this very part here."""
        x, y = np.clip((u * 1024).astype(int), 0, 1023).T
        x2, y2 = np.clip((u * 2048).astype(int), 0, 2047).T
        return (who[y, x] == pr) & good[y2, x2]

    grid = np.array(m2._bary(4))
    seen = np.mean([shown(np.einsum("nij,i->nj", uv, b), part) for b in grid], 0)
    direct = (faces > FACE) & (face_c.min(1) > FACE * 0.8) & (seen > 0.70)
    print("shown straight from the picture: %d of %d triangles, %.2f of %.2f m2" % (direct.sum(), n, area[direct].sum(), area.sum()))

    # colour of each part beside the picture's edge
    src = (faces > 0.35) & (seen > 0.6)
    col = m2.sample(soft, uv.mean(1))
    centre = pos.mean(1)
    want = np.zeros((n, 3, 3))
    for k in np.unique(part[~direct]):
        ids = np.nonzero((part == k) & ~direct)[0]
        own = np.nonzero((part == k) & src)[0]
        kd = kind[ids[0]]
        if len(own) < 4 or area[own].sum() < 0.04 * area[part == k].sum():
            own = np.nonzero(src & np.isin(kind, ["gear", "strap", "belt"]) & (col @ LUM < 0.25) & (col[:, 0] - col[:, 2] > 0.05))[0]
            want[ids] = np.median(col[own], 0)
            continue
        if kd in ("legs",):
            own = own[(col[own].max(1) - col[own].min(1) < 0.24)]
        q = pos[ids].reshape(-1, 3) * [1, 1, 0.3]
        m = min(48, len(own))
        dist, i = cKDTree(centre[own] * [1, 1, 0.3]).query(q, k=m)
        if m == 1:
            dist, i = dist[:, None], i[:, None]
        w = np.exp(-((dist - dist[:, :1]) / 0.06) ** 2) * np.sqrt(area[own][i])
        want[ids] = np.exp((np.log(np.maximum(col[own][i], 0.004)) * w[..., None]).sum(1) / w.sum(1)[:, None]).reshape(-1, 3, 3)
    fur = np.isin(kind, ["skin", "head"])
    lum = want @ LUM
    f = np.clip(lum[fur], *FUR_LUM)
    want[fur] = f[..., None] * fur_mean
    hat = kind == "hat"
    tiles = {k: quilt(im, r, b) for k, (r, b) in PATCHES.items()}
    want[hat] = np.clip(lum[hat], *HELMET_LUM)[..., None] * tiles["brass"].mean((0, 1))
    metal = ibk.brass_gear(at["POSITION"], tris, shell, kind)
    want[metal] = ibk.BRASS
    mat = material(kind, want.mean(1), cy)
    mat[metal] = "brass"
    hide = (mat == "leather") & np.isin(kind, ["strap", "belt", "gear", "band"])
    tone = LEATHER / (LEATHER @ LUM)
    want[hide] = 0.5 * want[hide] + 0.5 * np.clip(want[hide] @ LUM, *LEATHER_LUM)[..., None] * tone
    # folds and seams are darker, worn edges lighter, as he is painted
    wn = inv.max() + 1
    vp, vn, near_p, cnt = np.zeros((wn, 3)), np.zeros((wn, 3)), np.zeros((wn, 3)), np.zeros(wn)
    vp[inv.ravel()], vn[inv.ravel()] = pos.reshape(-1, 3), nrm_c.reshape(-1, 3)
    for a, b2 in ((0, 1), (1, 2), (2, 0)):
        for x, y in ((a, b2), (b2, a)):
            np.add.at(near_p, inv[:, x], vp[inv[:, y]])
            np.add.at(cnt, inv[:, x], 1)
    lift = ((vp - near_p / cnt[:, None]) * vn).sum(1) / 0.006
    wear = np.where(np.isin(mat, ["fur"])[:, None], 1.0, np.exp(np.clip(lift, -1, 1) * 0.45)[inv])

    # flat map of everything the picture does not show
    ids = np.nonzero(~direct)[0]
    wu, wt = np.unique(inv[ids], return_inverse=True)
    wp = np.zeros((len(wu), 3))
    wp[wt.ravel()] = pos[ids].reshape(-1, 3)
    wt = wt.reshape(-1, 3)
    with tempfile.TemporaryDirectory() as tmp:
        np.savez(tmp + "/in.npz", p=wp, t=wt, all_p=np.concatenate([pos, cp]))
        here = os.path.dirname(os.path.abspath(__file__))
        run = subprocess.run(["blender", "-b", "--factory-startup", "-P", here + "/inferno_paint_unwrap.py", "--", tmp + "/in.npz", tmp + "/out.npz"],
                             capture_output=True, text=True)
        if not os.path.exists(tmp + "/out.npz"):
            raise SystemExit(run.stdout[-2000:] + run.stderr[-2000:])
        made = np.load(tmp + "/out.npz")
        flat, seen_out = made["uv"], made["open"]
    flat[..., 1] = 1 - flat[..., 1]
    print("never seen from outside: %d triangles, %.2f m2" % ((~seen_out).sum(), area[ids][~seen_out].sum()))

    if os.environ.get("INFERNO_TILES"):
        for k, t in tiles.items():
            Image.fromarray((np.clip(t * 0.2, 0, 1) * 255).astype(np.uint8)).save(os.environ["INFERNO_TILES"] + k + ".png")
    # how surely the picture shows each part, faded at the part's edges
    owner = np.full((SIZE, SIZE), -1)
    bary = np.zeros((SIZE, SIZE, 3))
    out_ids = np.nonzero(seen_out)[0]
    for i, y, x, b in raster(flat[seen_out], SIZE):
        owner[y, x], bary[y, x] = out_ids[i], b
    # an unseen triangle takes one texel of its own part
    centre_uv = flat[seen_out].mean(1)
    for k in np.unique(part[ids[~seen_out]]):
        a = np.nonzero(~seen_out & (part[ids] == k))[0]
        o = np.nonzero(part[ids[seen_out]] == k)[0]
        flat[a] = centre_uv[o[len(o) // 2] if len(o) else 0]
    ys, xs = np.nonzero(owner >= 0)
    t = ids[owner[ys, xs]]
    b = bary[ys, xs]
    mix = lambda v: (v[t] * (b if v.ndim == 2 else b[..., None])).sum(1)
    P, U, F, N, W = mix(pos), mix(uv), mix(face_c), mix(nrm_c), mix(want)
    W *= mix(wear)[:, None]
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
    out = np.zeros((len(t), 3))
    for k, tile in tiles.items():
        m = mat[t] == k
        c = grown_from(tile, P[m], N[m], k == "fur")
        grey = (c @ LUM)[:, None]
        tint = W[m] / np.maximum((W[m] @ LUM)[:, None], 0.01)
        mean = tile.mean((0, 1))
        hue = c / mean                                          # the grain, in the colour the picture has here
        keep = 1.0 if k in ("fur",) else 0.5
        out[m] = np.clip((keep * hue + (1 - keep) * grey) * tint * (W[m] @ LUM)[:, None], 0, 1)

    pr = part[t]
    # distance (picture pixels) into the area where the picture shows this part
    sure = np.zeros(len(t))
    for k in np.unique(pr):
        m = np.nonzero(pr == k)[0]
        mask = (who == k)
        if not mask.any():
            continue
        yy, xx = np.nonzero(mask)
        y0, y1, x0, x1 = max(yy.min() - 2, 0), yy.max() + 3, max(xx.min() - 2, 0), xx.max() + 3
        g = good[y0 * 2:y1 * 2:2, x0 * 2:x1 * 2:2]
        far = distance_transform_edt(mask[y0:y1, x0:x1][:g.shape[0], :g.shape[1]] & g)
        x, y = U[m, 0] * 1024 - x0, U[m, 1] * 1024 - y0
        inside = (x >= 0) & (y >= 0) & (x < far.shape[1] - 1) & (y < far.shape[0] - 1)
        sure[m[inside]] = np.clip(bilinear(far, x[inside], y[inside]) / 5.0, 0, 1)
    ease = lambda v, lo, hi: (lambda s: s * s * (3 - 2 * s))(np.clip((v - lo) / (hi - lo), 0, 1))
    front = np.maximum(ease(F, FADE, FACE), ease(P[:, 2], *FACE_Z) * (P[:, 1] > FACE_Y))
    through = ease(-F, 0.25, 0.60) * np.isin(kind[t], ["legs", "boot", "limb", "horn"])
    through *= 1 - ease(P[:, 1], *THIGH_Y) * (kind[t] == "legs")
    armskin = arm[t] & (kind[t] == "skin")
    through = np.maximum(through, ease(-F, 0.25, 0.60) * armskin * ease(np.abs(U[:, 0] - 0.512), 0.17, 0.23))
    w = (np.maximum(front, through) * sure)[:, None]
    out = out * (1 - w) + bilinear(full, U[:, 0] * 2048 - 0.5, U[:, 1] * 2048 - 0.5) * w
    tex = np.zeros((SIZE, SIZE, 3))
    tex[ys, xs] = out
    near = distance_transform_edt(owner < 0, return_distances=False, return_indices=True)
    tex = tex[near[0], near[1]]
    used = (owner >= 0).mean()
    print("baked %.0f%% of the second texture, %.0f px per metre" % (100 * used, SIZE * np.sqrt(used / area[ids[seen_out]].sum())))

    def jpeg(a, q):
        o = io.BytesIO()
        Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(o, "JPEG", quality=q, subsampling=0)
        return o.getvalue()

    def surface(sel, u):
        c = tris[sel].ravel()
        a = {k: v[c] for k, v in at.items()}
        a["TEXCOORD_0"] = u.reshape(-1, 2).astype(np.float32)
        raw = np.concatenate([np.ascontiguousarray(v).view(np.uint8).reshape(len(c), -1) for v in a.values()], 1)
        _, first, back = np.unique(raw, axis=0, return_index=True, return_inverse=True)
        return {k: v[first] for k, v in a.items()}, back.reshape(-1, 3)

    fa, ft = surface(np.nonzero(direct)[0], uv[direct])
    ba, bt = surface(ids, flat)
    if MATERIAL not in names:
        j["textures"].append({"sampler": 0, "source": len(j["images"])})
        j["materials"].append({"name": MATERIAL, "doubleSided": True, "pbrMetallicRoughness": {
            "baseColorTexture": {"index": len(j["textures"]) - 1}, "metallicFactor": 0, "roughnessFactor": 0.78}})
        names.append(MATERIAL)
        j["images"].append({"name": IMAGE})
    images = {"tpose_ref": jpeg(full, 92), IMAGE: jpeg(tex, QUALITY)}
    for i in j["images"]:
        if i["name"] in images:
            i["data"] = images[i["name"]]
    plain = names.index("InfernoNew")
    order = [(fa, ft, plain)] + [(a, t2, k) for k, a, t2 in rest] + [(ba, bt, names.index(MATERIAL))]
    write(path, d, j, off, order)
    base = os.path.splitext(path)[0]
    for k, v in images.items():
        open("%s_%s.jpg" % (base, k), "wb").write(v)
    print("front %d vertices, back %d vertices" % (len(fa["POSITION"]), len(ba["POSITION"])))
    return 0


def write(path, d, j, off, prims):
    """ib.write, with images replaced by name first."""
    d = bytearray(d)
    for i in j["images"]:
        if "data" in i:
            chunk = i.pop("data")
            while len(d) % 4:
                d.append(0)
            j["bufferViews"].append({"buffer": 0, "byteOffset": len(d) - off, "byteLength": len(chunk)})
            i.update(bufferView=len(j["bufferViews"]) - 1, mimeType="image/jpeg")
            d.extend(chunk)
    ib.write(path, bytes(d), j, off, prims, [])


if __name__ == "__main__":
    sys.exit(main())
