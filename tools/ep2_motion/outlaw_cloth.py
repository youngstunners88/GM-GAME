"""Cloth-colour variants of the outlaw's base colour. Face, hands, belt, boots, the red bandana and the red hat band stay his own.
  python3 outlaw_cloth.py <mesh.npz: P (0..1 tall, y up), U, I> <base_1k.jpg> <out_prefix>   -> <out_prefix>_b.jpg, _c.jpg"""
import sys

import numpy as np
from PIL import Image, ImageFilter

z = np.load(sys.argv[1])
P, U, I = z["P"], z["U"], z["I"]
img = Image.open(sys.argv[2]).convert("RGB")
S = img.size[0]
rgb = np.asarray(img).astype(np.float32) / 255
pos = np.full((S, S, 3), np.nan, np.float32)
for t in I:
    a, b, c = U[t] * S
    x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 2, 0)
    x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 3, S)
    d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
    if abs(d) < 1e-9 or x1 <= x0 or y1 <= y0:
        continue
    gx, gy = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
    v = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / d
    w = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / d
    m = (v > -.6) & (w > -.6) & (v + w < 1.6)
    inside = (v >= 0) & (w >= 0) & (v + w <= 1)
    q = P[t[0]] + v[..., None] * (P[t[1]] - P[t[0]]) + w[..., None] * (P[t[2]] - P[t[0]])
    cur = pos[y0:y1, x0:x1]
    put = inside | (m & np.isnan(cur[..., 0]))
    cur[put] = q[put]
X, Y = np.abs(pos[..., 0] - (P[:, 0].max() + P[:, 0].min()) / 2), pos[..., 1]
lum = rgb @ np.array([.3, .59, .11], np.float32)
red = (rgb[..., 0] - np.maximum(rgb[..., 1], rgb[..., 2])) / (rgb.max(-1) + 1e-3)


def soft(m):
    return np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32)[..., None] / 255


sleeve = (X > .088) & (X < .352) & (Y > .72) & (Y < .885) & (red > .12)
vest = (X < .125) & (Y > .555) & (Y < .87) & (red < .2)
trousers = (Y > .203) & (Y < .50) & (X < .114) & (red < .3)
hat = (Y > .925) & (red < .26) & (lum > .07)
print({k: round(float(v.mean()), 4) for k, v in dict(sleeve=sleeve, vest=vest, trousers=trousers, hat=hat).items()})
LOOKS = {
    "b": {"sleeve": (.42, .47, .54, .95), "vest": (.46, .37, .29, .95), "trousers": (.37, .38, .41, 1.0), "hat": (.27, .24, .23, .8)},
    "c": {"sleeve": (.74, .66, .50, 1.15), "vest": (.27, .275, .29, .8), "trousers": (.55, .44, .30, 1.1), "hat": (.54, .45, .34, 1.15)},
}
for name, look in LOOKS.items():
    out = rgb.copy()
    for part, mask in (("sleeve", sleeve), ("vest", vest), ("trousers", trousers), ("hat", hat)):
        r, g, b, gain = look[part]
        c = np.array([r, g, b], np.float32)
        c = c / (c @ np.array([.3, .59, .11], np.float32))
        k = soft(mask)
        out = out * (1 - k) + np.clip(lum[..., None] * c * gain, 0, 1) * k
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save("%s_%s.jpg" % (sys.argv[3], name), quality=88)
