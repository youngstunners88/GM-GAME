#!/usr/bin/env python3
"""L4 (FIX THE SHIT 6, founder 2026-12-17, image l4: "Dude's face is still scared fucked up!!!", circled on his LEFT cheek, beside
the mouth and under the right-hand lens as you face him). The third report: H1 (12-12) and K5 (12-16) treated the normal map, the
lighting and the pale bar in the MIDDLE of the grin, never this spot.

Measured (headless Blender close-up of the shipped GLB, then a ray per pixel of his circle back to the mesh, mapped to its triangles):
the Tripo atlas puts the cheek's edge triangles - where the cheek meets the hair - on texels of a grey-white neighbour island
(about 137,119,108, low saturation), so the side of his face carries a pale vertical sliver between skin and hair that reads as a scar
under the yard's sun. Those triangles sit in rest space x 0.026-0.045, y 0.850-0.880 (cheek level, under the lens), z > -0.035
(the side of the face just behind the cheek line, seen between cheek and hair).

The white chip at the right corner of his mouth is the same pale grin bar K5 darkened (rest |x| < 0.024, y 0.876-0.897), on
triangles whose centre sits at z 0.020-0.030: just behind K5's z > 0.03 cut, so K5 left them pale. They get K5's own treatment
(warm ivory at 0.62 of their brightness).

Fix, on those triangles' texels only: every grey-white texel (saturation < 0.24, brightness > 100) becomes his shaded cheek tone (the
median of the saturated skin texels of the same triangles, darkened to the side of the face). Hair-brown and skin texels are untouched;
every texel outside those triangles is byte-identical. The loose PNG (which the engine renders, tracked) and the GLB's embedded copy
are written together (K5's glb_swap_image path), so they never disagree.

    python3 tools/ep2_forge/dude_face_l4_cheek.py <glb> <albedo.png>          # in place
    python3 tools/ep2_forge/dude_face_l4_cheek.py --check <glb> <albedo.png>   # exit 1 while the pale sliver is there
"""
import os
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dude_face_k5_mouth as k5  # noqa: E402  (GLB reader + the image swap the K5 fix already uses)

BOX = dict(x0=0.026, x1=0.045, y0=0.850, y1=0.880, z0=-0.035)
SAT_MAX = 0.24        # grey-white: the neighbour island's texels
LUM_MIN = 100.0
SHADE = 0.88          # the side of the face, a little darker than the cheek's median
CORNER = dict(x=0.024, y0=0.876, y1=0.897, z0=0.020, z1=0.030)
CORNER_MAX = 4        # --check: bright (> k5.BRIGHT) texels left on the corner triangles
# The dark streak down from his left mouth corner (the in-game yard capture, after the cheek and corner fixes): a ray per pixel from the
# front goes through a hole in the face shell there and lands on ONE triangle inside the head (rest x 0.016, y 0.894, z -0.034), whose
# texels are near-black (8 of 8 rays). It is only ever seen through that hole, so all its texels take his cheek tone.
HOLE = dict(x0=0.010, x1=0.024, y0=0.884, y1=0.902, z0=-0.045, z1=-0.022)
# Under that corner the beard's strand shells turn their undersides to the viewer (back faces, which Ep2SeamLight lights like the
# surface): rest x 0.012-0.034, y 0.855-0.884, z 0.02-0.05, normal facing away (z < -0.05). Their texels are near-black, so they
# drew a dark drip down from the corner of his grin into his light beard. Their near-black texels take the beard's own tone (the
# median of the front-facing beard texels in the same box).
DRIP = dict(x0=0.012, x1=0.034, y0=0.855, y1=0.884, z0=0.02, z1=0.05)
DRIP_DARK = 70.0      # texel mean below this on a drip triangle is the dark underside
DRIP_MAX = 0.03       # --check: share of such texels left on the drip triangles (the shipped asset: well over half)
HOLE_DARK_MAX = 0.02  # --check: share of near-black texels (mean < 50) on the hole triangle (the shipped asset: 0.24)
PALE_MAX = 12         # --check: grey-white texels left in those triangles (the shipped asset has well over 100)


def tri_mask(glb, size, pick):
    j, b = k5.load(glb)
    prim = j["meshes"][0]["primitives"][0]
    P = k5.acc(j, b, prim["attributes"]["POSITION"])
    UV = k5.acc(j, b, prim["attributes"]["TEXCOORD_0"])
    I = k5.acc(j, b, prim["indices"]).astype(np.int64).reshape(-1, 3)
    sel = pick(P[I].mean(1))
    W, H = size
    m = Image.new("L", size, 0)
    dr = ImageDraw.Draw(m)
    for t in np.where(sel)[0]:
        dr.polygon([(float(u % 1.0) * W, float(v % 1.0) * H) for u, v in UV[I[t]]], fill=255, outline=255)
    return np.asarray(m.filter(ImageFilter.MaxFilter(3))) > 127, int(sel.sum())


def cheek_mask(glb, size):
    return tri_mask(glb, size, lambda c: (c[:, 0] > BOX["x0"]) & (c[:, 0] < BOX["x1"]) & (c[:, 1] > BOX["y0"]) & (c[:, 1] < BOX["y1"])
                    & (c[:, 2] > BOX["z0"]))


def corner_mask(glb, size):
    return tri_mask(glb, size, lambda c: (np.abs(c[:, 0]) < CORNER["x"]) & (c[:, 1] > CORNER["y0"]) & (c[:, 1] < CORNER["y1"])
                    & (c[:, 2] > CORNER["z0"]) & (c[:, 2] <= CORNER["z1"]))


def hole_mask(glb, size):
    return tri_mask(glb, size, lambda c: (c[:, 0] > HOLE["x0"]) & (c[:, 0] < HOLE["x1"]) & (c[:, 1] > HOLE["y0"]) & (c[:, 1] < HOLE["y1"])
                    & (c[:, 2] > HOLE["z0"]) & (c[:, 2] < HOLE["z1"]))


def drip_masks(glb, size):
    """(back-facing drip triangles, front-facing beard triangles) in the DRIP box."""
    j, b = k5.load(glb)
    prim = j["meshes"][0]["primitives"][0]
    P = k5.acc(j, b, prim["attributes"]["POSITION"])
    I = k5.acc(j, b, prim["indices"]).astype(np.int64).reshape(-1, 3)
    T = P[I]
    nz = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])[:, 2]
    def box(c):
        return (c[:, 0] > DRIP["x0"]) & (c[:, 0] < DRIP["x1"]) & (c[:, 1] > DRIP["y0"]) & (c[:, 1] < DRIP["y1"]) \
            & (c[:, 2] > DRIP["z0"]) & (c[:, 2] < DRIP["z1"])
    back = tri_mask(glb, size, lambda c: box(c) & (nz < 0))
    front = tri_mask(glb, size, lambda c: box(c) & (nz > 0))
    return back, front


def classify(a, k):
    mx, mn = a.max(2), a.min(2)
    sat = (mx - mn) / np.maximum(mx, 1.0)
    lum = a.mean(2)
    pale = k & (sat < SAT_MAX) & (lum > LUM_MIN)
    skin = k & (sat > 0.30) & (lum > 70.0)
    return pale, skin


def main():
    if sys.argv[1] == "--check":
        glb, png = sys.argv[2:4]
        a = np.asarray(Image.open(png).convert("RGB"), dtype=np.float64)
        k, n = cheek_mask(glb, (a.shape[1], a.shape[0]))
        pale, _ = classify(a, k)
        kc, nc = corner_mask(glb, (a.shape[1], a.shape[0]))
        bright = int((kc & (a.mean(2) > k5.BRIGHT)).sum())
        kh, nh = hole_mask(glb, (a.shape[1], a.shape[0]))
        hole = float((a[kh].mean(1) < 50.0).mean()) if kh.any() else 1.0
        (kd, nd), _ = drip_masks(glb, (a.shape[1], a.shape[0]))
        drip = float((a[kd].mean(1) < DRIP_DARK).mean()) if kd.any() else 1.0
        ok = int(pale.sum()) <= PALE_MAX and n > 0 and bright <= CORNER_MAX and nc > 0 and nh == 1 and hole <= HOLE_DARK_MAX \
            and nd > 0 and drip <= DRIP_MAX
        print(f"L4 cheek: {n} triangles, {int(pale.sum())} grey-white texels (max {PALE_MAX}); mouth corner: {nc} triangles, "
              f"{bright} pale texels (max {CORNER_MAX}); seen through the corner hole: {nh} triangle, {hole:.2f} near-black (max {HOLE_DARK_MAX}); drip under it: {nd} back-facing triangles, {drip:.2f} dark "
              f"(max {DRIP_MAX}): "
              f"{'PASS' if ok else 'FAIL'}")
        sys.exit(0 if ok else 1)
    glb, png = sys.argv[1:3]
    img = Image.open(png)
    mode = img.mode
    a = np.asarray(img.convert("RGB"), dtype=np.float64)
    k, n = cheek_mask(glb, (a.shape[1], a.shape[0]))
    pale, skin = classify(a, k)
    tone = np.median(a[skin], axis=0) * SHADE
    out = a.copy()
    # keep the texel's own light and dark (its relief), carried on his skin's colour
    rel = (a[pale].mean(1) / max(1.0, a[pale].mean() if pale.any() else 1.0)).reshape(-1, 1)
    out[pale] = np.clip(tone * (0.85 + 0.15 * rel), 0, 255)
    kc, nc = corner_mask(glb, (a.shape[1], a.shape[0]))
    hit = kc & (a.mean(2) > k5.BRIGHT)
    out[hit] = out[hit] * k5.TOP * k5.WARM
    print(f"L4 mouth corner: {nc} triangles, {int(hit.sum())} pale texels darkened as K5")
    kh, nh = hole_mask(glb, (a.shape[1], a.shape[0]))
    rel = (a[kh].mean(1) / max(1.0, a[kh].mean())).reshape(-1, 1)
    out[kh] = np.clip(tone * (0.9 + 0.1 * np.clip(rel, 0.5, 1.5)), 0, 255)
    print(f"L4 corner hole: {nh} triangle, {int(kh.sum())} texels -> his cheek tone")
    (kd, nd), (kf, nf) = drip_masks(glb, (a.shape[1], a.shape[0]))
    lum = a.mean(2)
    beard = kf & ~kd & (lum > 90.0)
    btone = np.median(a[beard], axis=0) * 0.9
    dark = kd & (lum < DRIP_DARK)
    out[dark] = np.clip(btone * (0.85 + 0.15 * np.clip(lum[dark] / DRIP_DARK, 0.0, 1.0))[:, None], 0, 255)
    print(f"L4 drip: {nd} back-facing beard triangles, {int(dark.sum())} dark texels -> beard tone {btone.round(1)} ({nf} front triangles)")
    res = Image.fromarray(np.clip(out, 0, 255).round().astype(np.uint8))
    if mode == "RGBA":
        res.putalpha(img.getchannel("A"))
    res.save(png, optimize=True)
    print(f"L4 cheek: {n} triangles, {int(pale.sum())} grey-white texels -> tone {tone.round(1)}")
    swap = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ep2_blender", "glb_swap_image.py")
    j, _ = k5.load(glb)
    idx = j["textures"][j["materials"][j["meshes"][0]["primitives"][0]["material"]]
                        ["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
    with tempfile.TemporaryDirectory() as td:
        tmp = os.path.join(td, "o.glb")
        subprocess.check_call([sys.executable, swap, glb, str(idx), png, tmp])
        os.replace(tmp, glb)


if __name__ == "__main__":
    main()
