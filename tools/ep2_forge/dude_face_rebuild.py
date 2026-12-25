#!/usr/bin/env python3
"""Rebuild Dude's face as one closed, smooth surface with modelled sunglasses.

`stable_dude_lod.py` decimated him with the UV seams unwelded, so his face is a torn shell: cracks at the mouth corner, the nose and round
the eyes, and big flat facets. Paint cannot close a tear. This takes the torn face from the GLB that still has his own skin, unrolls it
round the head's axis, closes the cracks in the depth map, bakes his skin to a texture of its own, and lays a new skin over it that is
rigid to the Head bone. Everything else in the GLB (body, hair, rig, clips) is copied unchanged.

    git show 9e95b5ed:src/episode2/assets/town/dude_stable_owner.glb > /tmp/dude_source.glb
    python3 tools/ep2_forge/dude_face_rebuild.py /tmp/dude_source.glb src/episode2/assets/town/dude_stable_owner.glb
    python3 tools/ep2_forge/dude_idle.py src/episode2/assets/town/dude_stable_owner.glb
    python3 tools/ep2_forge/dude_face_rebuild.py --check src/episode2/assets/town/dude_stable_owner.glb

Needs numpy, scipy, pillow and opencv-python-headless.
"""
import io
import json
import struct
import sys
from pathlib import Path

import cv2
import numpy as np
import scipy.ndimage as nd
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

SIZE = 1024
TH = 1.35                      # the unrolled map spans +-TH radians round the head's axis (x 0, z 0)
Y0, Y1 = 0.846, 0.990          # and this height range, in the GLB's rest space (y up, his face looks along +z)
MM = 0.001
SEEDS = {"skin": (0.0, 0.955, 0.050), "beard": (0.0, 0.868, 0.062), "glasses": (0.0, 0.934, 0.066)}
# the new skin's outline on an 800 px copy of the map: hairline, temples, and the jaw just above the beard's ragged rim
OUTLINE = [(70, 190), (170, 110), (300, 84), (400, 80), (500, 84), (630, 110), (735, 190), (738, 420), (732, 600), (655, 666),
           (565, 716), (485, 744), (404, 754), (322, 744), (248, 722), (158, 668), (72, 600), (66, 420)]


def load(path):
    d = Path(path).read_bytes()
    n = struct.unpack_from("<I", d, 12)[0]
    return json.loads(d[20:20 + n]), bytearray(d[28 + n:])


def compact(doc, blob):
    """Drop the arrays and pictures nothing points at any more."""
    prims = [p for m in doc["meshes"] for p in m["primitives"]]
    used = {p["indices"] for p in prims} | {v for p in prims for v in p["attributes"].values()}
    used |= {s["inverseBindMatrices"] for s in doc["skins"]} | {s[k] for a in doc["animations"] for s in a["samplers"] for k in ("input", "output")}
    new = {o: i for i, o in enumerate(sorted(used))}
    doc["accessors"] = [doc["accessors"][o] for o in sorted(used)]
    for p in prims:
        p["indices"] = new[p["indices"]]
        p["attributes"] = {k: new[v] for k, v in p["attributes"].items()}
    for s in doc["skins"]:
        s["inverseBindMatrices"] = new[s["inverseBindMatrices"]]
    for a in doc["animations"]:
        for s in a["samplers"]:
            s["input"], s["output"] = new[s["input"]], new[s["output"]]
    holders = doc["accessors"] + doc["images"]
    out, views, moved = bytearray(), [], {}
    for h in holders:
        o = h["bufferView"]
        if o not in moved:
            v = dict(doc["bufferViews"][o])
            start = v.get("byteOffset", 0)
            out += b"\0" * (-len(out) % 4)
            v["byteOffset"], moved[o] = len(out), len(views)
            out += blob[start:start + v["byteLength"]]
            views.append(v)
        h["bufferView"] = moved[o]
    doc["bufferViews"] = views
    return out


def save(path, doc, blob):
    blob = compact(doc, blob)
    blob += b"\0" * (-len(blob) % 4)
    doc["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    Path(path).write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                           + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def array(doc, blob, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    dt = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
    w = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    it = np.dtype(dt).itemsize
    return np.ndarray((a["count"], w), dt, bytes(blob), v.get("byteOffset", 0) + a.get("byteOffset", 0),
                      strides=(v.get("byteStride", it * w), it)).copy()


def add_view(doc, blob, data):
    blob += b"\0" * (-len(blob) % 4)
    doc["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
    blob += data
    return len(doc["bufferViews"]) - 1


def add_array(doc, blob, values, ctype, kind, normalized=False):
    a = np.ascontiguousarray(values, {5126: "<f4", 5123: "<u2", 5121: "u1"}[ctype])
    row = {"bufferView": add_view(doc, blob, a.tobytes()), "componentType": ctype, "count": len(a), "type": kind}
    if normalized:
        row["normalized"] = True
    if kind == "VEC3":
        row["min"], row["max"] = a.min(0).tolist(), a.max(0).tolist()
    doc["accessors"].append(row)
    return len(doc["accessors"]) - 1


def image(doc, blob, k):
    v = doc["bufferViews"][doc["images"][k]["bufferView"]]
    return np.array(Image.open(io.BytesIO(bytes(blob[v.get("byteOffset", 0):][:v["byteLength"]]))).convert("RGB"))


def components(P, T):
    pairs = cKDTree(P).query_pairs(2e-4, output_type="ndarray")
    e = np.concatenate([pairs, T[:, [0, 1]], T[:, [1, 2]]])
    return connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(P),) * 2), directed=False)[1]


def to_map(P):
    th = np.arctan2(P[:, 0], P[:, 2])
    return np.stack([(th + TH) / (2 * TH) * SIZE, (Y1 - P[:, 1]) / (Y1 - Y0) * SIZE], 1), np.hypot(P[:, 0], P[:, 2]), th


def raster(Q, r, T, keep):
    """Outermost surface per map pixel: radius, triangle, barycentrics."""
    zb = np.full((SIZE, SIZE), -1e9)
    ids = np.full((SIZE, SIZE), -1, int)
    ba = np.zeros((SIZE, SIZE, 3))
    for t in keep:
        a, b, c = Q[T[t]]
        lo = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int), 0)
        hi = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int), SIZE - 1)
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if (hi < lo).any() or abs(den) < 1e-12:
            continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0] + 1) + .5, np.arange(lo[1], hi[1] + 1) + .5)
        u = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / den
        v = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / den
        w = 1 - u - v
        d = r[T[t]]
        z = u * d[0] + v * d[1] + w * d[2]
        sl = (slice(lo[1], hi[1] + 1), slice(lo[0], hi[0] + 1))
        m = (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6) & (z > zb[sl])
        zb[sl][m], ids[sl][m], ba[sl][m] = z[m], t, np.stack([u, v, w], -1)[m]
    return zb, ids, ba


def fill(field, known, rounds=9):
    """Smooth fill of the unknown pixels from the known ones (pull-push over a pyramid)."""
    f = field.astype(np.float64)
    if f.ndim == 2:
        f = f[..., None]
    k = known.astype(np.float64)
    levels = [(f * k[..., None], k)]
    for _ in range(rounds):
        a, w = levels[-1]
        s = (max(1, a.shape[1] // 2), max(1, a.shape[0] // 2))
        a2 = cv2.resize(a, s, interpolation=cv2.INTER_AREA).reshape(s[1], s[0], -1)
        levels.append((a2, cv2.resize(w, s, interpolation=cv2.INTER_AREA).reshape(s[1], s[0])))
    est = levels[-1][0] / np.maximum(levels[-1][1], 1e-9)[..., None]
    for a, w in reversed(levels[:-1]):
        up = cv2.resize(est, (a.shape[1], a.shape[0]), interpolation=cv2.INTER_LINEAR).reshape(a.shape)
        est = a + up * (1 - np.clip(w, 0, 1))[..., None]
    return est.reshape(field.shape)


def blur(a, s):
    return nd.gaussian_filter(a, (s, s) + (0,) * (a.ndim - 2), mode="nearest")


def blob_mask(cx, cy, rx, ry, soft=1.0):
    """A soft ellipse on the 800 px map copy: 1 in the middle, 0 outside."""
    k = SIZE / 800
    Y, X = np.mgrid[0:SIZE, 0:SIZE] / k
    d = np.sqrt(((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2)
    return np.clip((1 + soft * .5 - d) / soft, 0, 1) ** 2 * (3 - 2 * np.clip((1 + soft * .5 - d) / soft, 0, 1))


def strands(rng, length, width, tilt):
    """Hair-like noise, mean 0, std 1, running down the map and fanning out with `tilt`."""
    n = rng.normal(size=(SIZE, SIZE))
    n = nd.gaussian_filter1d(nd.gaussian_filter1d(n, width, 1), length, 0)
    Y, X = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    n = cv2.remap(n.astype(np.float32), X + tilt * (Y - SIZE * .7) * (X - SIZE / 2) / (SIZE / 2), Y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    return (n - n.mean()) / n.std()


def rebuild_maps(rad, col, hit):
    """(closed smooth radius, painted skin) from the torn unrolled face."""
    k = SIZE / 800
    Y, X = np.mgrid[0:SIZE, 0:SIZE] / k
    base = fill(rad, hit)
    # a crack or a slit is narrow and deep: closed by a 6 mm close, found where that lifts the surface
    closed = nd.grey_closing(base, size=(45, 45))
    torn = nd.binary_dilation((closed - base > .5 * MM) | ~hit, iterations=7)
    mouth = (np.abs(X - 408) < 118) & (Y > 520) & (Y < 652)
    eyes = (np.abs(X - 400) < 185) & (Y > 268) & (Y < 412) & (np.abs(X - 402) > 26)
    bad = torn | mouth | (eyes & torn)
    r = fill(base, ~bad)
    fine = np.clip(blob_mask(402, 400, 80, 120, .8), 0, 1)
    r = blur(r, 24) * (1 - fine) + blur(r, 7) * fine
    r = blur(r, 3)
    r -= 2.5 * MM * np.clip((150 - Y) / 70, 0, 1.5) ** 2                     # over the hairline the brow rolls back under the hair
    # the mouth, closed: a lip each side of a shallow line whose corners turn up a little
    line = 566 - 9 * np.clip(np.abs(X - 404) / 74, 0, 1.3) ** 2
    across = np.clip(1 - (np.abs(X - 404) / 78) ** 2, 0, 1)
    dy = Y - line
    r += MM * across ** .6 * (1.3 * np.exp(-((dy + 12) / 9) ** 2) + 1.9 * np.exp(-((dy - 14) / 11) ** 2) - 1.5 * np.exp(-(dy / 4.5) ** 2))
    r += .9 * MM * blob_mask(404, 528, 112, 26, .9)                       # the moustache stands off the lip
    # skin: his own, with the torn strips, the open mouth and the hard facet edges taken out
    lum = col @ np.array([.3, .59, .11])
    slits = nd.binary_dilation((nd.grey_closing(lum, size=(25, 25)) - lum > 26) & (Y < 600) & (np.abs(X - 400) < 330), iterations=4)
    c = fill(col, hit & ~torn & ~mouth & ~slits)
    c = blur(c, 5) * .3 + blur(fill(c, Y < 620), 55) * .7                  # even skin: his own tone without the baked blotches
    rng = np.random.default_rng(1886)
    # the shadows painted round his open eyes belong behind the glasses only
    around = np.clip(blob_mask(322, 372, 74, 78, .9) + blob_mask(486, 372, 74, 78, .9), 0, 1)
    c = c * (1 - .75 * around[..., None]) + np.array([172., 113, 96]) * .75 * around[..., None]
    for side in (-1, 1):                                                   # dark smudges by the ears and the hairline
        ear = blob_mask(400 + side * 335, 345, 62, 75, .9)[..., None]
        c = c * (1 - ear) + np.array([176., 113, 98]) * ear
    c = c * (1 + .016 * blur(rng.normal(size=(SIZE, SIZE)), 1.3) / .22)[..., None]
    c = c * (1 + .012 * blur(rng.normal(size=(SIZE, SIZE)), 14) / .02)[..., None]
    # lips under the moustache
    lips = np.clip(across * 1.6, 0, 1) * np.exp(-((dy - 9) / 14) ** 4)
    lipc = np.array([158., 88, 80]) * (1 + .05 * np.sin(X * .55))[..., None]
    c = c * (1 - .8 * lips[..., None]) + lipc * .8 * lips[..., None]
    # beard: his own colours where he has one, drawn as hairs instead of a blur
    jaw = np.interp(X, [0, 75, 160, 250, 330, 404, 480, 560, 650, 735, 800], [470, 505, 560, 596, 622, 622, 622, 596, 560, 505, 470])
    grow = np.clip((Y - jaw + 22) / 60, 0, 1)
    tash = np.clip(1.2 * np.exp(-((Y - 524 - 26 * (np.abs(X - 404) / 110) ** 2) / 21) ** 2) * np.clip((132 - np.abs(X - 404)) / 34, 0, 1) + blob_mask(296, 592, 25, 60, 1.1) + blob_mask(512, 592, 25, 60, 1.1), 0, 1)
    tash *= 1 - .95 * np.clip(across * 1.5, 0, 1) * np.exp(-((dy - 9) / 13) ** 4)
    hair = np.clip(np.maximum(grow, tash), 0, 1)
    h1, h2 = strands(rng, 17, 1.5, .55), strands(rng, 9, 1.0, .35)
    tone = blur(c, 16)
    grey = blob_mask(404, 675, 150, 62, 1.0)[..., None]
    beard = tone * .35 + .65 * (np.array([126., 98, 72]) * (1 - grey) + np.array([146., 131, 113]) * grey)
    beard = beard * (1 + .17 * h1 + .10 * h2)[..., None]
    edge = np.clip(hair * 1.7 - .45 + .28 * h1 + .2 * h2, 0, 1) * (hair > .02)
    rim = np.interp(X, [0, 72, 158, 248, 322, 404, 485, 565, 655, 732, 800], [560, 600, 668, 722, 744, 754, 744, 716, 666, 600, 560])
    beard = beard * (1 - .30 * np.clip((Y - rim + 62) / 60, 0, 1) ** 1.5)[..., None]      # darker under the jaw, into the rim's own colour
    c = c * (1 - edge[..., None]) + beard * edge[..., None]
    part = np.clip(across * 1.8, 0, 1) * np.exp(-(dy / 3.4) ** 2)          # the line between the lips
    c = c * (1 - .78 * part[..., None]) + np.array([62., 32, 28]) * .78 * part[..., None]
    for side in (-1, 1):                                                   # nostrils
        n = blob_mask(404 + side * 17, 463, 9, 6, 1.2)[..., None]
        c = c * (1 - .7 * n) + np.array([70., 34, 28]) * .7 * n
    return r, c.clip(0, 255)


def skin_mesh(r, mask):
    """A grid over the outline, finer over the nose and mouth, tucked under the old skin at its border."""
    d = nd.distance_transform_edt(mask)
    lift = np.where(d > 26, .5 * MM, np.interp(d, [0, 26], [-1.8 * MM, .5 * MM]))
    R = r + lift
    g = np.linspace(-1, 1, 35)
    us = SIZE / 2 + (SIZE * .435) * (.55 * g + .45 * g ** 3)
    vs = np.concatenate([np.linspace(98, 480, 11), np.linspace(505, 860, 21), np.linspace(885, 968, 5)])
    U, V = np.meshgrid(us, vs)
    inside = nd.map_coordinates(mask.astype(float), [V, U], order=1)
    # rows and columns past the outline are pulled back onto it, so the border is smooth
    ii = nd.distance_transform_edt(~mask, return_distances=False, return_indices=True)
    iv = nd.map_coordinates(ii[0].astype(float), [V, U], order=0)
    iu = nd.map_coordinates(ii[1].astype(float), [V, U], order=0)
    out = inside < .5
    U, V = np.where(out, iu, U), np.where(out, iv, V)
    s = lambda a: nd.map_coordinates(a, [V, U], order=1, mode="nearest")
    th = U / SIZE * 2 * TH - TH
    y = Y1 - V / SIZE * (Y1 - Y0)
    rr = s(R)
    pos = np.stack([rr * np.sin(th), y, rr * np.cos(th)], -1)
    smooth = blur(r, 5)
    dth = s(np.gradient(smooth, axis=1)) * SIZE / (2 * TH)
    dyy = -s(np.gradient(smooth, axis=0)) * SIZE / (Y1 - Y0)
    er = np.stack([np.sin(th), 0 * th, np.cos(th)], -1)
    et = np.stack([np.cos(th), 0 * th, -np.sin(th)], -1)
    nor = er - et * (dth / rr)[..., None] - np.array([0, 1, 0]) * dyy[..., None]
    nor /= np.linalg.norm(nor, axis=-1, keepdims=True)
    h, w = U.shape
    a = (np.arange(h - 1)[:, None] * w + np.arange(w - 1)).ravel()
    tri = np.concatenate([np.stack([a, a + w, a + 1], 1), np.stack([a + 1, a + w, a + w + 1], 1)])
    P = pos.reshape(-1, 3)
    same = np.unique(np.round(P / 1e-6).astype(np.int64), axis=0, return_inverse=True)[1].reshape(-1)[tri]
    whole = (same[:, 0] != same[:, 1]) & (same[:, 1] != same[:, 2]) & (same[:, 2] != same[:, 0]) & ~out.ravel()[tri].all(1)
    return P, nor.reshape(-1, 3), np.stack([U / SIZE, V / SIZE], -1).reshape(-1, 2), tri[whole]


def jaw_strip(r):
    """The beard's lower edge: from the skin's border it rolls under the jaw to the throat, uneven like hair tips."""
    k = SIZE / 800
    x = np.linspace(74, 731, 40)
    rim = np.interp(x, [74, 158, 248, 322, 404, 485, 565, 655, 731], [600, 668, 722, 744, 754, 744, 716, 666, 600])
    rng = np.random.default_rng(41)
    tips = rng.uniform(-1, 1, 40)
    ends = np.clip(np.minimum(x - 74, 731 - x) / 90, 0, 1)
    rows = [(-26, 0, .2, 0), (-8, 0, .9, 0), (16, 3, .3, 2), (38, 9, -4.5, 7), (40, 5, -13, 2), (22, 0, -27, 0)]
    P, UV = [], []
    for j, (down, jit, out, uvj) in enumerate(rows):
        y = rim + down * (ends if down > 0 else 1) + tips * jit * ends
        rr = nd.map_coordinates(r, [np.minimum(rim, 780) * k, x * k], order=1) + out * MM
        if j < 2:
            rr = nd.map_coordinates(r, [y * k, x * k], order=1) + out * MM
        th = x / 800 * 2 * TH - TH
        P.append(np.stack([rr * np.sin(th), Y1 - y / 800 * (Y1 - Y0), rr * np.cos(th)], 1))
        UV.append(np.stack([x / 800, np.array([rim - 26, rim - 8, rim + 16, rim + 36, rim + 12, rim - 30][j]) / 800], 1))
    n = len(x)
    P = np.array(P)
    a = (np.arange(len(rows) - 1)[:, None] * n + np.arange(n - 1)).ravel()
    F = np.concatenate([np.stack([a, a + n, a + 1], 1), np.stack([a + 1, a + n, a + n + 1], 1)])
    N = np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0))
    N *= np.sign((N[:3] * P[:3] * [1, 0, 1]).sum())
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    return P.reshape(-1, 3), N.reshape(-1, 3), np.concatenate(UV), F


def tube(path, half_w, half_h, closed):
    """A bar of rectangular section with softened normals along `path` (rows: centre, outward, up)."""
    c, o, u = path
    n = len(c)
    ring = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    P, N, F = [], [], []
    for k in range(4):
        (a0, b0), (a1, b1) = ring[k], ring[(k + 1) % 4]
        nn = o * ((a0 + a1) / 2) + u * ((b0 + b1) / 2)
        s = len(P) * 0 + sum(len(x) for x in P)
        P.append(np.stack([c + o * a0 * half_w + u * b0 * half_h, c + o * a1 * half_w + u * b1 * half_h], 1).reshape(-1, 3))
        soft = [nn * .8 + .35 * (o * a0 + u * b0), nn * .8 + .35 * (o * a1 + u * b1)]
        N.append(np.stack(soft, 1).reshape(-1, 3))
        for i in range(n if closed else n - 1):
            q = (i + 1) % n
            F += [[s + 2 * i, s + 2 * q, s + 2 * i + 1], [s + 2 * i + 1, s + 2 * q, s + 2 * q + 1]]
    P, N, F = np.concatenate(P), np.concatenate(N), np.array(F)
    return P, N / np.linalg.norm(N, axis=1, keepdims=True), F


def glasses(r):
    """Square black sunglasses that sit on his nose: two rims with lenses, a bridge and two arms back under the hair."""
    def face_z(x, y):
        z = np.full(np.shape(x), .055)
        for _ in range(12):
            u = (np.arctan2(x, z) + TH) / (2 * TH) * SIZE
            v = (Y1 - y) / (Y1 - Y0) * SIZE
            z = np.sqrt(np.maximum(nd.map_coordinates(r, [np.ravel(v), np.ravel(u)], order=1, mode="nearest").reshape(np.shape(x)) ** 2 - np.square(x), 1e-6))
        return z
    cx, cy = .0008, .9235
    t = np.linspace(0, 2 * np.pi, 28, endpoint=False)
    wrap = lambda x: -5.2 * (x - cx) ** 2
    shapes = {}
    front = -1.0
    for side in (-1, 1):
        ex = np.sign(np.cos(t)) * np.abs(np.cos(t)) ** .55
        ey = np.sign(np.sin(t)) * np.abs(np.sin(t)) ** .6
        inner = (ex * side < 0)
        x = cx + side * .0196 + .0158 * ex + side * np.where(inner, -.0030 * ey * np.abs(ex), .0008 * ey * np.abs(ex))
        y = cy + .0114 * ey - .0012 * (ex * side)
        shapes[side] = (x, y)
        front = max(front, (face_z(x, y) - wrap(x)).max())
    front += 1.6 * MM
    rim, lens = [], []
    fwd = np.array([0, 0, 1.])
    for side in (-1, 1):
        x, y = shapes[side]
        c = np.stack([x, y, front + wrap(x)], 1)
        tan = np.roll(c, -1, 0) - np.roll(c, 1, 0)
        o = np.cross(tan, fwd)
        o /= np.linalg.norm(o, axis=1, keepdims=True)
        rim.append(tube((c, o, np.repeat(fwd[None], len(c), 0)), 1.0 * MM, 1.2 * MM, True))
        mid = c.mean(0)
        rings = [mid[None] + (c - mid) * k for k in (0.0, .5, 1.0)]
        P = np.concatenate([rings[0][:1], rings[1], rings[2]])
        P[:, 2] = front + wrap(P[:, 0]) - .1 * MM + 1.1 * MM * (1 - np.minimum(1, np.linalg.norm((P - mid)[:, :2] / [.016, .0114], axis=1)) ** 2)
        N = np.stack([(P[:, 0] - mid[0]) * 14 + (P[:, 0] - cx) * 9, (P[:, 1] - mid[1]) * 14, np.ones(len(P))], 1)
        n = len(c)
        F = [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)]
        for i in range(n):
            q = (i + 1) % n
            F += [[1 + i, 1 + n + i, 1 + q], [1 + q, 1 + n + i, 1 + n + q]]
        lens.append((P, N / np.linalg.norm(N, axis=1, keepdims=True), np.array(F)))
        # the arm: hinge, along the temple, down behind the ear
        hx = cx + side * .0362
        a = np.array([[hx, cy + .0085, front + wrap(hx)], [cx + side * .0415, cy + .0085, .036], [cx + side * .0455, cy + .0080, .016], [cx + side * .0470, cy + .0045, -.012]])
        for i in range(1, 4):
            u = (np.arctan2(a[i, 0], a[i, 2]) + TH) / (2 * TH) * SIZE
            if u < 0 or u > SIZE - 1:
                continue
            need = nd.map_coordinates(r, [[(Y1 - a[i, 1]) / (Y1 - Y0) * SIZE], [u]], order=1)[0] + 1.2 * MM
            have = np.hypot(a[i, 0], a[i, 2])
            if have < need:
                a[i, [0, 2]] *= need / have
        o = np.repeat(np.array([[side, 0, 0.]]), 4, 0)
        rim.append(tube((a, o, np.repeat(np.array([[0, 1., 0]]), 4, 0)), .8 * MM, 2.2 * MM, False))
    bx = np.linspace(cx - .0052, cx + .0052, 7)
    b = np.stack([bx, cy + .0052 + .0016 * (1 - ((bx - cx) / .0052) ** 2), front + wrap(bx) + .3 * MM], 1)
    rim.append(tube((b, np.repeat(np.array([[0, 1., 0]]), 7, 0), np.repeat(fwd[None], 7, 0)), 1.35 * MM, 1.25 * MM, False))
    return join(rim), join(lens)


def join(parts):
    P, N, F, s = [], [], [], 0
    for p, n, f in parts:
        P.append(p); N.append(n); F.append(f + s); s += len(p)
    return np.concatenate(P), np.concatenate(N), np.concatenate(F)


def outward(P, N, F):
    """Wind every triangle the way its normals point (glTF front faces are counter-clockwise)."""
    g = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    flip = (g * N[F].mean(1)).sum(1) < 0
    F = F.copy()
    F[flip] = F[flip][:, ::-1]
    return F


def check(path):
    """Exit 1 unless his face is the closed skin: one piece, no crack inside its border, and it is what a look at his face meets."""
    doc, blob = load(path)
    names = {doc["materials"][p["material"]]["name"]: p for p in doc["meshes"][0]["primitives"]}
    if "dude_face" not in names:
        print("FAIL no dude_face skin"); return 1
    p = names["dude_face"]
    P = array(doc, blob, p["attributes"]["POSITION"]).astype(float)
    T = array(doc, blob, p["indices"]).reshape(-1, 3).astype(int)
    key = np.unique(np.round(P / 1e-6).astype(np.int64), axis=0, return_inverse=True)[1].reshape(-1)[T]
    e = np.sort(np.concatenate([key[:, [0, 1]], key[:, [1, 2]], key[:, [2, 0]]]), 1)
    u, n = np.unique(e, axis=0, return_counts=True)
    open_edges = u[n == 1]
    ids = np.unique(open_edges, return_inverse=True)[1].reshape(-1, 2)
    loops = connected_components(coo_matrix((np.ones(len(ids)), (ids[:, 0], ids[:, 1])), shape=(ids.max() + 1,) * 2), directed=False)[0]
    pieces = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(key.max() + 1,) * 2), directed=False)[1]
    pieces = len(np.unique(pieces[np.unique(key)]))
    ok = pieces == 2 and loops == 2
    print("%s his face and the roll under his jaw are one skin each, with no crack (%d border loop(s), %d triangles)" % ("PASS" if ok else "FAIL", loops, len(T)))
    body = doc["meshes"][0]["primitives"][0]
    BP = array(doc, blob, body["attributes"]["POSITION"]).astype(float)
    BT = array(doc, blob, body["indices"]).reshape(-1, 3).astype(int)
    lab = components(BP, BT)
    near = np.isin(lab[BT[:, 0]], [lab[np.linalg.norm(BP - s, axis=1).argmin()] for s in (SEEDS["skin"], SEEDS["beard"])])
    Q, r, th = to_map(P)
    zn = raster(Q, r, T, range(len(T)))
    Qb, rb, tb = to_map(BP)
    zb = raster(Qb, rb, BT, np.where(near & (np.ptp(tb[BT], axis=1) < 2))[0])
    core = nd.binary_erosion(zn[1] >= 0, iterations=30)
    poke = float((core & (zb[1] >= 0) & (zb[0] > zn[0])).sum()) / core.sum()
    print("%s none of the old torn face shows through it (%.2f%%)" % ("PASS" if poke < .002 else "FAIL", 100 * poke))
    return 0 if ok and poke < .002 else 1


def main(src, dst):
    doc, blob = load(src)
    mesh = doc["meshes"][0]
    body = mesh["primitives"][0]
    at = body["attributes"]
    P = array(doc, blob, at["POSITION"]).astype(float)
    UV = array(doc, blob, at["TEXCOORD_0"]).astype(float)
    T = array(doc, blob, body["indices"]).reshape(-1, 3).astype(int)
    rgb = next(i for i, im in enumerate(doc["images"]) if "rgb" in im["name"])
    atlas = image(doc, blob, rgb)
    lab = components(P, T)
    part = {k: lab[np.linalg.norm(P - np.array(s), axis=1).argmin()] for k, s in SEEDS.items()}
    assert len(set(part.values())) == 3, "the source is not the torn model this was measured on"
    tl = lab[T[:, 0]]
    Q, r, th = to_map(P)
    face = np.isin(tl, [part["skin"], part["beard"]]) & (np.ptp(th[T], axis=1) < 2) & (P[T][:, :, 2].max(1) > -.02)
    rad, ids, ba = raster(Q, r, T, np.where(face)[0])
    hit = ids >= 0
    uv = (UV[T[ids]] * ba[..., None]).sum(2) % 1
    where = [uv[..., 1] * atlas.shape[0] - .5, uv[..., 0] * atlas.shape[1] - .5]
    col = np.stack([nd.map_coordinates(atlas[..., c].astype(float), where, order=1, mode="wrap") for c in range(3)], -1)
    R, skin = rebuild_maps(np.where(hit, rad, 0), np.where(hit[..., None], col, 0), hit)
    mask = np.zeros((SIZE, SIZE), np.uint8)
    cv2.fillPoly(mask, [np.array(OUTLINE) * SIZE // 800], 1)
    mask = blur(mask.astype(float), 8) > .5
    fp, fn, fuv, ft = skin_mesh(R, mask)
    jp, jn, juv, jt = jaw_strip(R)
    fp, fn, fuv, ft = np.concatenate([fp, jp]), np.concatenate([fn, jn]), np.concatenate([fuv, juv]), np.concatenate([ft, jt + len(fp)])
    (rp, rn, rt), (lp, ln, lt) = glasses(R)
    # the old face: what lies wholly under the new skin goes; a triangle that crosses the border has its covered corners tucked under
    iu = np.clip(Q, 0, SIZE - 1).astype(int)
    front = (np.abs(th) < TH) & (P[:, 1] > Y0) & (P[:, 1] < Y1)
    under = front & nd.binary_erosion(mask, iterations=12)[iu[:, 1], iu[:, 0]]
    limit = R[iu[:, 1], iu[:, 0]] - 3 * MM
    old = np.isin(tl, [part["skin"], part["beard"]])
    ctr = P[T].mean(1)
    small = np.bincount(tl, minlength=lab.max() + 1)[tl] < 40                # loose chips of the eyes, nose and beard
    cq, cr, cth = to_map(ctr)
    ci = np.clip(cq, 0, SIZE - 1).astype(int)
    chip = small & (np.abs(cth) < 1.0) & (ctr[:, 1] > .855) & (ctr[:, 1] < .965) & (cr < R[ci[:, 1], ci[:, 0]] + 4 * MM)
    rim = (np.abs(cth) < 1.3) & (ctr[:, 1] > .842) & (ctr[:, 1] < .875) & (small | (tl == part["beard"]))
    gone = (old & under[T].all(1)) | (tl == part["glasses"]) | chip | rim
    tuck = np.unique(T[old & ~gone])
    tuck = tuck[under[tuck] & (r[tuck] > limit[tuck])]
    P2 = P.copy()
    P2[tuck] *= np.stack([limit[tuck] / r[tuck], np.ones(len(tuck)), limit[tuck] / r[tuck]], 1)
    view = doc["bufferViews"][doc["accessors"][at["POSITION"]]["bufferView"]]
    assert "byteStride" not in view or view["byteStride"] == 12
    off = view.get("byteOffset", 0) + doc["accessors"][at["POSITION"]].get("byteOffset", 0)
    blob[off:off + 12 * len(P2)] = P2.astype("<f4").tobytes()
    keep = T[~gone]
    body["indices"] = add_array(doc, blob, keep.reshape(-1, 1), 5123, "SCALAR")
    head = next(k for k, q in enumerate(doc["skins"][0]["joints"]) if doc["nodes"][q]["name"].endswith(":Head"))
    png = io.BytesIO()
    pic = Image.fromarray(skin.astype(np.uint8))
    pic.save(png, "PNG", optimize=True)
    doc["images"].append({"name": "dude_face", "bufferView": add_view(doc, blob, png.getvalue()), "mimeType": "image/png"})
    doc["textures"].append({"sampler": 0, "source": len(doc["images"]) - 1})
    first = len(doc["materials"])
    doc["materials"] += [
        {"name": "dude_face", "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": len(doc["textures"]) - 1}, "metallicFactor": 0.0, "roughnessFactor": 0.78}},
        {"name": "dude_frame", "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [.018, .016, .015, 1], "metallicFactor": 0.0, "roughnessFactor": 0.42}},
        {"name": "dude_lens_glass", "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [.012, .013, .016, 1], "metallicFactor": 0.2, "roughnessFactor": 0.16}}]
    for k, (p, n, u, t) in enumerate(((fp, fn, fuv, ft), (rp, rn, np.zeros((len(rp), 2)), rt), (lp, ln, np.zeros((len(lp), 2)), lt))):
        j = np.zeros((len(p), 4), np.uint8)
        j[:, 0] = head
        w = np.zeros((len(p), 4), np.uint8)
        w[:, 0] = 255
        mesh["primitives"].append({"material": first + k, "mode": 4, "indices": add_array(doc, blob, outward(p, n, t).reshape(-1, 1), 5123, "SCALAR"), "attributes": {
            "POSITION": add_array(doc, blob, p, 5126, "VEC3"), "NORMAL": add_array(doc, blob, n, 5126, "VEC3"),
            "TEXCOORD_0": add_array(doc, blob, u, 5126, "VEC2"), "JOINTS_0": add_array(doc, blob, j, 5121, "VEC4"),
            "WEIGHTS_0": add_array(doc, blob, w, 5121, "VEC4", True)}})
    # the atlas as PNG under the name the engine extracts it to, beside the GLB
    png = io.BytesIO()
    Image.fromarray(atlas).save(png, "PNG", optimize=True)
    doc["images"][rgb].update({"bufferView": add_view(doc, blob, png.getvalue()), "mimeType": "image/png"})
    save(dst, doc, blob)
    stem = Path(dst).with_suffix("")
    Path("%s_%s.png" % (stem, doc["images"][rgb]["name"])).write_bytes(png.getvalue())
    pic.save("%s_dude_face.png" % stem, optimize=True)
    total = len(keep) + len(ft) + len(rt) + len(lt)
    print("DUDE_FACE_REBUILD removed %d, tucked %d corners, skin %d, frame %d, lens %d, total %d triangles" % (gone.sum(), len(tuck), len(ft), len(rt), len(lt), total))


if __name__ == "__main__":
    if sys.argv[1] == "--check":
        sys.exit(check(sys.argv[2]))
    main(sys.argv[1], sys.argv[2])
