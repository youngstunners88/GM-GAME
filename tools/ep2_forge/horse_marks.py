#!/usr/bin/env python3
"""Bakes src/episode2/extras/town/horse_marks.png from horse.glb: red = white on the snout, green = hoof, in the horse's own UVs."""
import json, os, struct
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HORSE = os.path.join(ROOT, "src/episode2/assets/town/horse.glb")
OUT = os.path.join(ROOT, "src/episode2/extras/town/horse_marks.png")
SIZE, FINAL = 2048, 512
POLL, NOSE = np.array([0.93, 1.80]), np.array([1.165, 1.375])  # the face's line from between the ears to the nostrils (x, y)
MID = 0.022  # the middle of the head across (z)
CORONET = (0.070, 0.082)  # a hoof ends over this height


def ramp(lo, hi, v):
    t = np.clip((v - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def read(glb):
    data = open(glb, "rb").read()
    n = struct.unpack("<I", data[12:16])[0]
    j, blob = json.loads(data[20:20 + n]), data[28 + n:]

    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        kind = {5121: "u1", 5123: "<u2", 5126: "<f4", 5125: "<u4"}[a["componentType"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(blob, kind, a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide)

    prim = j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    weights = acc(at["WEIGHTS_0"]).astype(float)
    weights /= weights.sum(1, keepdims=True)
    joints, names = acc(at["JOINTS_0"]), [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
    share = lambda who: (weights * np.isin(joints, [names.index(w) for w in who])).sum(1)
    return acc(at["POSITION"]), acc(at["NORMAL"]), acc(at["TEXCOORD_0"]), acc(prim["indices"]).reshape(-1, 3), share


def main():
    pos, nrm, uv, tris, share = read(HORSE)
    head, hoof = share(["head"]), share(["FL_ho", "FR_ho", "HL_ho", "HR_ho"])
    verts = np.column_stack([pos, nrm, head, hoof])
    texel = np.zeros((SIZE, SIZE, verts.shape[1]))
    drawn = np.zeros((SIZE, SIZE), bool)
    for t in tris[(head[tris].max(1) > 0.3) | (hoof[tris].max(1) > 0.3)]:
        a, b, c = uv[t] * SIZE
        lo, hi = np.floor(np.min([a, b, c], 0)).astype(int), np.ceil(np.max([a, b, c], 0)).astype(int) + 1
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        u = ((b[1] - c[1]) * (xs + 0.5 - c[0]) + (c[0] - b[0]) * (ys + 0.5 - c[1])) / den
        v = ((c[1] - a[1]) * (xs + 0.5 - c[0]) + (a[0] - c[0]) * (ys + 0.5 - c[1])) / den
        on = (u >= -0.02) & (v >= -0.02) & (u + v <= 1.02) & (xs < SIZE) & (ys < SIZE) & (xs >= 0) & (ys >= 0)
        w = np.stack([u[on], v[on], 1 - u[on] - v[on]], 1)
        texel[ys[on], xs[on]] = w @ verts[t]
        drawn[ys[on], xs[on]] = True
    x, y, z = texel[..., 0], texel[..., 1], texel[..., 2]
    line = NOSE - POLL
    length = np.linalg.norm(line)
    line = line / length
    along = ((x - POLL[0]) * line[0] + (y - POLL[1]) * line[1]) / length
    facing = (texel[..., 3] * -line[1] + texel[..., 4] * line[0]) / np.maximum(np.linalg.norm(texel[..., 3:6], axis=2), 1e-6)
    wobble = 0.018 * np.sin(z * 70 + 1.0) + 0.010 * np.sin(z * 163 + y * 40)
    snip = ramp(0.70, 0.86, along + wobble)
    half = 0.020 + 0.018 * ramp(0.25, 0.75, along) + 0.012 * ramp(0.30, 0.10, along)
    blaze = ramp(half + 0.012, half - 0.006, np.abs(z - MID) + wobble * 0.25) * ramp(0.35, 0.65, facing) * ramp(0.08, 0.18, along)
    white = np.maximum(snip, blaze) * (texel[..., 6] > 0.5)
    gold = ramp(CORONET[1], CORONET[0], y) * (texel[..., 7] > 0.3)
    image = np.zeros((SIZE, SIZE, 3), np.uint8)
    image[..., 0], image[..., 1] = white * 255, gold * 255
    # carry the edge colours out into the gaps between UV islands, so that mipmaps do not pull in black
    for _ in range(12):
        grown = np.array(Image.fromarray(image).filter(ImageFilter.MaxFilter(3)))
        near = np.array(Image.fromarray(drawn).convert("L").filter(ImageFilter.MaxFilter(3))) > 0
        image[near & ~drawn] = grown[near & ~drawn]
        drawn |= near
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(image).resize((FINAL, FINAL), Image.BOX).save(OUT, optimize=True)
    print(OUT, os.path.getsize(OUT), "bytes; white", int((white > 0.5).sum()), "gold", int((gold > 0.5).sum()), "texels")


if __name__ == "__main__":
    main()
