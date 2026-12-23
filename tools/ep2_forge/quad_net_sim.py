#!/usr/bin/env python3
"""Bakes the camouflage net over the flame quad: a cloth sheet settled on the real quad mesh, then dragged off by one fist.

Output: <out>.json (grid, frame rate, grip vertex) + <out>.bin (int16 mm positions, frames x verts x 3), which
tools/ep2_forge/quad_net_pack.gd packs into src/episode2/assets/woods/quad_net.res.
Frame: quad-local metres (+z nose, +x the side Inferno works from). Usage: quad_net_sim.py <out> [--png preview.png]
"""
import json, struct, sys
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

GLB = "src/episode2/assets/vehicles/flame_quad_ai.glb"
CELL = 0.18
NX, NZ = 25, 33                  # across (x) and along (z)
SHEET_AT = (0.38, -0.12)         # sheet centre: more of it hangs on the side he pulls from
CLEAR = 0.05                     # cloth to metal
GRAB = np.array([1.35, 1.38, -0.70])
DIR = np.array([0.90, 0.0, -0.436])   # the way he backs off
DRAG = 4.4                       # metres the fist travels
T_LIFT, T_DRAG, T_FALL = 0.35, 3.0, 1.7
FPS = 12
DT = 1.0 / 240.0
ITER = 14


def load_quad():
    d = open(GLB, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n]); b = d[28 + n:]
    out = []
    for nd in j["nodes"]:
        if "mesh" not in nd:
            continue
        t = np.array(nd.get("translation", [0, 0, 0]))
        for p in j["meshes"][nd["mesh"]]["primitives"]:
            a = j["accessors"][p["attributes"]["POSITION"]]; bv = j["bufferViews"][a["bufferView"]]
            o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
            out.append(np.frombuffer(b, "<f4", a["count"] * 3, o).reshape(-1, 3) + t)
    return np.vstack(out)


class Solid:
    """Signed distance to the quad (everything under its top surface is solid) and the ground."""
    H = 0.05
    LO = np.array([-2.4, -0.6, -3.0])
    N = np.array([96, 62, 120])

    def __init__(self, v):
        top = np.zeros((self.N[0], self.N[2]))
        ix = np.round((v[:, [0, 2]] - self.LO[[0, 2]]) / self.H).astype(int)
        np.maximum.at(top, (ix[:, 0], ix[:, 1]), v[:, 1])
        top = ndimage.grey_dilation(ndimage.grey_closing(top, size=(5, 5)), size=(5, 5))     # thin bars and grips stay under the cloth
        top[top > 0] += 0.03
        y = self.LO[1] + np.arange(self.N[1]) * self.H
        occ = (y[None, :, None] < top[:, None, :]) & (top[:, None, :] > 0.05)
        s = (ndimage.distance_transform_edt(~occ) - ndimage.distance_transform_edt(occ)) * self.H
        self.s = ndimage.gaussian_filter(s, 0.8)
        self.g = np.stack(np.gradient(self.s, self.H), -1)

    def at(self, p):
        q = ((p - self.LO) / self.H).T
        d = ndimage.map_coordinates(self.s, q, order=1, mode="nearest")
        g = np.stack([ndimage.map_coordinates(self.g[..., k], q, order=1, mode="nearest") for k in range(3)], -1)
        return d, g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)


def idx(i, j):
    return i * NZ + j


def links():
    """Constraint batches (a, b, rest, stiffness, stretch only); no vertex twice in a batch."""
    out = []
    def add(di, dj, stiff, only):
        L = CELL * np.hypot(di, dj)
        step = max(abs(di), abs(dj))
        for phase in range(2 * step):
            a, b = [], []
            for i in range(NX):
                for j in range(NZ):
                    if not (0 <= i + di < NX and 0 <= j + dj < NZ):
                        continue
                    if (i if di else j) % (2 * step) == phase:
                        a.append(idx(i, j)); b.append(idx(i + di, j + dj))
            if a:
                out.append((np.array(a), np.array(b), L, stiff, only))
    add(1, 0, 1.0, False); add(0, 1, 1.0, False)
    add(1, 1, 0.03, False); add(1, -1, 0.03, False)
    add(2, 0, 0.004, False); add(0, 2, 0.004, False)
    return out


def smooth(k):
    k = np.clip(k, 0, 1)
    return k * k * (3 - 2 * k)


def fist(t, start):
    """The fist's path: up and toward him, the long drag, then lowered at the end."""
    lift = smooth(t / T_LIFT) * np.array([0.10, 0.10, -0.03])
    u = np.clip((t - T_LIFT * 0.6) / T_DRAG, 0, 1)
    k = u + 0.028 * np.sin(u * 2 * np.pi * 4) * (1 - u)       # four heaves
    k = np.clip(k, 0, 1) * 0.35 + smooth(k) * 0.65
    p = start + lift + DIR * DRAG * k
    p[1] -= 0.10 * smooth((u - 0.7) / 0.3)
    return p


def main():
    out = sys.argv[1]
    solid = Solid(load_quad())
    rng = np.random.default_rng(3)
    ii, jj = np.meshgrid(np.arange(NX), np.arange(NZ), indexing="ij")
    P = np.stack([(ii - (NX - 1) / 2) * CELL + SHEET_AT[0], np.full(ii.shape, 1.98), (jj - (NZ - 1) / 2) * CELL + SHEET_AT[1]], -1).reshape(-1, 3)
    P[:, 1] += rng.normal(0, 0.012, len(P))
    V = np.zeros_like(P)
    C = links()
    w = np.ones(len(P))
    ij = np.stack([ii.ravel(), jj.ravel()], -1)

    def step(P, V, pins, targets, damp, mu, crowd):
        prev = P.copy()
        V = V * damp; V[:, 1] -= 9.8 * DT
        P = P + V * DT
        ww = w.copy(); ww[pins] = 0.0
        for it in range(ITER):
            if len(pins):
                P[pins] = targets
            for a, b, L, k, only in C:
                d = P[b] - P[a]; l = np.linalg.norm(d, axis=1)
                s = ww[a] + ww[b]
                c = np.where(s > 0, k * (l - L) / np.maximum(l, 1e-6) / np.maximum(s, 1e-6), 0)[:, None] * d
                P[a] += c * ww[a][:, None]; P[b] -= c * ww[b][:, None]
            if it % 4 == 3 or it == ITER - 1:
                d, n = solid.at(P)
                pen = np.maximum(CLEAR - d, 0)
                hit = pen > 0
                P += n * pen[:, None]
                if it == ITER - 1:
                    mv = P - prev; t = mv - n * (mv * n).sum(1, keepdims=True)
                    tl = np.linalg.norm(t, axis=1)
                    f = np.where(hit, np.minimum(1.0, mu * (pen + 9.8 * DT * DT) * 3 / np.maximum(tl, 1e-9)), 0)
                    P -= t * f[:, None]
                g = P[:, 1] < 0.03
                if g.any():
                    P[g, 1] = 0.03
                    if it == ITER - 1:
                        P[g, 0] -= (P[g, 0] - prev[g, 0]) * 0.25; P[g, 2] -= (P[g, 2] - prev[g, 2]) * 0.25
        if crowd:                                # the sheet does not pass through itself: it piles up
            pr = cKDTree(P).query_pairs(0.13, output_type="ndarray")
            if len(pr):
                far = np.abs(ij[pr[:, 0]] - ij[pr[:, 1]]).max(1) > 1
                pr = pr[far]
                d = P[pr[:, 1]] - P[pr[:, 0]]; l = np.linalg.norm(d, axis=1, keepdims=True)
                c = d / np.maximum(l, 1e-6) * (0.13 - l) * 0.22
                np.add.at(P, pr[:, 0], -c); np.add.at(P, pr[:, 1], c)
                P[:, 1] = np.maximum(P[:, 1], 0.03)
        V = (P - prev) / DT
        sp = np.linalg.norm(V, axis=1, keepdims=True)
        V *= np.minimum(1.0, 7.0 / np.maximum(sp, 1e-6))
        return P, V

    none = np.array([], int)
    for k in range(int(2.6 / DT)):
        P, V = step(P, V, none, None, 0.992 if k * DT < 2.0 else 0.97, 0.8, False)
    grip = int(np.argmin(np.linalg.norm(P - GRAB, axis=1)))
    # his fist holds a bunch: the vertex and its ring
    pins = np.where(np.abs(ij - ij[grip]).max(1) <= 1)[0]
    rel = P[pins] - P[grip]
    start = P[grip].copy()
    frames = [P.copy()]
    V[:] = 0
    every = int(round(1 / DT / FPS))
    total = T_LIFT * 0.6 + T_DRAG
    n = int((total + T_FALL) / DT)
    for k in range(1, n + 1):
        t = k * DT
        if t <= total:
            tg = fist(t, start) + rel * (1 - 0.55 * smooth(t / T_LIFT))
            P, V = step(P, V, pins, tg, 0.997, 0.12, k % 2 == 0)
        else:
            P, V = step(P, V, none, None, 0.997, 0.4, k % 2 == 0)
        if k % every == 0:
            frames.append(P.copy())
    F = np.array(frames)
    np.round(F * 1000).astype("<i2").tofile(out + ".bin")
    json.dump({"nx": NX, "nz": NZ, "cell": CELL, "fps": FPS, "frames": len(F), "grip": grip, "let_go": round(total, 3)}, open(out + ".json", "w"))
    last = F[-1]
    print("grip", grip, "at", start.round(2), "frames", len(F), "let go", round(total, 2), "fist end", fist(total, start).round(2))
    dq, _ = solid.at(F.reshape(-1, 3))
    print("rest: hem y %.2f..%.2f  x %.2f..%.2f z %.2f..%.2f, inside quad %d" % (F[0][:, 1].min(), F[0][:, 1].max(), F[0][:, 0].min(), F[0][:, 0].max(), F[0][:, 2].min(), F[0][:, 2].max(), (dq < 0).sum()))
    print("end: x %.2f..%.2f z %.2f..%.2f y max %.2f" % (last[:, 0].min(), last[:, 0].max(), last[:, 2].min(), last[:, 2].max(), last[:, 1].max()))
    e = np.linalg.norm(np.diff(F.reshape(len(F), NX, NZ, 3), axis=1), axis=-1) / CELL
    print("stretch p99 %.2f max %.2f" % (np.percentile(e, 99), e.max()))
    if "--png" in sys.argv:
        preview(F, load_quad(), sys.argv[sys.argv.index("--png") + 1])


def preview(F, quad, path):
    from PIL import Image, ImageDraw
    picks = np.linspace(0, len(F) - 1, 9).astype(int)
    W, H = 560, 330
    im = Image.new("RGB", (W * 3, H * 3), "white"); dr = ImageDraw.Draw(im)
    a = np.radians(40); e = np.radians(20)
    def proj(p, k):
        x = p[..., 0] * np.cos(a) - p[..., 2] * -np.sin(a) * -1
        z = p[..., 0] * np.sin(a) + p[..., 2] * np.cos(a)
        return np.stack([(k % 3) * W + 190 + x * 62, (k // 3) * H + 235 - (p[..., 1] * np.cos(e) + z * np.sin(e)) * 62], -1)
    for k, f in enumerate(picks):
        for q in proj(quad[::25], k):
            dr.point(tuple(q), (220, 60, 40))
        g = proj(F[f].reshape(NX, NZ, 3), k)
        for i in range(NX):
            dr.line([tuple(q) for q in g[i]], (30, 110, 40))
        for j in range(NZ):
            dr.line([tuple(q) for q in g[:, j]], (90, 160, 90))
    im.save(path)


if __name__ == "__main__":
    main()
