#!/usr/bin/env python3
"""K1 (FIX THE SHIT 5) last step: no upper-arm vertex samples the sheet's background fill or rim light.

fix_inferno_arms_k1.py wraps each arm's UVs a quarter turn at a time across the painted arm, which
ends J1's marbling. A few vertices at the wrap's edge, about 40 of 1,800, still land on the 8x8 blocks
the painter filled round him, or on his rim light. This moves just those UVs to the nearest texel of
his own black fur. The gate is tests/ep2_inferno_delts_test.gd, with the same block and rim measures
(fix_inferno_delts.fur_mask, RIM_LUM).

    python3 tools/ep2_forge/inferno_arm_uv_snap_k1.py [glb]      # in place
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fix_inferno_delts as D  # noqa: E402

SEARCH = 48     # texels


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else D.GLB
    d, j, bin_off = D.read_glb(path)
    tex = D.texture(d, j, bin_off)
    mask, lum = D.fur_mask(tex)
    pos, nrm, uv, uv_start, sides = D.upper_arm(j, d, bin_off)
    D.report("before", mask, lum, uv, sides)
    h, w = lum.shape
    # Candidate texels: his (in the mask), dark grey fur, not rim light.
    ys, xs = np.mgrid[0:h, 0:w]
    blk = mask[np.clip(ys // 8, 0, mask.shape[0] - 1), np.clip(xs // 8, 0, mask.shape[1] - 1)]
    sat = tex.max(2) - tex.min(2)
    good = blk & (lum < 0.24) & (sat < 0.075)
    new_uv = uv.astype(np.float64).copy()
    moved = 0
    for side, s in sides.items():
        idx = s["idx"]
        inside, l = D.sample(mask, lum, new_uv[idx])
        for v in idx[(~inside) | (l > D.RIM_LUM)]:
            px, py = int(new_uv[v, 0] * w), int(new_uv[v, 1] * h)
            y0, y1 = max(0, py - SEARCH), min(h, py + SEARCH + 1)
            x0, x1 = max(0, px - SEARCH), min(w, px + SEARCH + 1)
            g = np.argwhere(good[y0:y1, x0:x1])
            if len(g) == 0:
                continue
            k = np.argmin(((g[:, 0] + y0 - py) ** 2) + ((g[:, 1] + x0 - px) ** 2))
            new_uv[v] = [(g[k, 1] + x0 + 0.5) / w, (g[k, 0] + y0 + 0.5) / h]
            moved += 1
    D.report("after ", mask, lum, new_uv, sides)
    out = bytearray(d)
    raw = new_uv.astype(np.float32).tobytes()
    out[uv_start:uv_start + len(raw)] = raw
    open(path, "wb").write(bytes(out))
    print("moved %d arm UVs -> %s" % (moved, path))


if __name__ == "__main__":
    main()
