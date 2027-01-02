#!/usr/bin/env python3
"""The gold coat on Lil Blunt's whole body: a frock coat grown round lil_blunt_hero.glb in its own rest pose, on its own bones.

  python3 tools/ep2_forge/lil_blunt_gold_coat.py      (numpy and Pillow; writes src/episode2/extras/costume/lil_blunt_gold_coat.glb)

Its uv is the sheet of gold_coat_cloth.py: trim rows along every edge, the medallion on breasts and skirts, scrollwork elsewhere.
"""
import math

import numpy as np

from renegade_coat_off import accessor, normals, read, smooth, write

SRC = "src/episode2/assets/lil_blunt_hero.glb"
OUT = "src/episode2/extras/costume/lil_blunt_gold_coat.glb"
AROUND = 56
GAP = 0.42                     # half the open front, radians
WAIST, HEM, COLLAR = 0.80, 0.40, 1.10
SHEET_U, SHEET_V = 0.90, 1.85  # metres the sheet covers
TRIM_V = 0.036
MEDAL_UV, MEDAL_R = (494 / 1024, 160 / 2048), (72 / 1024, 72 / 2048)
PLAIN = 0.84                   # the cloth's shade beside the medallions, which stand out in full gold
SCUFF = (0.80, 0.865)          # angle, height on the left breast


class Cloth:
    def __init__(self):
        self.P, self.U, self.J, self.W, self.C, self.F = [], [], [], [], [], []

    def add(self, p, uv, weights, shade=1.0):
        weights = [(b, w) for b, w in weights if w > 1e-4][:4]
        total = sum(w for _, w in weights)
        self.P.append(p)
        self.U.append(uv)
        self.J.append([b for b, _ in weights] + [0] * (4 - len(weights)))
        self.W.append([w / total for _, w in weights] + [0.0] * (4 - len(weights)))
        self.C.append([shade, shade, shade, 1.0])
        return len(self.P) - 1

    def grid(self, rows):
        for a, b in zip(rows, rows[1:]):
            for k in range(len(a) - 1):
                self.F += [(a[k], a[k + 1], b[k]), (a[k + 1], b[k + 1], b[k])]


def main():
    j, buf = read(SRC)
    prim = j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    P = accessor(j, buf, at["POSITION"]).astype(float)
    J, W = accessor(j, buf, at["JOINTS_0"]).astype(int), accessor(j, buf, at["WEIGHTS_0"]).astype(float)
    W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
    skin = j["skins"][0]
    bone = {j["nodes"][n]["name"]: i for i, n in enumerate(skin["joints"])}
    inv_bind = accessor(j, buf, skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    at_bone = {n: np.linalg.inv(inv_bind[i])[:3, 3] for n, i in bone.items()}

    def on(*names):
        return sum(W[:, k] * np.isin(J[:, k], [bone[n] for n in names]) for k in range(4))

    cloth = Cloth()
    spine = ["Hips", "Spine02", "Spine01", "Spine", "neck"]
    heights = np.array([at_bone[n][1] for n in spine])
    trunk = P[on("Hips", "Spine02", "Spine01", "Spine", "LeftUpLeg", "RightUpLeg") > 0.55]

    def middle(y):
        return np.array([np.interp(y, heights, [at_bone[n][i] for n in spine]) for i in (0, 2)])

    # how far the trunk reaches by height and angle, angle 0 = his front, rising to his left
    levels = np.linspace(0.52, COLLAR, 30)
    reach = np.zeros((len(levels), AROUND))
    angles = np.linspace(-math.pi, math.pi, AROUND, endpoint=False)
    for i, y in enumerate(levels):
        near = trunk[np.abs(trunk[:, 1] - y) < 0.035]
        d = near[:, [0, 2]] - middle(y)
        a, r = np.arctan2(d[:, 0], d[:, 1]), np.hypot(d[:, 0], d[:, 1])
        for k, t in enumerate(angles):
            gap = np.abs((a - t + math.pi) % (2 * math.pi) - math.pi)
            sel = r[gap < 0.22]
            # below the ribs it goes over the holster and the pouches he wears
            reach[i, k] = np.percentile(sel, 99 if y < 0.86 else 92) if len(sel) > 3 else np.nan
    row_mean = np.nanmean(reach, 1, keepdims=True)
    reach = np.where(np.isnan(reach), row_mean, reach).clip(0.13, 0.31)
    low = levels < 0.86
    reach[low] = np.maximum(reach[low], np.maximum(np.roll(reach[low], 1, 1), np.roll(reach[low], -1, 1)))
    for i in range(len(levels) - 2, -1, -1):          # it hangs straight down from the widest thing above
        if levels[i] < WAIST:
            reach[i] = np.maximum(reach[i], reach[i + 1] * 0.99)
    for _ in range(3):
        reach = (np.roll(reach, 1, 1) + reach * 2 + np.roll(reach, -1, 1)) / 4
        pad = np.vstack([reach[:1], reach, reach[-1:]])
        reach = (pad[:-2] + 2 * pad[1:-1] + pad[2:]) / 4

    def radius(y, t):
        k = ((t + math.pi) / (2 * math.pi) * AROUND) % AROUND
        k0, f = int(k) % AROUND, k - int(k)
        col = reach[:, k0] * (1 - f) + reach[:, (k0 + 1) % AROUND] * f
        r = float(np.interp(y, levels, col)) + 0.022
        if y < WAIST:
            down = (WAIST - y) / (WAIST - HEM)
            r += 0.035 * down + 0.012 * down * math.sin(t * 9)
        return r * (1 - 0.20 * float(smooth(1.04, COLLAR, y)))

    def surface(y, t, out=0.0):
        c = middle(max(y, heights[0]))
        r = radius(y, t) + out
        return np.array([c[0] + math.sin(t) * r, y, c[1] + math.cos(t) * r])

    def trunk_weights(y, t):
        if y < heights[0]:
            down = min(1.0, (heights[0] - y) / 0.30)
            side = math.sin(t)
            leg = 0.42 * down
            return [(bone["Hips"], 1 - leg), (bone["LeftUpLeg"], leg * (0.5 + 0.5 * side)), (bone["RightUpLeg"], leg * (0.5 - 0.5 * side))]
        i = int(np.clip(np.searchsorted(heights, y) - 1, 0, 3))
        f = float(np.clip((y - heights[i]) / (heights[i + 1] - heights[i]), 0, 1))
        return [(bone[spine[i]], 1 - f), (bone[spine[i + 1]], f)]

    def scuffed(t, y):
        d = math.hypot((t - SCUFF[0]) * 0.2, y - SCUFF[1])
        return 1.0 - 0.86 * float(smooth(0.026, 0.008, d))

    # skirt and body in one sheet, open in front, trims along the opening, the hem and the collar
    ts = np.linspace(GAP, 2 * math.pi - GAP, 90)
    ts = np.concatenate([[GAP, GAP + 0.10, GAP + 0.16], ts[(ts > GAP + 0.18) & (ts < 2 * math.pi - GAP - 0.18)], [2 * math.pi - GAP - 0.16, 2 * math.pi - GAP - 0.10, 2 * math.pi - GAP]])
    ups = np.concatenate([[0.0, 0.022, 0.045], np.arange(0.06, COLLAR - HEM - 0.04, 0.018), [COLLAR - HEM - 0.022, COLLAR - HEM]]) / (COLLAR - HEM)
    rows = []
    for up in ups:
        row = []
        for t0 in ts:
            # below his chin in front, up his neck behind; the front falls open toward the top
            behind = 0.5 - 0.5 * math.cos(t0)
            top = 0.955 + (COLLAR - 0.955) * float(smooth(0.10, 0.62, behind))
            y = HEM + (top - HEM) * up
            open_ = 0.34 * float(smooth(0.62, 1.0, up))
            t = math.pi + (t0 - math.pi) * (math.pi - GAP - open_) / (math.pi - GAP)
            edge = min(t0 - GAP, 2 * math.pi - GAP - t0) * 0.22
            rim = min(edge, y - HEM, top - y)
            u, v = t * 0.24 / SHEET_U, 0.17 + (COLLAR - y) / SHEET_V
            if rim < 0.045:
                u, v = (t * 0.24 if rim < edge else y) / SHEET_U, rim / 0.045 * TRIM_V
            near_front = t if t < math.pi else t - 2 * math.pi
            row.append(cloth.add(surface(y, t), (u, v), trunk_weights(y, t), (1.0 if rim < 0.045 else PLAIN) * scuffed(near_front, y)))
        rows.append(row)
    cloth.grid(rows)

    def medal(t0, y0, r):
        """Drawn in mirror writing: every room shows his body mirrored (Ep2Interlude._build_hero)."""
        rows = []
        for ring in range(6):
            rr = r * ring / 5
            row = []
            for k in range(25):
                a = 2 * math.pi * k / 24
                dx, dy = math.cos(a) * rr, math.sin(a) * rr
                p = surface(y0 + dy, t0 + dx / radius(y0, t0), 0.004)
                row.append(cloth.add(p, (MEDAL_UV[0] - dx / r * MEDAL_R[0], MEDAL_UV[1] - dy / r * MEDAL_R[1]), trunk_weights(y0 + dy, t0)))
            rows.append(row)
        cloth.grid(rows[::-1])

    for s in (1, -1):
        medal(s * 1.05, 0.90, 0.062)
        medal(s * 0.86, 0.64, 0.066)
        medal(s * 0.84, 0.49, 0.060)
        medal(math.pi + s * 0.62, 0.55, 0.066)
    medal(math.pi, 0.88, 0.095)

    # sleeves: shoulder to the glove's cuff, round the leaves
    for side in ("Left", "Right"):
        a, b, h = at_bone[side + "Arm"], at_bone[side + "ForeArm"], at_bone[side + "Hand"]
        root = at_bone[side + "Shoulder"] * 0.45 + a * 0.55
        upper, fore = np.linalg.norm(b - a), np.linalg.norm(h - b)
        arm = P[on(side + "Arm", side + "ForeArm") > 0.6]
        rows = []
        ref = None
        ds = np.linspace(-np.linalg.norm(a - root), upper + fore * 0.52, 26)
        total = ds[-1]
        for n, d in enumerate(ds):
            bend = float(smooth(upper - 0.05, upper + 0.05, d))
            d1, d2 = (b - a) / upper, (h - b) / fore
            axis = d1 * (1 - bend) + d2 * bend
            axis /= np.linalg.norm(axis)
            c = a + (a - root) / max(np.linalg.norm(a - root), 1e-6) * d if d < 0 else (a + d1 * d if d < upper else b + d2 * (d - upper))
            rel = arm - c
            along = rel @ axis
            off = np.linalg.norm(rel - np.outer(along, axis), axis=1)
            sel = off[(np.abs(along) < 0.03) & (off < 0.2)]
            r = float(np.clip(np.percentile(sel, 90) if len(sel) > 5 else 0.1, 0.085, 0.118)) + 0.010
            ref = np.cross(axis, [0.0, 0.0, 1.0]) if ref is None else ref - axis * (ref @ axis)
            ref = ref / np.linalg.norm(ref)
            other = np.cross(axis, ref)
            left = total - d
            v = left / 0.045 * TRIM_V if left < 0.045 else 0.036 + (left - 0.045) / SHEET_V
            sh = float(smooth(0.03, -0.04, d))
            weights = [(bone[side + "Arm"], (1 - bend) * (1 - 0.8 * sh)), (bone[side + "ForeArm"], bend), (bone[side + "Shoulder"], 0.8 * sh * (1 - bend))]
            row = []
            for k in range(29):
                t = 2 * math.pi * k / 28
                wr = r * (1 + 0.03 * math.sin(t * 3 + d * 60))
                row.append(cloth.add(c + (ref * math.cos(t) + other * math.sin(t)) * wr, (k / 28, v), weights, 1.0 if left < 0.045 else PLAIN))
            rows.append(row)
        cloth.grid(rows)

    V, F = np.array(cloth.P), np.array(cloth.F)
    print("coat", len(V), "corners", len(F), "faces")
    mesh = {"POSITION": V.astype(np.float32), "NORMAL": normals(V, F).astype(np.float32), "TEXCOORD_0": np.array(cloth.U, np.float32),
            "COLOR_0": np.array(cloth.C, np.float32), "JOINTS_0": np.array(cloth.J, np.uint8), "WEIGHTS_0": np.array(cloth.W, np.float32),
            "indices": F.ravel().astype(np.uint16)}
    write(OUT, j, buf, skin, ["GoldCoat", mesh])


if __name__ == "__main__":
    main()
