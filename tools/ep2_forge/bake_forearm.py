#!/usr/bin/env python3
"""Lil Blunt's forearm, wrist to elbow: bakes the front view design/ep2/lil_blunt/refs/forearm_front_from_founder_refs.jpg (his Sharps pictures'
forearm, drawn whole) into what Ep2LilBluntArms.grow_forearm wraps on the arm mesh.
  albedo, normal   the half of the arm the picture shows, unrolled: left edge to right edge, wrist at the top
  height           how far the skin stands out (veins, leaves, muscle), 128 = level
  and prints the outline (half width and middle at each step down) as the GDScript constant PROFILE
  python3 tools/ep2_forge/bake_forearm.py
"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "design/ep2/lil_blunt/refs/forearm_front_from_founder_refs.jpg")
OUT = os.path.join(ROOT, "src/episode2/extras/armory/lil_blunt_forearm_%s.png")
W, H = 512, 1024
STEPS = 16


def main():
    im = np.asarray(Image.open(SRC).convert("RGB")).astype(float)
    solid = im.max(2) > 34
    rows = np.arange(im.shape[0])
    left = gaussian_filter1d(np.array([np.flatnonzero(r)[0] for r in solid], float), 12)
    right = gaussian_filter1d(np.array([np.flatnonzero(r)[-1] for r in solid], float), 12)
    mid, half = (left + right) / 2, (right - left) / 2
    # stay a little inside the outline: the last few degrees of a photographed edge are background
    ang = (np.arange(W) + 0.5) / W * np.pi - np.pi / 2
    across = np.sin(ang * 0.93)
    y = (np.arange(H) + 0.5) / H * im.shape[0] - 0.5
    yy = np.repeat(y[:, None], W, 1)
    xx = np.interp(y, rows, mid)[:, None] + np.interp(y, rows, half)[:, None] * across[None]
    rgb = np.dstack([map_coordinates(im[..., c], [yy, xx], order=1, mode="nearest") for c in range(3)])
    lum = rgb.mean(2)
    # the picture is darker toward its edges; the game lights the arm itself
    edge = gaussian_filter(lum, (200, 40), mode="nearest")
    rgb *= (lum.mean() / edge)[..., None] ** 0.8
    lum = rgb.mean(2)
    fine = gaussian_filter(lum, 1.5) - gaussian_filter(lum, 22)
    broad = gaussian_filter(lum, 4) - gaussian_filter(lum, 60)
    unit = lambda a: np.clip(a / (3.0 * a.std()), -1, 1)
    gy, gx = np.gradient(gaussian_filter(unit(fine), 0.8))
    n = np.dstack([-gx * 4.5, gy * 4.5, np.ones_like(gx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).save(OUT % "albedo", optimize=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype("uint8")).save(OUT % "normal", optimize=True)
    small = Image.fromarray(((unit(broad) * 0.5 + 0.5) * 255).astype("uint8")).resize((128, 256), Image.LANCZOS)
    small.save(OUT % "height", optimize=True)
    peak = half.max()
    at = np.linspace(0, im.shape[0] - 1, STEPS + 1)
    print("mean colour", rgb.mean((0, 1)).round(), " length / widest half width %.2f" % (im.shape[0] / peak))
    print("const PROFILE := [" + ", ".join("Vector2(%.3f, %.3f)" % (np.interp(a, rows, half) / peak, (np.interp(a, rows, mid) - mid[0]) / peak) for a in at) + "]")


if __name__ == "__main__":
    main()
