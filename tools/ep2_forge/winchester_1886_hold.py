#!/usr/bin/env python3
"""The two details of the hand scanned with the Winchester 1886 that the player looks at up close.

leaf   the medallion on the bracer: the leaf, its dark ground and its relief, copied from the founder's picture of the same bracer.
thumb  the thumb beside the rifle, all that shows of the hand when he aims: whole leather with a seam and knuckle folds, a joint and a round
       tip in place of the scan's torn texels. Its colours, brightness and tint are his leather's (olive_gloves.py).
Only texels of the disc and the thumb, the thumb's own points and a few flecks of steel on it change. Running it again repaints the same places;
the thumb's shape and flecks are done once (the glove surface remembers it in "extras").

  python3 tools/ep2_forge/winchester_1886_hold.py        # after olive_gloves.py and part_scan_arm.py; numpy scipy pillow opencv-python-headless
"""
import os

import cv2
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

import olive_gloves as og
import part_scan_arm as arm

NAME = "winchester_1886"
DONE = "thumb_shaped"

# the medallion on the rifle, model metres, and in the picture, pixels
LEAF_AT = np.array([.2092, .1276, -.1270])
LEAF_OUT = np.array([.319, .546, -.775])
LEAF_R = .0310
PICTURE = os.path.join(os.path.dirname(os.path.dirname(og.EP2.rstrip("/"))), "design/ep2/lil_blunt/refs/founder_sharps_hold_behind.jpg")
HIS_LEAF = np.array([722., 793.])
HIS_LEAF_R = 90.
LEAF_RELIEF = .0008
LEAF_TONE = np.array([.84, .82, .60])                  # the picture's studio bronze as brass under this rifle's stronger light
LEAF_SHINE = (255, 230, 0)                             # dull brass: rough, no mirror

# the seam along the thumb, from the ball to the tip, model metres
SEAM = np.array([(.1010, .2580, .0660), (.0821, .2675, .1001), (.0741, .2724, .1148), (.0662, .2776, .1268), (.0560, .2887, .1442), (.0492, .2988, .1595),
                 (.0450, .3056, .1721), (.0440, .3095, .1870), (.0450, .3080, .1990)])
THUMB_OUT = np.array([.62, .70, -.35])                 # from the wood through the thumb to the open air
THUMB_R = .032
REACH = (.022, .034)                                   # whole new leather this near the seam, the scan's own from here on
# along the thumb (metres from the seam's start): folds over the joint, and how far the outline stands out or in
FOLDS = [(.074, .0011), (.081, .0016), (.089, .0010), (.121, .0007)]
OUTLINE = [(0, 0), (.040, .0), (.062, -.0016), (.081, .0030), (.104, -.0014), (.126, .0042), (.145, .0036), (.165, .002)]
FLECK_NEAR = .013
THUMB_LIGHT = 34.0                                     # Lab lightness: as much light comes off it as off the rest of this glove (ep2_gun_light_test)
HIS_LEATHER = (slice(1330, 1490), slice(520, 680))     # a clean piece of the back of his glove
GRAIN_SIZE = 3400.                                     # its texels per metre on this rifle


def surface_points(g, tris, size):
    """The 3D point under every texel the faces cover (and half a texel round them), and which face it is (-1 none)."""
    pos, face = np.zeros((size, size, 3)), np.full((size, size), -1)
    for i, t in enumerate(tris):
        q = (g.uv[t] % 1.0) * size - .5
        lo = np.maximum(np.floor(q.min(0) - 1.5), 0).astype(int)
        hi = np.minimum(np.ceil(q.max(0) + 1.5), size - 1).astype(int)
        x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(d) < 1e-9:
            continue
        a = ((q[1, 1] - q[2, 1]) * (x - q[2, 0]) + (q[2, 0] - q[1, 0]) * (y - q[2, 1])) / d
        b = ((q[2, 1] - q[0, 1]) * (x - q[2, 0]) + (q[0, 0] - q[2, 0]) * (y - q[2, 1])) / d
        w = np.stack([a, b, 1 - a - b], -1)
        m = (w.min(-1) >= -1e-6) | ((face[y, x] < 0) & (w.min(-1) > -.6))
        pos[y[m], x[m]] = (w @ g.pos[t])[m]
        face[y[m], x[m]] = i
    return pos, face


def bumps(height, pos, on):
    """Tangent-space normals (OpenGL green) of a height in metres laid over the surface points."""
    n = np.zeros(height.shape + (3,))
    n[..., 2] = 1
    for axis, c, sign in ((1, 0, -1), (0, 1, 1)):
        ahead, back = np.roll(height, -1, axis), np.roll(height, 1, axis)
        step = np.linalg.norm(np.roll(pos, -1, axis) - np.roll(pos, 1, axis), axis=-1)
        near = np.roll(on, -1, axis) & np.roll(on, 1, axis) & (step > 1e-6) & (step < .008)
        n[..., c] = np.where(near, sign * (ahead - back) / np.maximum(step, 1e-6), 0)
    return n / np.linalg.norm(n, axis=-1)[..., None]


def lay(old, new, share):
    """`new` over `old`, `share` (0..1) of it."""
    out = old * (1 - share[..., None]) + new * share[..., None]
    return np.clip(np.round(out), 0, 255).astype(np.uint8)


def sample(picture, x, y):
    return cv2.remap(picture.astype("f4"), x.astype("f4"), y.astype("f4"), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)


def leaf(g, _his, size, tris):
    """Per texel of an atlas `size` wide: his medallion's colour, its height, how much of it applies, the surface points."""
    pos, face = surface_points(g, tris, size)
    away = np.array(arm.ARMS[NAME][0]["axis"], float)
    out = LEAF_OUT / np.linalg.norm(LEAF_OUT)
    down = away - out * (away @ out)
    down /= np.linalg.norm(down)
    right = np.cross(out, down) * -1                    # seen from outside, the leaf's tip toward the hand
    p = pos - LEAF_AT
    x, y, z = p @ right, p @ down, p @ out
    r = np.hypot(x, y)
    on = (face >= 0) & (np.abs(z) < .012)
    k = HIS_LEAF_R / LEAF_R
    at = HIS_LEAF[0] + x * k, HIS_LEAF[1] + y * k
    picture = cv2.imread(PICTURE)[..., ::-1].astype(float)
    picture = gaussian_filter(picture, (1.2, 1.2, 0))
    lamp = gaussian_filter(picture, (45, 45, 0))         # the studio's own light and tint across the disc
    picture = picture / lamp * np.array([96., 88., 74.])
    colour = np.clip(sample((picture - 62) * 1.35 + 50, *at), 8, 255) * LEAF_TONE
    light = gaussian_filter(og.lab(picture.reshape(-1, 3)).reshape(picture.shape)[..., 0], 1.5)
    height = np.clip((sample(light, *at) - 26) / 34, 0, 1) * LEAF_RELIEF
    return colour, height, np.where(on, np.clip((LEAF_R - r) / .0015, 0, 1), 0), pos


def along_seam(p):
    """For every point: metres along the seam, and metres off it to the outer (+) or the wood's side (-)."""
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(SEAM, axis=0), axis=1))]
    line = np.arange(0, s[-1], .0005)
    pts = np.stack([np.interp(line, s, SEAM[:, c]) for c in range(3)], 1)
    pts = gaussian_filter(pts, (8, 0), mode="nearest")
    d, i = cKDTree(pts).query(p)
    ahead = np.gradient(pts, axis=0)
    ahead /= np.linalg.norm(ahead, axis=1)[:, None]
    side = np.cross(ahead[i], THUMB_OUT / np.linalg.norm(THUMB_OUT))
    past = np.einsum("nc,nc->n", p - pts[i], ahead[i])
    return line[i] + past, np.copysign(d, np.einsum("nc,nc->n", p - pts[i], side)), d


def thumb(g, his, size, tris):
    pos, face = surface_points(g, tris, size)
    on = face >= 0
    s, off, d = (np.zeros(face.shape) for _ in range(3))
    s[on], off[on], d[on] = along_seam(pos[on])
    lab = og.lab(his.atlas[HIS_LEATHER].reshape(-1, 3)).reshape(160, 160, 3)
    grain = lab[..., 0] - gaussian_filter(lab[..., 0], 14)
    fine = sample(grain, (s * GRAIN_SIZE + 40) % 318, (off * GRAIN_SIZE + 160) % 318)
    broad = np.sin(s * 95 + off * 60) * np.sin(off * 120 - s * 40 + 1.0)
    height = fine * 3e-6 + broad * .0001
    dark = np.zeros_like(s)
    groove = np.exp(-(off / .0011) ** 2)
    welt = np.exp(-((np.abs(off) - .0032) / .0016) ** 2)
    height += welt * .00025 - groove * .0004
    dark += groove * 19 - welt * 4
    stitch = np.exp(-((np.abs(off) - .0034) / .0006) ** 2) * (np.abs((s / .0052) % 1 - .5) < .28)
    dark += stitch * 8
    for at, deep in FOLDS:
        bow = at + (off / .024) ** 2 * .006 + np.sin(off * 330 + at * 900) * .0008
        fade = np.clip(1 - np.abs(off) / .026, 0, 1) ** .5 * np.clip((np.abs(off) - .0015) / .004, .25, 1)
        fold = np.exp(-((s - bow) / .0013) ** 2) * fade
        lip = np.exp(-((s - bow - .0034) / .0022) ** 2) * fade
        height += (lip * .55 - fold) * deep * .3
        dark += (fold * 12 - lip * 4) * deep / .0016
    share = np.where(on, np.clip((REACH[1] - d) / (REACH[1] - REACH[0]), 0, 1), 0)
    return fine, broad, dark, height, share, pos


def shape(g, glove):
    """A joint and a round tip, by moving the thumb's points along their own way out of it."""
    pts = np.unique(g.tris[glove])
    near = pts[g.pos[pts][:, 2] > -.1]
    s, _, d = along_seam(g.pos[near])
    way = THUMB_OUT / np.linalg.norm(THUMB_OUT)
    acc = g.j["accessors"][g.j["meshes"][0]["primitives"][0]["attributes"]["NORMAL"]]
    normal = g.read(g.j["meshes"][0]["primitives"][0]["attributes"]["NORMAL"])[near]
    _, one = np.unique(np.round(g.pos[near], 5), axis=0, return_inverse=True)
    one = one.reshape(-1)
    mean = np.stack([np.bincount(one, normal[:, c]) for c in range(3)], 1)
    mean = (mean / (np.linalg.norm(mean, axis=1)[:, None] + 1e-9))[one]
    push = np.interp(s, *zip(*OUTLINE)) * np.clip((REACH[1] - d) / .016, 0, 1) * np.clip(mean @ way + .35, 0, 1)
    pos = g.pos.copy()
    pos[near] += (mean * push[:, None]).astype("f4")
    a = g.j["accessors"][g.j["meshes"][0]["primitives"][0]["attributes"]["POSITION"]]
    v = g.j["bufferViews"][a["bufferView"]]
    at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    assert v.get("byteStride", 12) == 12 and acc["count"] == len(pos)
    g.bin[at:at + pos.size * 4] = pos.astype("<f4").tobytes()
    a["min"], a["max"] = pos.min(0).astype(float).tolist(), pos.max(0).astype(float).tolist()
    smooth_normals(g, glove, near[d < REACH[1]], pos)
    print("thumb: %d points moved, at most %.1f mm" % ((np.abs(push) > 1e-4).sum(), np.abs(push).max() * 1000))
    g.pos = pos


def smooth_normals(g, glove, points, pos):
    """The normals of these points, from the glove's faces as they now stand: points that share a place share one."""
    tri = g.tris[glove]
    way = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    _, one = np.unique(np.round(g.pos, 5), axis=0, return_inverse=True)
    one = one.reshape(-1)
    total = np.zeros((one.max() + 1, 3))
    for c in range(3):
        np.add.at(total, one[tri[:, c]], way)
    new = total[one[points]]
    a = g.j["accessors"][g.j["meshes"][0]["primitives"][0]["attributes"]["NORMAL"]]
    v = g.j["bufferViews"][a["bufferView"]]
    normal = g.read(g.j["meshes"][0]["primitives"][0]["attributes"]["NORMAL"]).copy()
    new = new / (np.linalg.norm(new, axis=1)[:, None] + 1e-15)
    turned = np.degrees(np.arccos(np.clip(np.einsum("nc,nc->n", new, normal[points]), -1, 1)))
    print("thumb: normals turned by %.0f degrees in the middle, %.0f at most" % (np.median(turned), turned.max()))
    normal[points] = new.astype("f4")
    at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    g.bin[at:at + normal.size * 4] = normal.astype("<f4").tobytes()


def take_flecks(g, glove):
    """Scraps of the steel's surface that lie on the thumb join the glove."""
    mid = g.pos[g.tris[0]].mean(1)
    s, _, d = along_seam(mid)
    look = np.median(og.texels(g, g.tris[0]), 1)
    steel = (look[:, 1] > look[:, 0] - 2.5) & (look.sum(1) > 150)          # the wood beside it is darker and red
    fleck = steel & (d < FLECK_NEAR) & (s > .09) & (mid[:, 0] > .033)
    prims, acc = g.j["meshes"][0]["primitives"], g.j["accessors"]
    for i, t in ((0, g.tris[0][~fleck]), (glove, np.concatenate([g.tris[glove], g.tris[0][fleck]]))):
        acc.append({"bufferView": g.add_view(t.astype("<u4").tobytes()), "componentType": 5125, "count": t.size, "type": "SCALAR"})
        prims[i]["indices"] = len(acc) - 1
        g.tris[i] = t
    og._drop_unused_accessors(g.j)
    print("thumb: %d flecks of steel taken into the glove" % fleck.sum())


def main():
    g, his = og.Glb(og.GUNS[NAME]["path"]), og.Glb(og.HIS)
    glove = g.glove_prim
    leather = g.j["materials"][g.j["meshes"][0]["primitives"][glove]["material"]]
    if not leather.get("extras", {}).get(DONE):
        take_flecks(g, glove)
        shape(g, glove)
        leather["extras"] = {DONE: True}
    hand = g.tris[glove][g.pos[g.tris[glove]].mean(1)[:, 2] > -.1]
    gun = g.tris[0][np.linalg.norm(g.pos[g.tris[0]].mean(1) - LEAF_AT, axis=1) < .06]
    his_lab = og.his_leather()
    tone = np.quantile(his_lab[:, 0], np.linspace(0, 1, 25))
    bins = np.clip(np.searchsorted(tone, his_lab[:, 0]) - 1, 0, 23)
    middle = [[np.median(his_lab[bins == b, c]) for b in range(24)] for c in range(3)]

    normals, shine = g.picture("normalTexture"), g.picture("metallicRoughnessTexture")
    colour, _, share, _ = leaf(g, his, g.atlas.shape[0], gun)
    g.atlas = lay(g.atlas, colour, share)
    fine, broad, dark, _, share, _ = thumb(g, his, g.atlas.shape[0], hand)
    light = np.clip(THUMB_LIGHT + fine * .45 + broad * 2.5 - dark, 3, 95)
    leathery = og.rgb8(np.stack([light.ravel()] + [np.interp(light.ravel(), middle[0], middle[c]) for c in (1, 2)], 1)).reshape(light.shape + (3,))
    g.atlas = lay(g.atlas, leathery, share)
    g.set_picture("baseColorTexture", g.atlas)

    small = normals.shape[0]
    for make, tris in ((leaf, gun), (thumb, hand)):
        *_, height, share, pos = make(g, his, small, tris)
        normals = lay(normals, bumps(height, pos, share > 0) * 127.5 + 127.5, share)
        if make is leaf:
            shine = lay(shine, np.full(shine.shape, LEAF_SHINE, float), share)
    g.set_picture("normalTexture", normals)
    g.set_picture("metallicRoughnessTexture", shine)
    g.save()


if __name__ == "__main__":
    main()
