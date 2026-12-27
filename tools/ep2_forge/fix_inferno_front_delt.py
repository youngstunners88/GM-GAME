#!/usr/bin/env python3
"""Inferno's front delts carry nothing but his fur: no strap leather, no brass, no smudge.

His body is painted by a front projection of the T-pose sheet, so triangles on the bare deltoid can sample a strap or buckle that has
no geometry there. This finds every deltoid triangle whose surface samples something other than fur and moves it (and its ring) onto
the fur patch of fix_inferno_shoulder_m2.py, on its own vertices, so no triangle spans two charts. Shape, skin, clips and image stay.

  python3 tools/ep2_forge/fix_inferno_front_delt.py [glb] --check     # the gate (EP2_FRONT_DELT)
  python3 tools/ep2_forge/fix_inferno_front_delt.py [glb]             # rewrite in place
"""
import sys

import numpy as np

import fix_inferno_shoulder_m2 as m2

MIN_X = 0.23        # outside the suspender straps
MIN_Y = 1.50        # above the elbow
ARM_W = 0.5         # Shoulder + Arm skin weight
LUM_MAX = 0.10      # his fur samples about 0.04
SPREAD_MAX = 0.10   # max - min channel: leather, brass and the purple smudge are coloured, his fur is not


def load(path):
    d, j, off = m2.read(path)
    prim = j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    get = lambda k: m2.accessor(d, j, off, at[k])[0]
    tris = m2.accessor(d, j, off, prim["indices"])[0].reshape(-1, 3).astype(np.int64)
    names = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
    jnt, wgt, pos = get("JOINTS_0"), get("WEIGHTS_0"), get("POSITION")
    want = [names.index(s + b) for s in ("Left", "Right") for b in ("Shoulder", "Arm")]
    w = np.where(np.isin(jnt, want), wgt, 0.0).sum(1)
    delt = (w > ARM_W) & (np.abs(pos[:, 0]) > MIN_X) & (pos[:, 1] > MIN_Y)
    return d, j, off, m2.texture(d, j, off), pos, get("TEXCOORD_0"), tris, delt[tris].all(1)


def bad_triangles(tex, uv, tris, area):
    idx = np.nonzero(area)[0]
    hit = np.zeros(len(tris), bool)
    t = tris[idx]
    for b in m2.BARY:
        c = m2.sample(tex, uv[t[:, 0]] * b[0] + uv[t[:, 1]] * b[1] + uv[t[:, 2]] * b[2])
        hit[idx] |= (c @ [0.3, 0.59, 0.11] > LUM_MAX) | (c.max(1) - c.min(1) > SPREAD_MAX)
    return hit


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else m2.GLB
    if "--check" in sys.argv:
        import inferno_look
        strap, n = inferno_look.shows_strap(inferno_look.read_body(path))
        ok = strap <= inferno_look.STRAP_MAX and n > 500
        print("[%s] his bare shoulders and arms show only fur: %.2f%% coloured over %d triangles" % ("PASS" if ok else "FAIL", 100 * strap, n))
        print("EP2_FRONT_DELT: 1 checks, %d FAIL" % (0 if ok else 1))
        return 0 if ok else 1
    d, j, off, tex, pos, uv, tris, area = load(path)
    bad = bad_triangles(tex, uv, tris, area)
    x = pos[tris].mean(1)[:, 0]
    print("deltoid triangles: %d; not fur: %d (his right %d, his left %d)" % (area.sum(), bad.sum(), (bad & (x < 0)).sum(), (bad & (x > 0)).sum()))
    inv = m2.weld(pos, tris)[0]
    ring = np.zeros(inv.max() + 1, bool)
    ring[inv[tris[bad]].ravel()] = True
    move = bad | (area & ring[inv[tris]].any(1))
    centre = {s: pos[tris[area & (x * g > 0)]].reshape(-1, 3).mean(0)[[0, 2]] for s, g in (("Left", 1), ("Right", -1))}
    new_tris, src, extra_uv, dup = tris.copy(), [], [], {}
    for ti in np.nonzero(move)[0]:
        side = "Left" if x[ti] > 0 else "Right"
        for k in range(3):
            v = int(tris[ti, k])
            if v not in dup:
                dup[v] = len(pos) + len(src)
                src.append(v)
                # the front of the delt is laid out by width and height
                p = pos[v][[0, 1, 1]][None].astype(np.float64)
                extra_uv.append(m2.planar(p, side, centre[side])[0])
            new_tris[ti, k] = dup[v]
    used = np.zeros(len(pos) + len(src), bool)
    used[new_tris.ravel()] = True
    all_uv = np.concatenate([uv, np.array(extra_uv, dtype=np.float32)])
    left = bad_triangles(tex, all_uv, new_tris, area).sum()
    print("moved %d triangles onto the fur, %d vertices added; not fur now: %d" % (move.sum(), len(src), left))
    with open(path, "wb") as f:
        f.write(m2.rebuild(d, j, off, np.array(src, dtype=np.int64), all_uv, new_tris))
    return 0


if __name__ == "__main__":
    sys.exit(main())
