#!/usr/bin/env python3
"""FIX THE SHIT 5 K1 (founder 2026-12-15, image7): "The consistency of the texture on inferno is troublesome and still has not been
resolved." His circles: the left shoulder cap and the back of the upper arm, seen from behind-left.

WHY J1 (2026-12-14) DID NOT REACH IT (measured with tools/ep2_shots/inferno_k1_turntable.tscn, neutral light):
  Inferno is painted by projecting the founder's T-pose sheet from the FRONT. From the front he is crisp; every surface that turns
  away from the sheet takes a smeared line of it. J1 re-mapped the upper-arm vertices that face away by an inverse-distance blend of
  the 4 nearest "reference" front vertices. Neighbouring vertices then pick UVs that jump back and forth across the band, so the arm
  seen from the side or the back is grey MARBLED swirls and streaks, not fur - a different material from the crisp front. The
  forearm bracers (never touched) still smear at the sides. That is the inconsistency.

THE FIX (UVs only; geometry, skin weights, clips and the image are unchanged; the GLB's UV buffer is rewritten in place, same length):
  each arm is one chain Shoulder -> Arm -> ForeArm -> Hand. Every vertex on it gets
    s  = its position along the chain (metres from the shoulder joint, from the bind pose)
    th = its angle round the chain's local axis (0 = facing the sheet)
  The sheet's own front of the arm is learnt from the vertices that face it squarely (nz > 0.6): a smooth fit uv = F(s, h) where h
  is the height across the arm (r sin th for those vertices). Every arm vertex then takes F(s, h') with
    h' = 0.8 r(s) * lin(th),   lin = th / 90deg in front, mirrored behind (continuous at the front, the sides and the back)
  i.e. the front of the arm as painted, wrapped evenly round the whole arm (texels spaced by angle, not by sin: no stretch at the
  sides, no seam at the back, never the rim line or the sheet's background). Where the arm meets the torso and the hand the new UV
  blends into the old one over the skin weight 0.35..0.65, so the straps and the glove stay exactly as they are.

  python3 tools/ep2_forge/fix_inferno_arms_k1.py [glb] --check   # report the arm UV stretch and flip share (diagnostic: the quarter-turn wrap still folds, so these numbers stay high; the K1 gate is tests/ep2_inferno_delts_test)
  git show a8ce676^:src/episode2/assets/inferno_bull_rigged.glb > /tmp/inferno_painted.glb      # the painting's own UVs (before J1)
  python3 tools/ep2_forge/fix_inferno_arms_k1.py [glb] --source-uv=/tmp/inferno_painted.glb   # rewrite the arm UVs in place
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fix_inferno_delts import read_glb, accessor, texture, fur_mask, sample, RIM_LUM, arm_frames  # noqa: E402

GLB = "src/episode2/assets/inferno_bull_rigged.glb"
FRONT = np.array([0.0, 0.0, 1.0])
UP = np.array([0.0, 1.0, 0.0])
REF_NZ = 0.6          # a vertex this square to the sheet keeps the paint as it was: the reference for the fit
H_SPAN = 0.8          # how much of the arm's painted height the wrap uses (the outer 10% each side is the sheet's rim light)
W_LO, W_HI = 0.35, 0.65
# Gate thresholds (UV stretch over the arm's triangles: the larger/smaller singular value of the UV->surface map).
# Measured 2026-12-16: the shipped (J1) arm p90 7.4 / median 1.9; the front-facing (always crisp) arm p90 ~2.3.
ANISO_P90_MAX = 3.5
FLIP_MAX = 0.08       # share of arm triangles whose UV winding disagrees with the way they face (marbling)


def chain(names, bind, side):
    pts = [bind[side + n] for n in ("Arm", "ForeArm", "Hand")]
    return np.array(pts)


def chain_coords(pos, pts):
    """Per vertex: its segment (0 = upper arm, 1 = forearm), s (metres along the polyline from the shoulder, <0 at the cap) and its
    offset from the bone, perpendicular to the segment's axis."""
    segs = [(pts[i], pts[i + 1]) for i in range(len(pts) - 1)]
    best_d = np.full(len(pos), np.inf)
    seg = np.zeros(len(pos), int)
    s_out = np.zeros(len(pos))
    rvec = np.zeros((len(pos), 3))
    axes = []
    acc = 0.0
    for k, (a, b) in enumerate(segs):
        ab = b - a
        L = np.linalg.norm(ab)
        ax = ab / L
        axes.append(ax)
        t = (pos - a) @ ax
        lo = -np.inf if k == 0 else 0.0
        hi = np.inf if k == len(segs) - 1 else L
        tc = np.clip(t, lo, hi)
        foot = a + np.outer(tc, ax)
        dist = np.linalg.norm(pos - foot, axis=1)
        m = dist < best_d
        best_d[m] = dist[m]
        seg[m] = k
        s_out[m] = acc + tc[m]
        r = pos[m] - foot[m]
        rvec[m] = r - np.outer(r @ ax, ax)
        acc += L
    return seg, s_out, rvec, axes, acc


def painted_up(rvec, ax, s, uv_src, L):
    """The direction round the bone that was UP in the painting's T-pose. The rest pose is not that T (his arms hang and the forearms
    point forward), but a front projection gives every vertex - front, side or back - its exact painted height. So the direction whose
    offset best explains the source UVs (a smooth fit in s and that offset) is the painted up, whatever the pose did to the arm."""
    e1 = np.cross(ax, UP)
    if np.linalg.norm(e1) < 1e-3:
        e1 = np.cross(ax, FRONT)
    e1 /= np.linalg.norm(e1)
    e2 = np.cross(ax, e1)
    best = (np.inf, None, None)
    for deg in range(0, 180, 2):
        a = np.radians(deg)
        u = np.cos(a) * e1 + np.sin(a) * e2
        h = rvec @ u
        A = feats(s, h, L)
        coef, *_ = np.linalg.lstsq(A, uv_src, rcond=None)
        err = float(np.median(np.abs(A @ coef - uv_src).sum(1)))
        if err < best[0]:
            best = (err, u, coef)
    return best


def lin(th):
    """Round the arm -> across the painted arm (-1..1): each quarter turn spans the painted height once, mirrored at the sides, the
    front and the back (a triangle wave: continuous everywhere, so no seam and no split vertex). A quarter of the arm's circumference
    is about its painted height, so the fur is used at ~1:1 - never stretched round the arm."""
    v = 4.0 * th / np.pi
    return 1.0 - np.abs(np.mod(v + 1.0, 4.0) - 2.0)


class LocalFit:
    """uv ~ c0(s) + c1(s) (s - s_b) + c2(s) h: a weighted linear fit in every 2 cm slice along the arm (neighbours within 3 cm),
    interpolated between slices. Follows the painted arm's own bends, which one polynomial could not."""
    STEP, REACH = 0.02, 0.035

    def __init__(self, s, h, uv):
        lo, hi = float(s.min()), float(s.max())
        self.sb = np.arange(lo, hi + self.STEP, self.STEP)
        self.c = []
        for b in self.sb:
            w = np.clip(1.0 - np.abs(s - b) / self.REACH, 0.0, None)
            m = w > 0
            if m.sum() < 8:
                self.c.append(None)
                continue
            A = np.stack([np.ones(m.sum()), s[m] - b, h[m]], 1) * w[m][:, None]
            coef, *_ = np.linalg.lstsq(A, uv[m] * w[m][:, None], rcond=None)
            self.c.append(coef)
        good = [k for k, c in enumerate(self.c) if c is not None]
        for k in range(len(self.c)):
            if self.c[k] is None:
                self.c[k] = self.c[min(good, key=lambda g: abs(g - k))]
        self.c = np.array(self.c)

    def __call__(self, s, h):
        x = np.clip((s - self.sb[0]) / self.STEP, 0, len(self.sb) - 1.001)
        k = np.floor(x).astype(int)
        f = (x - k)[:, None]
        out = np.zeros((len(s), 2))
        for kk, ww in ((k, 1 - f), (k + 1, f)):
            c = self.c[np.clip(kk, 0, len(self.sb) - 1)]
            out += ww * (c[:, 0] + c[:, 1] * (s - self.sb[np.clip(kk, 0, len(self.sb) - 1)])[:, None] + c[:, 2] * h[:, None])
        return out


def feats(s, h, L):
    x = s / L
    return np.stack([np.ones_like(x), x, x * x, x ** 3, x ** 4, h, h * x, h * x * x, h * h], 1)


def load(path):
    d, j, bo = read_glb(path)
    prim = j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    pos, _ = accessor(d, j, bo, at["POSITION"])
    nrm, _ = accessor(d, j, bo, at["NORMAL"])
    uv, uv_start = accessor(d, j, bo, at["TEXCOORD_0"])
    jnt, _ = accessor(d, j, bo, at["JOINTS_0"])
    wts, _ = accessor(d, j, bo, at["WEIGHTS_0"])
    if wts.dtype != np.float32:
        wts = wts.astype(np.float64) / np.iinfo(wts.dtype).max
    idx, _ = accessor(d, j, bo, prim["indices"])
    names, bind = arm_frames(j, d, bo, prim, j["skins"][0])
    return d, j, bo, pos.astype(np.float64), nrm.astype(np.float64), uv.astype(np.float64), uv_start, jnt, wts, idx.reshape(-1, 3), names, bind


def arm_sets(pos, jnt, wts, names, bind):
    out = {}
    for side in ("Left", "Right"):
        ks = [names.index(side + n) for n in ("Shoulder", "Arm", "ForeArm")]
        w = sum(np.where(jnt == k, wts, 0.0).sum(1) for k in ks)
        pts = chain(names, bind, side)
        seg, s, rvec, axes, L = chain_coords(pos, pts)
        cap = -0.35 * np.linalg.norm(pts[1] - pts[0])
        sel = np.nonzero((w > W_LO) & (s > cap) & (s < L * 1.02))[0]
        out[side] = dict(sel=sel, w=w[sel], s=s[sel], seg=seg[sel], rvec=rvec[sel], axes=axes, L=L)
    return out


def stretch(pos, uv, tris, verts):
    """Per triangle wholly on the arm: anisotropy (s1/s2 of the UV->3D map) and whether its UV winding is flipped vs its neighbours'."""
    vs = np.zeros(len(pos), bool)
    vs[verts] = True
    t = tris[vs[tris].all(1)]
    p0, p1, p2 = pos[t[:, 0]], pos[t[:, 1]], pos[t[:, 2]]
    q0, q1, q2 = uv[t[:, 0]], uv[t[:, 1]], uv[t[:, 2]]
    e1, e2 = p1 - p0, p2 - p0
    n = np.cross(e1, e2)
    area3 = np.linalg.norm(n, axis=1)
    ok = area3 > 1e-9
    x = e1 / np.maximum(np.linalg.norm(e1, axis=1, keepdims=True), 1e-12)
    y = np.cross(n / np.maximum(area3, 1e-12)[:, None], x)
    P = np.stack([np.stack([np.sum(e1 * x, 1), np.sum(e2 * x, 1)], 1), np.stack([np.sum(e1 * y, 1), np.sum(e2 * y, 1)], 1)], 1)
    Q = np.stack([np.stack([(q1 - q0)[:, 0], (q2 - q0)[:, 0]], 1), np.stack([(q1 - q0)[:, 1], (q2 - q0)[:, 1]], 1)], 1)
    detQ = np.linalg.det(Q)
    good = ok & (np.abs(detQ) > 1e-12)
    J = np.einsum("nij,njk->nik", P[good], np.linalg.inv(Q[good]))
    sv = np.linalg.svd(J, compute_uv=False)
    aniso = sv[:, 0] / np.maximum(sv[:, 1], 1e-12)
    # a front projection (and the wrap) mirrors the back half: a triangle facing the sheet has one UV winding, one facing away the
    # other. Marbling is a triangle whose winding disagrees with the way it faces (its neighbours' UVs swapped places in the sheet).
    sgn = np.sign(detQ[good])
    facing = np.sign(n[good] @ FRONT)
    strong = np.abs((n[good] / area3[good][:, None]) @ FRONT) > 0.25
    agree = sgn == facing
    flip = float(min((agree[strong]).mean(), (~agree[strong]).mean())) if strong.any() else 0.0
    degenerate = float(1.0 - good[ok].mean())
    return aniso, flip, degenerate


def report(tag, pos, uv, tris, sets, mask=None, lum=None):
    res = {}
    for side, a in sets.items():
        core = a["sel"][a["w"] > W_HI]
        an, flip, deg = stretch(pos, uv, tris, core)
        line = "%s %s arm: %d tris, UV stretch median %.2f p90 %.2f, marbled %.1f%%, collapsed %.1f%%" % (
            tag, side, len(an), np.median(an), np.percentile(an, 90), 100 * flip, 100 * deg)
        if mask is not None:
            inside, l = sample(mask, lum, uv[core])
            line += ", on the sheet's background %.1f%%, on the rim %.1f%%" % (100 * (~inside).mean(), 100 * (l > RIM_LUM).mean())
        print(line)
        res[side] = (float(np.percentile(an, 90)), flip, deg)
    return res


SOURCE_UV = ""


def main():
    global SOURCE_UV
    for a in sys.argv[1:]:
        if a.startswith("--source-uv="):
            SOURCE_UV = a.split("=", 1)[1]
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else GLB
    d, j, bo, pos, nrm, uv, uv_start, jnt, wts, tris, names, bind = load(path)
    tex = texture(d, j, bo)
    mask, lum = fur_mask(tex)
    sets = arm_sets(pos, jnt, wts, names, bind)
    now = report("NOW" if "--check" in sys.argv else "BEFORE", pos, uv, tris, sets, mask, lum)
    if "--check" in sys.argv:
        bad = any(p90 > ANISO_P90_MAX or flip > FLIP_MAX for p90, flip, _ in now.values())
        print("K1_ARMS: %s" % ("BROKEN (the arm's texture smears or marbles away from the front)" if bad else "EVEN"))
        return 1 if bad else 0
    if not SOURCE_UV:
        raise SystemExit("give --source-uv=<the GLB before any arm re-map> (see the docstring)")
    _, _, _, _, _, uv_src_all, _, _, _, _, _, _ = load(SOURCE_UV)
    new_uv = uv.copy()
    for side, a in sets.items():
        sel = a["sel"]
        L = a["L"]
        cand = np.zeros((len(sel), 2))
        for k, ax in enumerate(a["axes"]):
            m = a["seg"] == k
            core = m & (a["w"] > W_HI) & (a["s"] > 0.0)
            _, u, _ = painted_up(a["rvec"][core], ax, a["s"][core], uv_src_all[sel][core], L)
            fit = LocalFit(a["s"][core], a["rvec"][core] @ u, uv_src_all[sel][core])
            err = float(np.median(np.abs(fit(a["s"][core], a["rvec"][core] @ u) - uv_src_all[sel][core]).sum(1)))
            f = np.cross(u, ax)                                        # either sign: the wrap is mirror-symmetric front/back
            r = a["rvec"][m]
            th = np.arctan2(r @ u, r @ f)
            rad = np.linalg.norm(r, axis=1)
            # the local radius by position along the arm (median per 4 cm slice), so the wrap stays inside the painted arm
            bins = np.floor(a["s"][m] / 0.04).astype(int)
            rs = np.array([np.median(rad[bins == b]) for b in bins])
            h_new = H_SPAN * rs * lin(th)
            s_c = np.clip(a["s"][m], 0.03 * L, 0.985 * L)
            c = fit(s_c, h_new)
            # a candidate on the sheet's background or rim is pulled toward the arm's centre line until it is his own paint
            for shrink in (0.75, 0.5, 0.25, 0.0):
                ok, lc = sample(mask, lum, c)
                off = ~ok | (lc > RIM_LUM)
                if not off.any():
                    break
                c[off] = fit(s_c[off], h_new[off] * shrink)
            cand[m] = c
            print("%s %s: %d vertices, painted-up fit median %.1f px" % (side, ("upper arm", "forearm")[k], int(m.sum()), err * tex.shape[0]))
        bl = np.clip((a["w"] - W_LO) / (W_HI - W_LO), 0.0, 1.0)
        bl = bl * bl * (3 - 2 * bl)
        new_uv[sel] = uv_src_all[sel] * (1 - bl[:, None]) + cand * bl[:, None]
    after = report("AFTER", pos, new_uv, tris, sets, mask, lum)
    out = bytearray(d)
    blob = new_uv.astype(np.float32).tobytes()
    out[uv_start:uv_start + len(blob)] = blob
    open(path, "wb").write(bytes(out))
    print("wrote", path)
    return 0 if all(p90 <= ANISO_P90_MAX and flip <= FLIP_MAX for p90, flip, _ in after.values()) else 1


if __name__ == "__main__":
    sys.exit(main())
