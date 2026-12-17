#!/usr/bin/env python3
"""FIX THE SHIT 5 K1 (founder 2026-12-15, image7): even out the painted fur that Inferno's ARMS sample, so the arm reads as the same
black fur from the front, the side and the back.

THE CARRIER (measured: tools/ep2_shots/inferno_k1_turntable.tscn, neutral light): the founder's T-pose sheet is projected onto the
model from the front. The painted arm carries the painter's LIGHTING - big grey sheen patches over the deltoid and the biceps. From the
front that reads as muscle; every surface that turns away from the sheet takes a smeared line of it, and a smeared sheen is grey
marble. Three UV re-maps (J1 2026-12-14 and two tried this round) all still marbled: the UVs live on vertices, and the sheen
changes faster than the arm's vertices can follow. So the sheen goes, the fur stays:

  * the mask = every texel an arm triangle (skin weight on Shoulder/Arm/ForeArm > 0.35) samples, rasterised from the GLB's own UVs,
    feathered 6 px;
  * inside it, on his FUR only (dark to mid grey, i.e. the fur and the painted sheen on it - the bracers, straps, buckles and glove leather are brown/brass and are not touched):
    colour = his fur's median colour + the fine detail (the pixel minus a 9 px blur, clamped to +-0.10): the strands;
  * every other texel is byte-identical apart from JPEG re-encoding (quality 95).

  python3 tools/ep2_forge/inferno_arm_fur_even.py <glb> <sheet_in.jpg> <sheet_out.jpg> [w_lo=0.35] [gain=1.0] [clamp=0.10]

R1 (founder 2026-12-17: "He's not a fucking zebra!!!"): the K1 defaults kept each fur strand at up to +-0.10 of the fur's brightness
and only evened triangles weighted > 0.35 to the arm bones. On the arm's stretched UVs a strand is smeared round the arm into a light
line - side by side they read as zebra stripes over the delt and the upper arm, and the delt's top (shared with the clavicle) kept
its painted sheen. The R1 run: w_lo=0.15 gain=0.35 clamp=0.035 lum_hi=0.98 - the whole delt in, its white painted streaks too, the strands a faint texture, never a stripe.
  python3 tools/ep2_blender/glb_swap_image.py <glb> tpose_ref <sheet_out.jpg> <glb>
  cp <sheet_out.jpg> src/episode2/assets/inferno_bull_rigged_tpose_ref.jpg     # the file the engine extracts and renders
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fix_inferno_arms_k1 import load, W_LO  # noqa: E402

DETAIL_BLUR = 9.0
DETAIL_GAIN = 1.0
DETAIL_CLAMP = 0.10     # a strand may be this much brighter/darker than the fur, never a sheen patch
FEATHER = 6.0


def fur_pixels(rgb, lum_hi=0.70):
    lum = rgb @ np.array([0.299, 0.587, 0.114])
    sat = rgb.max(2) - rgb.min(2)
    return (lum < lum_hi) & (sat < 0.13)          # his black fur AND its grey painted sheen / rim (the leather is brown: sat > 0.13)


def arm_mask(path, size, w_lo=None):
    d, j, bo, pos, nrm, uv, _, jnt, wts, tris, names, bind = load(path)
    ks = [names.index(s + n) for s in ("Left", "Right") for n in ("Shoulder", "Arm", "ForeArm")]
    w = sum(np.where(jnt == k, wts, 0.0).sum(1) for k in ks)
    on = w > (W_LO if w_lo is None else w_lo)
    t = tris[on[tris].all(1)]
    img = Image.new("L", (size, size), 0)
    dr = ImageDraw.Draw(img)
    px = uv * size
    for a, b, c in t:
        dr.polygon([tuple(px[a]), tuple(px[b]), tuple(px[c])], fill=255)
    return img, len(t)


def main():
    glb, src, dst = sys.argv[1:4]
    opt = dict(a.split("=", 1) for a in sys.argv[4:])
    w_lo = float(opt.get("w_lo", W_LO))
    gain = float(opt.get("gain", DETAIL_GAIN))
    clamp = float(opt.get("clamp", DETAIL_CLAMP))
    lum_hi = float(opt.get("lum_hi", 0.70))   # R1: 0.98 - the painter's white sheen streaks in the arm (no colour) are fur too
    im = Image.open(src).convert("RGB")
    n = im.size[0]
    rgb = np.asarray(im, dtype=np.float64) / 255.0
    mask_img, ntri = arm_mask(glb, n, w_lo)
    mask = np.asarray(mask_img.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(FEATHER)), dtype=np.float64) / 255.0
    fur = fur_pixels(rgb, lum_hi)
    furf = np.asarray(Image.fromarray((fur * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.0)), dtype=np.float64) / 255.0
    sel = (mask > 0.5) & fur
    lum0 = rgb @ np.array([0.299, 0.587, 0.114])
    base = np.median(rgb[sel & (lum0 < 0.3)], axis=0)       # the fur itself, not its sheen
    blur = np.asarray(im.filter(ImageFilter.GaussianBlur(DETAIL_BLUR)), dtype=np.float64) / 255.0
    detail = rgb - blur
    detail = np.clip(detail, -clamp, clamp)
    even = np.clip(base[None, None, :] + gain * detail, 0.0, 1.0)
    a = (mask * furf)[:, :, None]
    out = rgb * (1 - a) + even * a
    lum = lambda x: x @ np.array([0.299, 0.587, 0.114])
    big = np.asarray(Image.fromarray((lum(rgb) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(24)), dtype=np.float64) / 255.0
    big2 = np.asarray(Image.fromarray((lum(out) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(24)), dtype=np.float64) / 255.0
    print("arm triangles %d, arm fur texels %d, fur colour %s" % (ntri, int(sel.sum()), np.round(base * 255).astype(int).tolist()))
    print("arm fur large-scale brightness spread (sd of a 24 px blur): before %.3f after %.3f" % (big[sel].std(), big2[sel].std()))
    Image.fromarray((out * 255 + 0.5).astype(np.uint8)).save(dst, quality=95)
    print("wrote", dst)


if __name__ == "__main__":
    main()
