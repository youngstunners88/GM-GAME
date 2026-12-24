#!/usr/bin/env python3
"""Closes the dark steps on top of the two Winchesters that read as holes when he aims.

  1886: the rear end of the raised lug is eased down into the top strap.   1887: the groove across the breech comes up to the steel round it.
Both take the paint of the steel just behind them. Vertices move, no face is added or removed. Not repeatable on its own output.
  python3 tools/ep2_forge/ease_top_lug.py 1886|1887 --src <in.glb> --out <out.glb> [--images <prefix of the engine's extracted pictures>]
"""
import argparse
import numpy as np
from glb_skin import Skin, smooth

ap = argparse.ArgumentParser()
ap.add_argument("gun", choices=["1886", "1887"])
ap.add_argument("--src", required=True); ap.add_argument("--out", required=True); ap.add_argument("--images", default="")
a = ap.parse_args()
s = Skin(a.src); P, F, fc, fn = s.P, s.F, s.centre, s.facing
alb_im, alb = s.picture(s.mat["pbrMetallicRoughness"]["baseColorTexture"]); nrm_im, nrm = s.picture(s.mat["normalTexture"])


def flat(_p):
    return np.array([128.0, 128.0, 255.0])


def lug_1886():
    X0, X1 = -0.034, 0.014            # the lug's width, model frame (metres, muzzle +Z)
    END, FULL = 0.038, 0.085          # the lug starts here; from FULL on it keeps its own height
    PAINT0 = 0.022                    # the baked shadow on the strap starts here
    over = (fc[:, 0] > X0) & (fc[:, 0] < X1)
    strap = over & (fn[:, 1] > 0.6) & (fc[:, 1] > 0.318) & (fc[:, 2] > -0.03) & (fc[:, 2] < 0.03)
    fit = np.polyfit(fc[strap, 0], fc[strap, 1], 2)
    top = np.polyval(fit, P[:, 0])
    cap = over & (fn[:, 2] < -0.45) & (fc[:, 1] > 0.325) & (fc[:, 2] > END) & (fc[:, 2] < 0.052)
    ends = P[F[cap]].reshape(-1, 3)
    if (ends[:, 1] - np.polyval(fit, ends[:, 0])).max(initial=0) < 0.004:
        raise SystemExit("already done")
    lug = (P[:, 0] > X0) & (P[:, 0] < X1) & (P[:, 2] > END) & (P[:, 2] < FULL)
    lip = np.zeros(len(P), bool); lip[F[cap].ravel()] = True          # the overhang's lower lip comes up to the strap
    moved = lug & ((P[:, 1] > top) | (lip & (P[:, 1] > top - 0.004)))
    Q = P.copy(); Q[moved, 1] = top[moved] + (P[moved, 1] - top[moved]) * smooth(END, FULL, P[moved, 2])
    s.move(Q, moved, lambda v: np.array([2 * fit[0] * -Q[v, 0] - fit[1], 1.0, 0.0]))
    steel = s.swatch(strap, alb, X0, X1, -0.032, 0.028)
    skin = over & (fc[:, 1] > np.polyval(fit, fc[:, 0]) - 0.004) & (fc[:, 2] > PAINT0 - 0.004) & (fc[:, 2] < FULL)

    def w(p):
        return smooth(PAINT0, END - 0.004, p[:, 2]) * (1 - smooth(0.062, FULL, p[:, 2]))

    return Q, moved, [(alb_im, s.repaint(skin, alb, w, lambda p: steel(p[:, 0], 0.014 - (p[:, 2] - PAINT0) * 0.7))),
                      (nrm_im, s.repaint(skin, nrm, lambda p: w(p) * (p[:, 2] > END - 0.003), flat))]


def groove_1887():
    X0, X1, Z0, Z1 = 0.010, 0.042, -0.2262, -0.2130          # the groove, model frame
    ring = (fc[:, 0] > X0 - 0.004) & (fc[:, 0] < X1) & (fc[:, 2] > -0.246) & (fc[:, 2] < -0.198) & (fn[:, 1] > 0.3)
    ring &= (fc[:, 2] < Z0) | (fc[:, 2] > Z1)

    def terms(x, z):
        return np.stack([np.ones_like(x), x, z, x * x, x * z, z * z], -1)

    for _ in range(4):                                       # the outer skin only: faces under it drop out of the fit
        fit = np.linalg.lstsq(terms(fc[ring, 0], fc[ring, 2]), fc[ring, 1], rcond=None)[0]
        off = fc[:, 1] - terms(fc[:, 0], fc[:, 2]) @ fit
        ring &= off > -0.003
    top = terms(P[:, 0], P[:, 2]) @ fit

    def hold(p):
        across = smooth(X0, X0 + 0.004, p[:, 0]) * (1 - smooth(X1 - 0.004, X1, p[:, 0]))
        return across * smooth(Z0 - 0.002, Z0, p[:, 2]) * (1 - smooth(Z1, Z1 + 0.002, p[:, 2]))

    w = hold(P)
    moved = (w > 0) & (np.abs(P[:, 1] - top) < 0.009)
    if not moved.any() or np.abs(P[moved, 1] - top[moved]).max() < 0.002:
        raise SystemExit("already done")
    Q = P.copy(); Q[moved, 1] += (top[moved] - P[moved, 1]) * w[moved]
    s.move(Q, moved, lambda v: np.array([0.0, 1.0, -0.8]))
    steel = s.swatch(ring & (fc[:, 2] < Z0), alb, X0 - 0.004, X1, -0.246, Z0)
    skin = (fc[:, 0] > X0) & (fc[:, 0] < X1) & (fc[:, 2] > Z0 - 0.003) & (fc[:, 2] < Z1 + 0.003) & (np.abs(off) < 0.009)
    return Q, moved, [(alb_im, s.repaint(skin, alb, hold, lambda p: steel(p[:, 0], p[:, 2] - 0.0145))), (nrm_im, s.repaint(skin, nrm, hold, flat))]


Q, moved, pictures = lug_1886() if a.gun == "1886" else groove_1887()
s.save(a.out, pictures, a.images)
print("%s: moved %d vertices, most %.1f mm" % (a.gun, moved.sum(), abs(Q - P).max() * 1000))
