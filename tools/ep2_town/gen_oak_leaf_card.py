"""Oak leaf-cluster card for the auction grounds' landmark oaks (2026-11-29).
Procedural, no source images (licence-clean). Draws twigs then ~150 lobed oak leaves into a 512x512 RGBA card,
greens varied leaf to leaf, darker toward the cluster's core so a canopy of cards reads with depth.
  ~/tools/venv-mocap/bin/python tools/ep2_town/gen_oak_leaf_card.py src/episode2/extras/auction/oak/oak_leaves.png
"""
import sys, math
import numpy as np, cv2

S = 512
rng = np.random.default_rng(1129)
img = np.zeros((S, S, 4), np.float32)


def leaf_poly(length, width):
    # oak outline: 5-6 rounded lobes per side, narrow base, rounded tip
    pts_l, pts_r = [], []
    n = 60
    lobes = rng.integers(4, 6)
    for i in range(n + 1):
        t = i / n
        env = math.sin(math.pi * min(1.0, t * 1.08)) ** 0.75 * (0.55 + 0.45 * t)
        lobe = 0.62 + 0.38 * abs(math.sin(t * lobes * math.pi))
        w = width * env * lobe
        y = -t * length
        pts_l.append((-w, y)); pts_r.append((w, y))
    return np.array(pts_l + pts_r[::-1], np.float32)


def draw_leaf(cx, cy, ang, length, col):
    poly = leaf_poly(length, length * 0.36)
    c, s = math.cos(ang), math.sin(ang)
    rot = poly @ np.array([[c, s], [-s, c]], np.float32) + (cx, cy)
    mask = np.zeros((S, S), np.uint8)
    cv2.fillPoly(mask, [rot.astype(np.int32)], 255, cv2.LINE_AA)
    m = (mask.astype(np.float32) / 255.0)[..., None]
    # shading across the leaf: lighter on one half, midrib darker
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    side = ((xx - cx) * c + (yy - cy) * s) / (length * 0.36 + 1e-3)
    shade = 1.0 + 0.12 * np.clip(side, -1, 1)
    leafcol = np.empty((S, S, 3), np.float32)
    for k in range(3):
        leafcol[..., k] = col[k] * shade
    rib = np.zeros((S, S), np.uint8)
    tip = (cx + s * length * 0.95, cy - c * length * 0.95)
    cv2.line(rib, (int(cx), int(cy)), (int(tip[0]), int(tip[1])), 255, 1, cv2.LINE_AA)
    leafcol *= (1.0 - 0.25 * rib[..., None] / 255.0)
    img[..., :3] = img[..., :3] * (1 - m) + leafcol * m
    img[..., 3:] = np.maximum(img[..., 3:], m)


# twigs from the stem at the bottom centre outward
twig = np.zeros((S, S, 4), np.float32)
tips = []
for i in range(11):
    a = -math.pi / 2 + (i - 5) * 0.27 + rng.normal(0, 0.07)
    x0, y0 = 256.0, 470.0
    L = rng.uniform(250, 330)
    x1, y1 = x0 + math.cos(a) * L, y0 + math.sin(a) * L
    cv2.line(twig, (int(x0), int(y0)), (int(x1), int(y1)), (0.20, 0.14, 0.09, 1.0), 4, cv2.LINE_AA)
    for k in range(10):
        t = 0.18 + 0.82 * k / 9
        tips.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, a))
img[:] = twig
centre = np.array([256.0, 230.0])
for (x, y, a) in sorted(tips, key=lambda p: -math.hypot(p[0] - 256, p[1] - 230)):
    for _ in range(6):
        ang = a + math.pi / 2 + rng.normal(0, 0.9)
        d = math.hypot(x - centre[0], y - centre[1]) / 260.0
        base = np.array([0.29, 0.49, 0.13]) * (0.60 + 0.62 * d)          # core in shade, rim leaves lit
        hue = rng.normal(0, 1)
        col = base + np.array([0.045 * hue, 0.03 * hue, 0.01 * hue]) + rng.normal(0, 0.012, 3)
        if rng.random() < 0.10:
            col += np.array([0.10, 0.12, 0.02])                            # young, lighter green leaves
        px, py = x + rng.normal(0, 15), y + rng.normal(0, 15)
        if 30 < px < S - 30 and 30 < py < S - 30:
            draw_leaf(px, py, ang, rng.uniform(30, 46), np.clip(col, 0, 1))

# L8 (FIX THE SHIT 6, founder 2026-12-17: "fix the trees"): twigs and rim leaves ran into the card's left and right borders, so every
# card in the crown ended in a straight cut (the "chopped" flat edges against the sky). The cluster now feathers out to nothing inside a
# disc well clear of all four borders: no card can ever show its edge. tests/ep2_fix6_test.gd checks the border stays empty.
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
rad = np.hypot(xx - S / 2, yy - S / 2) / (S / 2)
img[..., 3] *= np.clip((0.94 - rad) / 0.16, 0.0, 1.0) ** 0.8
out = np.clip(img, 0, 1)
out = (out * 255).astype(np.uint8)
# bleed colour under transparent pixels so mips never fringe dark/white
a = out[..., 3]
col = out[..., :3].copy()
blur = cv2.dilate(col, np.ones((9, 9), np.uint8))
col[a < 8] = blur[a < 8]
out[..., :3] = col
cv2.imwrite(sys.argv[1], cv2.cvtColor(out, cv2.COLOR_RGBA2BGRA), [cv2.IMWRITE_PNG_COMPRESSION, 9])
print("wrote", sys.argv[1], "coverage %.2f" % (a > 128).mean())
