#!/usr/bin/env python3
"""Paints the darts' two feather vanes (natural barred turkey above, blue-dyed below) with a see-through frayed edge.
Left = toward the point, bottom of each half = the quill. build_darts_kit.py maps the vanes onto it.
  python3 tools/ep2_forge/paint_dart_feather.py
"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "src/episode2/extras/town/darts/dart_feather.png")
W, H = 256, 128
rng = np.random.default_rng(4)


def vane(light, dark, seed):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    up = 1.0 - (y + 0.5) / H                      # 0 at the quill, 1 at the edge
    lean = x - up * 46.0                          # the barbs sweep back toward the tail
    barbs = gaussian_filter1d(rng.normal(size=W * 3), 0.9)
    b = np.interp(lean + W, np.arange(W * 3), barbs)
    b = b / np.abs(barbs).max()
    wave = 5.0 * np.sin(up * 5.0 + seed)
    bars = 0.5 + 0.5 * np.sin((lean + wave) / 30.0 * 2 * np.pi)
    bars = 1.0 / (1.0 + np.exp(-(bars - 0.58) * 14.0))
    col = np.array(light)[None, None] * (1 - 0.72 * bars[..., None]) + np.array(dark)[None, None] * 0.72 * bars[..., None]
    col = col * (1.0 + 0.24 * b[..., None]) * (0.86 + 0.16 * up[..., None])
    quill = np.exp(-((up - 0.02) / 0.035) ** 2)[..., None]
    col = col * (1 - quill) + np.array([214, 196, 160.0]) * quill
    # splits between barbs near the edge
    cut = np.interp(lean + W, np.arange(W * 3), gaussian_filter1d(rng.normal(size=W * 3), 1.6))
    cut = cut / cut.std()
    alpha = np.where((up > 0.62) & (cut > 1.75 - 0.9 * (up - 0.62) / 0.38), 0.0, 1.0)
    alpha = gaussian_filter(alpha, 0.6)
    return np.dstack([np.clip(col, 0, 255), alpha * 255]).astype("uint8")


Image.fromarray(np.vstack([vane((222, 205, 172), (92, 62, 38), 3), vane((66, 132, 196), (22, 52, 104), 8)]), "RGBA").save(OUT, optimize=True)
print("wrote", OUT)
