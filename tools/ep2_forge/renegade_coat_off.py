#!/usr/bin/env python3
"""Take Renegade's frock coat off: writes the man in his shirt sleeves and waistcoat, and the empty coat, from renegade.glb.

  python3 tools/ep2_forge/renegade_coat_off.py      (numpy and Pillow; no Blender)

renegade_no_coat.glb   mesh "ShirtSleeves": same bones and skin order as renegade.glb, so it takes the place of its body mesh.
                       mesh "EmptyCoat": the coat hanging from its collar (origin at the collar, front +z), in the man's own atlas.
renegade_no_coat_{albedo,normal,orm}.jpg   the man's atlas with linen sleeves and a dark waistcoat back.
"""
import json
import math
import struct

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC = "src/episode2/extras/folk/renegade"
OUT = "src/episode2/extras/costume/renegade_no_coat"
WAIST, HEM, KNEE = 1.0, 0.56, 0.50       # the waistcoat's edge, the coat's hem, where his own trouser legs begin
CROTCH = 0.80
TROUSER_UV = (732 / 1024, 572 / 1024, 818 / 1024, 684 / 1024)       # clean trouser brocade in the atlas
CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def accessor(j, buf, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    c, t = NC[a["type"]], np.dtype(CT[a["componentType"]])
    off, size = v.get("byteOffset", 0) + a.get("byteOffset", 0), t.itemsize * c
    step = v.get("byteStride", size)
    raw = np.frombuffer(buf, np.uint8, step * (a["count"] - 1) + size, off)
    return np.frombuffer(raw[np.arange(a["count"])[:, None] * step + np.arange(size)].tobytes(), t).reshape(-1, c).copy()


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def components(P, F):
    _, inv = np.unique((P * 1e4).round().astype(int), axis=0, return_inverse=True)
    inv = inv.ravel()
    up = np.arange(inv.max() + 1)

    def root(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i
    for a, b, c in inv[F]:
        r = root(a)
        up[root(b)] = r
        up[root(c)] = r
    return np.array([root(i) for i in inv[F[:, 0]]])


def normals(P, F):
    """Smooth over corners that share a place."""
    _, inv = np.unique((P * 1e4).round().astype(int), axis=0, return_inverse=True)
    inv = inv.ravel()
    fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    acc = np.zeros((inv.max() + 1, 3))
    for k in range(3):
        np.add.at(acc, inv[F[:, k]], fn)
    n = acc[inv]
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


class Body:
    """Vertices with their attributes; faces can be cut by a level plane."""

    def __init__(self, P, U, J, W):
        self.P, self.U, self.J, self.W = list(P), list(U), list(J), list(W)
        self.cut = {}

    def between(self, a, b, y):
        key = (a, b, y) if a < b else (b, a, y)
        if key not in self.cut:
            t = (y - self.P[a][1]) / (self.P[b][1] - self.P[a][1])
            near = a if t < 0.5 else b
            self.P.append(self.P[a] * (1 - t) + self.P[b] * t)
            self.U.append(self.U[a] * (1 - t) + self.U[b] * t)
            self.J.append(self.J[near])
            self.W.append(self.W[near])
            self.cut[key] = len(self.P) - 1
        return self.cut[key]

    def clip(self, faces, y, side):
        out = []
        for f in faces:
            d = [(self.P[i][1] - y) * side for i in f]
            if min(d) >= 0:
                out.append(tuple(f))
            elif max(d) > 0:
                poly = []
                for k in range(3):
                    a, b = f[k], f[(k + 1) % 3]
                    if d[k] >= 0:
                        poly.append(a)
                    if (d[k] >= 0) != (d[(k + 1) % 3] >= 0):
                        poly.append(self.between(a, b, y))
                out += [(poly[0], poly[i], poly[i + 1]) for i in range(1, len(poly) - 1)]
        return out


def profile(points, centre, around):
    """Radius by angle of a level ring of points round `centre` (x, z)."""
    d = points - centre
    a = np.arctan2(d[:, 1], d[:, 0])
    r = np.hypot(d[:, 0], d[:, 1])
    out = []
    for k in range(around):
        t = 2 * math.pi * k / around
        gap = np.abs((a - t + math.pi) % (2 * math.pi) - math.pi)
        near = gap < 0.35
        out.append(np.percentile(r[near], 75) if near.any() else np.nan)
    out = np.array(out)
    bad = np.isnan(out)
    idx = np.arange(around)
    out[bad] = np.interp(idx[bad], idx[~bad], out[~bad], period=around)
    return (np.roll(out, 1) + 2 * out + np.roll(out, -1)) / 4


def superellipse(t, hx, hz_front, hz_back, e=2.4):
    c, s = np.cos(t), np.sin(t)
    hz = np.where(s > 0, hz_front, hz_back)
    return (np.abs(c / hx) ** e + np.abs(s / hz) ** e) ** (-1 / e)


def main():
    j, buf = read(SRC + ".glb")
    prim = j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    P, U = accessor(j, buf, at["POSITION"]).astype(float), accessor(j, buf, at["TEXCOORD_0"]).astype(float)
    N0 = accessor(j, buf, at["NORMAL"]).astype(float)
    J, W = accessor(j, buf, at["JOINTS_0"]).astype(int), accessor(j, buf, at["WEIGHTS_0"]).astype(float)
    W /= W.sum(1, keepdims=True)
    F = accessor(j, buf, prim["indices"]).reshape(-1, 3).astype(int)
    skin = j["skins"][0]
    names = [j["nodes"][n]["name"].split(":")[-1] for n in skin["joints"]]
    bone = {n: i for i, n in enumerate(names)}
    inv_bind = accessor(j, buf, skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    head = {n: np.linalg.inv(inv_bind[i].astype(float))[:3, 3] for n, i in bone.items()}

    comp = components(P, F)
    ids, count = np.unique(comp, return_counts=True)
    shell = comp == ids[count.argmax()]
    c = P[F].mean(1)
    ax = np.abs(c[:, 0])
    size = {i: P[F[comp == i]].reshape(-1, 3) for i in ids}
    trinket = np.array([size[i][:, 1].min() > 0.80 and size[i][:, 1].max() < 1.12 and np.abs(size[i][:, 0]).max() > 0.155 for i in comp]) & ~shell

    arm_w = np.zeros(len(P))
    for k in range(4):
        arm_w += W[:, k] * np.isin(J[:, k], [bone[s + b] for s in ("Left", "Right") for b in ("Arm", "ForeArm", "Hand")])
    sleeve = shell & (ax > 0.205) & (c[:, 1] > 1.15)
    edge = np.interp(c[:, 1], [0.566, 0.90, 1.0, 1.25, 1.5], [0.19, 0.135, 0.125, 0.095, 0.05])
    front = (c[:, 2] > 0.02) & (ax < edge)
    atlas = np.asarray(Image.open(SRC + "_renegade_albedo.jpg").convert("RGB"), float)
    px = (U[F].mean(1) % 1 * atlas.shape[0]).astype(int)
    tint = atlas[px[:, 1], px[:, 0]]
    gold = tint[:, 0] - tint[:, 2] > 45
    off_leg = np.hypot(ax - 0.088, c[:, 2] + 0.03)
    legs = shell & (c[:, 1] < WAIST) & ((c[:, 1] < HEM - 0.03) | front | ((off_leg < 0.104) & (c[:, 1] < 0.86)) | ((ax < 0.15) & (np.abs(c[:, 2]) < 0.08)))
    coat = shell & (gold | (c[:, 1] < 1.2)) & (c[:, 1] < 1.555) & ~legs & ~(front & (c[:, 1] >= WAIST)) & (c[:, 1] > HEM - 0.03)

    # --- the man without it: arms and trunk come in by the coat's thickness
    Q = P.copy()
    for side in ("Left", "Right"):
        a, b, h = head[side + "Arm"], head[side + "ForeArm"], head[side + "Hand"]
        s = np.sign(a[0])
        on = (P[:, 0] * s > 0.15) & (P[:, 0] * s < 0.705) & (P[:, 1] > 1.1)
        x = P[:, 0] * s
        mid_y = np.interp(x, [abs(a[0]), abs(b[0]), abs(h[0])], [a[1], b[1], h[1]])
        mid_z = np.interp(x, [abs(a[0]), abs(b[0]), abs(h[0])], [a[2], b[2], h[2]])
        k = 1 - np.interp(x, [0.17, 0.27, 0.60, 0.70], [0.0, 0.20, 0.17, 0.22])
        Q[on, 1] = (mid_y + (P[:, 1] - mid_y) * k)[on]
        Q[on, 2] = (mid_z + (P[:, 2] - mid_z) * k)[on]
    trunk = (np.abs(P[:, 0]) < np.where(P[:, 1] < 1.2, 0.30, 0.24)) & (P[:, 1] > WAIST - 0.02) & (P[:, 1] < 1.56)
    flank = smooth(0.07, 0.15, np.abs(P[:, 0])) * smooth(1.48, 1.36, P[:, 1])
    rear = smooth(0.04, -0.05, P[:, 2]) * smooth(1.56, 1.44, P[:, 1])
    Q[trunk, 0] *= (1 - 0.13 * flank)[trunk]
    wide = np.interp(P[:, 1], [0.98, 1.15, 1.30, 1.40], [0.166, 0.170, 0.185, 0.30])
    over = trunk & (np.abs(Q[:, 0]) > wide - 0.03)
    Q[over, 0] = (np.sign(Q[:, 0]) * (wide - 0.03 + 0.03 * np.tanh((np.abs(Q[:, 0]) - wide + 0.03) / 0.03)))[over]
    Q[trunk, 2] = (P[:, 2] + 0.024 * rear)[trunk]

    body = Body(Q, U, J, W)
    top = body.clip([f for f, s, t in zip(F, shell, trinket) if s], WAIST, 1)
    low = body.clip([f for f, s in zip(F, shell & (c[:, 1] < HEM)) if s], KNEE, -1)
    rest = [tuple(f) for f, s, t in zip(F, shell, trinket) if not s and not t]
    BP = np.array(body.P)
    made_from = len(BP)

    # --- new seat and thighs between the waistcoat and his own trouser legs
    around, new_p, new_u, new_j, new_w, new_f = 40, [], [], [], [], []
    u0, v0, u1, v1 = TROUSER_UV

    def ring(centre, y, r, turn, joint_w):
        base = made_from + len(new_p)
        for k in range(around + 1):
            t = 2 * math.pi * (k % around) / around
            new_p.append([centre[0] + math.cos(t) * r[k % around], y, centre[1] + math.sin(t) * r[k % around]])
            pu = abs((k / around * 4 + turn) % 2 - 1)
            pv = abs((y * 3.1) % 2 - 1)
            new_u.append([u0 + (u1 - u0) * pu, v0 + (v1 - v0) * pv])
            js, ws = zip(*joint_w)
            new_j.append(list(js) + [0] * (4 - len(js)))
            new_w.append(list(ws) + [0.0] * (4 - len(ws)))
        return base

    def skin_between(a, b):
        for k in range(around):
            new_f.extend([(a + k, b + k, a + k + 1), (a + k + 1, b + k, b + k + 1)])

    ang = 2 * math.pi * np.arange(around) / around
    waist_pts = np.array([p for p in BP if abs(p[1] - WAIST) < 0.03 and abs(p[0]) < 0.25])
    wc = np.array([0.0, (waist_pts[:, 2].max() + waist_pts[:, 2].min()) / 2])
    waist_r = profile(waist_pts[:, [0, 2]], wc, around) - 0.020
    print("waist", waist_pts.min(0).round(3), waist_pts.max(0).round(3))
    for side, s in (("Left", 1), ("Right", -1)):
        up, lo = bone[side + "UpLeg"], bone[side + "Leg"]
        s = np.sign(head[side + "UpLeg"][0])
        cut = np.array([p for p in BP if abs(p[1] - KNEE) < 1e-6 and p[0] * s > 0])
        cc = np.array([(cut[:, 0].max() + cut[:, 0].min()) / 2, (cut[:, 2].max() + cut[:, 2].min()) / 2])
        r_low = profile(cut[:, [0, 2]], cc, around)
        print(side, "leg", cut.min(0).round(3), cut.max(0).round(3), "knee", head[side + "Leg"].round(3), "hip", head[side + "UpLeg"].round(3))
        last = None
        for y in np.linspace(KNEE - 0.004, 0.93, 22):
            k = smooth(KNEE, CROTCH, y)
            centre = cc * (1 - k) + np.array([s * 0.084, -0.008]) * k
            thigh = superellipse(ang, 0.088, 0.108, 0.118)
            r = r_low * (1 - k) + thigh * k
            knee = float(1 - smooth(head[side + "Leg"][1] - 0.05, head[side + "Leg"][1] + 0.06, y))
            hip = float(smooth(0.80, 1.0, y)) * 0.6
            now = ring(centre, y, r, 0 if s > 0 else 1, [(up, (1 - knee) * (1 - hip)), (lo, knee), (bone["Hips"], (1 - knee) * hip)])
            if last is not None:
                skin_between(last, now)
            last = now
    last = None
    for y in [CROTCH + 0.005, CROTCH + 0.012, CROTCH + 0.03, 0.85, 0.88, 0.91, 0.94, 0.97, 0.995, 1.015]:
        k = float(smooth(0.86, 1.0, y))
        open_ = min(1.0, 0.25 + 0.75 * math.sqrt(max(0.0, (y - CROTCH) / 0.05)))
        seat = superellipse(ang, 0.170, 0.108, 0.124, 2.7) * open_
        centre = np.array([0.0, -0.008]) * (1 - k) + wc * k
        r = seat * (1 - k) + np.minimum(waist_r, 0.155) * k
        legs_w = float(1 - smooth(0.82, 0.98, y)) * 0.35
        now = ring(centre, y, r, 0, [(bone["Hips"], 1 - 2 * legs_w), (bone["LeftUpLeg"], legs_w), (bone["RightUpLeg"], legs_w)])
        if last is not None:
            skin_between(last, now)
        last = now

    P2 = np.vstack([BP, np.array(new_p)])
    U2 = np.vstack([np.array(body.U), np.array(new_u)])
    J2 = np.vstack([np.array(body.J), np.array(new_j)])
    W2 = np.vstack([np.array(body.W), np.array(new_w)])
    F2 = np.array(top + low + rest + new_f)
    N2 = normals(P2, F2)
    keep = len(P)
    same = np.linalg.norm(Q - P, axis=1) < 1e-6
    N2[:keep][same] = N0[same]
    man = pack_vertices(P2, N2, U2, J2, W2, F2)

    # --- the empty coat, hanging by its collar with its arms down
    H = P.copy()
    for side in ("Left", "Right"):
        a = head[side + "Arm"]
        s = np.sign(a[0])
        pivot = np.array([s * 0.165, 1.44])
        d = P[:, :2] - pivot
        t = -s * 1.22 * smooth(0.145, 0.235, P[:, 0] * s) * (P[:, 1] > 1.1)
        H[:, 0] = np.where(P[:, 0] * s > 0.145, pivot[0] + d[:, 0] * np.cos(t) - d[:, 1] * np.sin(t), H[:, 0])
        H[:, 1] = np.where(P[:, 0] * s > 0.145, pivot[1] + d[:, 0] * np.sin(t) + d[:, 1] * np.cos(t), H[:, 1])
    droop = smooth(1.5, 1.2, H[:, 1])
    H[:, 2] = H[:, 2] * (0.72 - 0.30 * droop)
    H[:, 0] *= 1 - 0.20 * droop
    H[:, 2] += 0.010 * np.sin(H[:, 0] * 46) * smooth(1.25, 0.8, H[:, 1])
    H -= [0, 1.55, 0]
    FC = F[coat | (sleeve & shell)]
    empty = pack_vertices(H, normals(H, FC), U, None, None, FC)
    print("man", len(man["POSITION"]), len(man["indices"]) // 3, "coat", len(empty["POSITION"]), len(empty["indices"]) // 3)

    paint(P, U, F[shell])
    write(OUT + ".glb", j, buf, skin, ["ShirtSleeves", man], ["EmptyCoat", empty])


def pack_vertices(P, N, U, J, W, F):
    used, F = np.unique(F, return_inverse=True)
    out = {"POSITION": P[used].astype(np.float32), "NORMAL": N[used].astype(np.float32), "TEXCOORD_0": U[used].astype(np.float32),
           "indices": F.ravel().astype(np.uint16)}
    assert len(used) < 65536
    if J is not None:
        out["JOINTS_0"] = J[used].astype(np.uint8)
        out["WEIGHTS_0"] = W[used].astype(np.float32)
    return out


def places(P, U, F, size):
    """Where on the body each texel of the atlas lies (nan where no face is)."""
    at = np.full((size, size, 3), np.nan, np.float32)
    for f in F:
        q = (U[f] % 1.0) * size
        lo, hi = np.floor(q.min(0) - 1).astype(int).clip(0), np.ceil(q.max(0) + 1).astype(int).clip(0, size - 1)
        gx, gy = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        (ax, ay), (bx, by), (cx, cy) = q
        d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(d) < 1e-9:
            continue
        w0 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / d
        w1 = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / d
        w2 = 1 - w0 - w1
        inside = (w0 > -0.25) & (w1 > -0.25) & (w2 > -0.25)
        here = w0[..., None] * P[f[0]] + w1[..., None] * P[f[1]] + w2[..., None] * P[f[2]]
        at[gy[inside], gx[inside]] = here[inside]
    return at


def paint(P, U, F):
    alb = Image.open(SRC + "_renegade_albedo.jpg").convert("RGB")
    nrm = Image.open(SRC + "_renegade_normal.jpg").convert("RGB")
    orm = Image.open(SRC + "_renegade_orm.jpg").convert("RGB")
    a = np.asarray(alb, np.float32)
    lum = np.asarray(alb.convert("L").filter(ImageFilter.GaussianBlur(5)), np.float32)[..., None]
    at = np.nan_to_num(places(P, U, F, alb.width), nan=9.0)
    x, y, z = np.abs(at[..., 0]), at[..., 1], at[..., 2]
    cloth = smooth(25, 50, a[..., 0] - a[..., 2]) * (x < 1)
    armhole = 0.192 + 0.05 * smooth(1.33, 1.24, y)
    lin = (smooth(armhole - 0.003, armhole + 0.003, x) * (y > 1.22) * cloth)[..., None]
    sat = (smooth(0.032, 0.024, z) * (y > WAIST - 0.03) * (y < 1.62) * cloth)[..., None] * (1 - lin)
    shade = np.clip(lum / max(float(np.median(lum[lin[..., 0] > 0.9])), 1), 0.6, 1.25)
    a = a * (1 - lin) + np.array([214, 206, 190]) * (0.35 + 0.65 * shade) * lin
    a = a * (1 - sat) + np.array([58, 42, 32]) * shade * sat
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT + "_albedo.jpg", quality=88)
    n = np.asarray(nrm, np.float32)
    soft = np.asarray(nrm.filter(ImageFilter.GaussianBlur(4)), np.float32)
    both = np.asarray(Image.fromarray((np.maximum(lin, sat)[..., 0] * 255).astype(np.uint8)).resize(nrm.size), np.float32)[..., None] / 255
    Image.fromarray(np.clip(n * (1 - both) + soft * both, 0, 255).astype(np.uint8)).save(OUT + "_normal.jpg", quality=88)
    o = np.asarray(orm, np.float32).copy()
    both = np.asarray(Image.fromarray((np.maximum(lin, sat)[..., 0] * 255).astype(np.uint8)).resize(orm.size), np.float32) / 255
    satin = np.asarray(Image.fromarray((sat[..., 0] * 255).astype(np.uint8)).resize(orm.size), np.float32) / 255
    o[..., 1] = o[..., 1] * (1 - both) + (225 - 85 * satin) * both
    o[..., 2] *= 1 - both
    Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)).save(OUT + "_orm.jpg", quality=88)


def write(path, j, buf, skin, skinned, loose=None):
    """A GLB of `j`'s bones with one skinned mesh [name, vertices] in place of its body, and maybe a loose one beside it."""
    blob, views, accs = bytearray(), [], []

    def add(data, kind, comp, target=None, bounds=False):
        while len(blob) % 4:
            blob.append(0)
        v = {"buffer": 0, "byteOffset": len(blob), "byteLength": data.nbytes}
        if target:
            v["target"] = target
        views.append(v)
        blob.extend(data.tobytes())
        a = {"bufferView": len(views) - 1, "componentType": comp, "count": len(data), "type": kind}
        if bounds:
            a["min"], a["max"] = data.min(0).tolist(), data.max(0).tolist()
        accs.append(a)
        return len(accs) - 1

    def mesh(name, m):
        at = {"POSITION": add(m["POSITION"], "VEC3", 5126, 34962, True), "NORMAL": add(m["NORMAL"], "VEC3", 5126, 34962),
              "TEXCOORD_0": add(m["TEXCOORD_0"], "VEC2", 5126, 34962)}
        if "COLOR_0" in m:
            at["COLOR_0"] = add(m["COLOR_0"], "VEC4", 5126, 34962)
        if "JOINTS_0" in m:
            at["JOINTS_0"] = add(m["JOINTS_0"], "VEC4", 5121, 34962)
            at["WEIGHTS_0"] = add(m["WEIGHTS_0"], "VEC4", 5126, 34962)
        return {"name": name, "primitives": [{"attributes": at, "indices": add(m["indices"], "SCALAR", 5123, 34963), "material": 0}]}

    nodes = []
    for n in j["nodes"]:
        nodes.append({x: n[x] for x in ("name", "children", "translation", "rotation", "scale", "matrix") if x in n})
    meshes = [mesh(*m) for m in (skinned, loose) if m]
    for i, n in enumerate(j["nodes"]):
        if n.get("mesh") == 0:
            nodes[i].update({"mesh": 0, "skin": 0, "name": skinned[0]})
    roots = list(j["scenes"][j.get("scene", 0)]["nodes"])
    if loose:
        nodes.append({"name": loose[0], "mesh": 1})
        roots.append(len(nodes) - 1)
    sk = {k: skin[k] for k in ("joints", "skeleton", "name") if k in skin}
    sk["inverseBindMatrices"] = add(accessor(j, buf, skin["inverseBindMatrices"]), "MAT4", 5126)
    doc = {"asset": {"version": "2.0", "generator": "renegade_coat_off.py"}, "scene": 0, "scenes": [{"nodes": roots}], "nodes": nodes, "meshes": meshes,
           "skins": [sk], "materials": [{"name": "gold", "pbrMetallicRoughness": {"baseColorFactor": [0.7, 0.55, 0.3, 1]}}],
           "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob.extend(b"\0" * (-len(blob) % 4))
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)
    print("wrote", path, 28 + len(text) + len(blob))


if __name__ == "__main__":
    main()
