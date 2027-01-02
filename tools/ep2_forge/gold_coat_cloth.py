#!/usr/bin/env python3
"""The gold coat's cloth, drawn from scratch: cuff trim, Bitcoin medallion, quiet scrollwork on a warm metallic weave.

  python3 tools/ep2_forge/gold_coat_cloth.py [out_dir]

One sheet, 1024 x 2048: u runs once round a sleeve (0.5 faces his eye), v from the cuff's edge (0) up the arm. The world coat uses the same
sheet: cuff rows for its trims, medallion for its panels, the lower rows for plain cloth. Writes albedo (roughness in no map) and normal.
"""
import math
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H, SS = 1024, 2048, 2
TRIM = 70            # px from the edge: the woven border
MEDAL = (494, 160)   # centre of the sleeve medallion
MEDAL_R = 70
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
rng = np.random.default_rng(1886)


def layer():
    im = Image.new("L", (W * SS, H * SS), 0)
    return im, ImageDraw.Draw(im)


def dab(d, x, y, r, v):
    """A round dab, repeated across the seam so the sheet wraps round the arm."""
    for dx in (-W, 0, W):
        d.ellipse([(x + dx - r) * SS, (y - r) * SS, (x + dx + r) * SS, (y + r) * SS], fill=v)


def stroke(d, pts, w0, w1, v):
    n = len(pts)
    for i, (x, y) in enumerate(pts):
        dab(d, x, y, w0 + (w1 - w0) * i / max(n - 1, 1), v)


def leaf(d, x, y, ang, curl, length, v):
    """One acanthus lobe: fat near its root, curling to a point."""
    for k in range(25):
        t = k / 24
        a = ang + curl * t * 0.75
        r = length * 0.16 * math.sin(math.pi * (0.12 + 0.88 * t) ** 0.7) + 0.5
        dab(d, x + math.cos(a) * length * t, y + math.sin(a) * length * t, r, v)


def scroll(d, cx, cy, r, turn, start, v):
    """A rinceau: a tapering spiral, fans of leaves sweeping off its outside, a bud in its eye."""
    pts = []
    n = int(r * 9)
    for i in range(n):
        t = i / n
        a = start + turn * t * 2 * math.pi * 1.6
        rr = r * (1 - t) ** 0.95 + 2
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    stroke(d, pts, max(1.3, r * 0.034), 0.9, v)
    dab(d, *pts[-1], r * 0.085 + 0.8, v)
    for k in range(6):
        i = int(n * (0.01 + 0.105 * k))
        x, y = pts[i]
        along = math.atan2(pts[i + 3][1] - y, pts[i + 3][0] - x)
        for fan, size in ((0.25, 0.62), (0.75, 0.46), (1.25, 0.30)):
            leaf(d, x, y, along - turn * fan, -turn, r * size * (1 - 0.1 * k), v)


def medallion(hi, lo, cx, cy, r):
    """Raised disc edge, guilloche ring, beads and the leaning B."""
    for rr, w in ((r, 5), (r * 0.93, 2), (r * 0.66, 3)):
        hi.ellipse([(cx - rr) * SS, (cy - rr) * SS, (cx + rr) * SS, (cy + rr) * SS], outline=255, width=int(w * SS))
    for k in range(44):
        a = 2 * math.pi * k / 44
        for s in (1, -1):
            pts = [(cx + math.cos(a + s * t * 0.34) * r * (0.69 + 0.21 * t), cy + math.sin(a + s * t * 0.34) * r * (0.69 + 0.21 * t)) for t in np.linspace(0, 1, 12)]
            stroke(lo, pts, 0.9, 0.9, 190)


def glyph(cx, cy, size, tilt):
    """The Bitcoin sign: a bold B with its two ticks above and below."""
    s = int(size * 4 * SS)
    im = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(FONT, int(size * 1.9 * SS))
    d.text((s / 2, s / 2), "B", font=f, fill=255, anchor="mm")
    x0, y0, x1, y1 = im.getbbox()
    w = (x1 - x0)
    for fx in (0.34, 0.60):
        x = x0 + w * fx
        t = w * 0.075
        for a, b in ((y0 - w * 0.22, y0 + 4), (y1 - 4, y1 + w * 0.22)):
            d.rectangle([x - t, a, x + t, b], fill=255)
    im = im.rotate(tilt, resample=Image.BICUBIC)
    out = Image.new("L", (W * SS, H * SS), 0)
    out.paste(im, (int(cx * SS - s / 2), int(cy * SS - s / 2)))
    return out


def arr(im, blur=0.0):
    if blur:
        im = im.filter(ImageFilter.GaussianBlur(blur * SS))
    return np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255


def smooth_noise(cells_x, cells_y):
    g = rng.random((cells_y + 1, cells_x))
    g = np.concatenate([g, g[:, :1]], 1).astype(np.float32)
    im = Image.fromarray(g).resize((W + W // cells_x, H), Image.BICUBIC).crop((0, 0, W, H))
    return np.asarray(im) - 0.5


def build():
    quiet, qd = layer()
    # scrolls on a loose brick pattern down the whole sleeve, mirrored row by row
    row = 0
    y = 350.0
    while y < H + 120:
        for c in range(4):
            x = (c + 0.5 * (row % 2)) * W / 4 + rng.uniform(-14, 14)
            turn = 1 if (c + row) % 2 else -1
            scroll(qd, x, y + rng.uniform(-10, 10), rng.uniform(66, 78), turn, rng.uniform(0, 6.28), 255)
            scroll(qd, x + W / 8, y + 78, rng.uniform(28, 36), -turn, rng.uniform(0, 6.28), 255)
        y += 156
        row += 1
    for x, y, rr, t, a in ((392, 262, 50, 1, 4.4), (600, 258, 46, -1, 5.2), (596, 120, 30, 1, 2.0), (384, 118, 32, -1, 1.0), (494, 300, 38, 1, 0.3)):
        scroll(qd, x, y, rr, t, a, 255)
    trim, td = layer()
    for yy, w in ((6, 6), (17, 2), (TRIM - 9, 2), (TRIM, 4)):
        td.rectangle([0, (yy - w) * SS, W * SS, (yy + w) * SS], fill=255)
    n = 24
    for k in range(n):
        x = (k + 0.5) * W / n
        scroll(td, x, 39 + (3 if k % 2 else -3), 15, 1 if k % 2 else -1, 0.4 if k % 2 else 2.7, 255)
    medal_hi, mh = layer()
    medal_lo, ml = layer()
    spots = [(MEDAL[0], MEDAL[1], MEDAL_R)]
    clear = np.ones((H, W), np.float32)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    for cx, cy, r in spots:
        medallion(mh, ml, cx, cy, r)
        clear *= np.clip((np.hypot(xx - cx, yy - cy) - r - 2) / 5, 0, 1)
    b = np.zeros((H, W), np.float32)
    for cx, cy, r in spots:
        b = np.maximum(b, arr(glyph(cx, cy, r * 0.5, -13), 0.8))
    below = np.clip((yy - TRIM - 6) / 5, 0, 1)
    q = arr(quiet, 1.2) * clear * below
    t = arr(trim, 0.9)
    m = np.maximum(arr(medal_hi, 0.9), arr(medal_lo, 0.5) * 0.6)
    # the sleeve's seam, off to one side of the medallion
    seam = np.exp(-((xx - 676) / 2.6) ** 2) * below
    weave = np.sin(xx * math.pi / 2.0 + np.floor(yy / 2) * math.pi / 2) * 0.5 + (rng.random((H, W)) - 0.5) * 0.8
    crease = smooth_noise(7, 12) * 1.0 + smooth_noise(17, 23) * 0.55
    height = q * 2.6 + t * 3.2 + m * 3.4 + b * 5.0 - seam * 4.0 + weave * 0.10 + crease * 26.0
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5
    gy = np.gradient(height, axis=0)
    k = 0.62
    nrm = np.dstack([-gx * k, gy * k, np.ones_like(gx)])            # +Y up, as Godot reads it
    nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
    raised = np.clip(q * 0.55 + t * 0.8 + m * 0.85 + b, 0, 1)
    soft = lambda a, s: np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(s)), np.float32) / 255
    cavity = np.clip(soft(raised, 4) - raised, 0, 1)
    base = np.array([176, 136, 74], np.float32)
    bright = np.array([250, 222, 158], np.float32)
    dark = np.array([74, 48, 18], np.float32)
    shade = (0.10 + crease * 0.55 + weave * 0.05)[..., None]
    col = base * (1 + shade)
    col = col + (bright - col) * (raised * 0.42)[..., None]
    col = col + (dark - col) * np.clip(cavity * 1.5 + seam * 0.7, 0, 0.85)[..., None]
    return np.clip(col, 0, 255).astype(np.uint8), np.clip(nrm * 127.5 + 127.5, 0, 255).astype(np.uint8)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "src/episode2/extras/costume"
    col, nrm = build()
    Image.fromarray(col).save(out + "/gold_coat_cloth_albedo.jpg", quality=90)
    Image.fromarray(nrm).save(out + "/gold_coat_cloth_normal.jpg", quality=92)
    print("wrote", out)
