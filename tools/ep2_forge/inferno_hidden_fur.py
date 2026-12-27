#!/usr/bin/env python3
"""No black patch opens on Inferno when he moves: the skin that is covered while he stands is fur too.

The painter leaves a triangle it cannot see in the standing model on a black texel. When he reaches forward (the quad's handlebar) the
folds of his arms open and that skin shows. Each such triangle whose nearest painted skin is fur is laid flat on a patch of his own fur.
The back of his left arm reads a shadowed corner of the front picture, a dark blue patch beside his fur: it is laid flat the same way.
The picture is not changed, only where those triangles read it. Black triangles beside leather or cloth are left alone.
Runs last on a repainted model; safe to run again.

  python3 tools/ep2_forge/inferno_hidden_fur.py [glb] --check     # the gate (EP2_HIDDEN_FUR)
  python3 tools/ep2_forge/inferno_hidden_fur.py [glb]             # rewrite in place
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ep2_lips"))
from glb import Glb  # noqa: E402
from inferno_back_joints import GLB, names  # noqa: E402

MATERIAL = "InfernoBack"
BLACK = 6                               # a texel this dark or darker was never painted
FUR = (12, 75, 14)                      # painted fur: brightness from, to, and most difference between its channels
PATCH, HALF = (263, 1627), 44           # the fur patch in the 2048 picture: middle (x, y) and half its width, in texels
DENSITY = 505.0                         # texels per native metre, the same as the fur of his arms
NEAREST = 5                             # painted triangles asked what the hidden one lies in
POSE = "inferno_reach_pose.json"         # his joints on the quad: inferno_saddle_shot.tscn -- dump=<file>
COVER = 0.6                             # native metres: skin with something this near in front of it is covered
OPEN_REACH = 0.4                        # how much of the reach's light the uncovered skin takes
CHUNK = 400
ARM = ((0.24, 0.62), (1.33, 1.95), (-0.30, 0.03))    # the back of his left arm, native metres: x, y, z of a triangle's middle
FACES_BACK = 0.35                       # and its normal's most forward part
SHADOW = (20.0, 110.0, -0.5, 20.0)      # there: darker than, never brighter than, blue over red from, most colour
RIM = (80.0, 0.03)                      # ...or more than this share of it brighter than this (the picture's pale rim)
LEFT_DARK = 4                           # --check: triangles of that patch that may be left
BARY = np.array([(i, j, 6 - i - j) for i in range(7) for j in range(7 - i)]) / 6.0 * 0.94 + 0.02


def look(g):
    """The painted-back primitive: its triangles, their UVs, and which of them are black skin inside fur, black at all, or in the dark patch."""
    prim = next(p for m in g.j["meshes"] for p in m["primitives"] if g.j["materials"][p["material"]]["name"] == MATERIAL)
    pic = np.asarray(g.base_texture(prim["material"]))
    size = np.array([pic.shape[1], pic.shape[0]])
    a = prim["attributes"]
    tri = g.read(prim["indices"]).reshape(-1, 3).astype(int)
    pos, uv = g.read(a["POSITION"]).astype(float)[tri], g.read_float(a["TEXCOORD_0"]).astype(float)[tri]
    at = np.concatenate([uv, uv.mean(1, keepdims=True)], 1)
    t = np.clip((at * size).astype(int), 0, size - 1)
    col = pic[t[..., 1], t[..., 0]].astype(int)
    black = col.max(2).max(1) <= BLACK
    mid = col[:, 3]
    dark = shadow(pic, uv, pos) & ~black
    fur = dark | (mid.mean(1) > FUR[0]) & (mid.mean(1) < FUR[1]) & (np.ptp(mid, axis=1) < FUR[2])
    painted = np.where(~black)[0]
    centre, hidden = pos.mean(1), np.where(black)[0]
    inside = np.zeros(len(tri), bool)
    while len(hidden):                  # skin beside skin that was just found to be fur is asked again
        found = []
        for s in range(0, len(hidden), CHUNK):
            h = hidden[s:s + CHUNK]
            d = ((centre[h, None] - centre[painted][None]) ** 2).sum(2)
            near = painted[np.argpartition(d, NEAREST, 1)[:, :NEAREST]]
            found.append(fur[near].mean(1) > 0.5)
        found = np.concatenate(found)
        if not found.any():
            break
        inside[hidden[found]] = fur[hidden[found]] = True
        painted, hidden = np.concatenate([painted, hidden[found]]), hidden[~found]
    return prim, pic, tri, pos, inside, black, dark


def shadow(pic, uv, pos):
    """The triangles on the back of his left arm that show the front picture's shadow and pale rim."""
    size = np.array([pic.shape[1], pic.shape[0]])
    t = np.clip((np.einsum("bk,tkd->tbd", BARY, uv) * size).astype(int), 0, size - 1)
    col = pic[t[..., 1], t[..., 0]].astype(float)
    mean, light = col.mean(1), col.mean((1, 2))
    n = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0])
    back = n[:, 2] <= FACES_BACK * np.linalg.norm(n, axis=1)
    c = pos.mean(1)
    here = back & np.all([(c[:, k] > lo) & (c[:, k] < hi) for k, (lo, hi) in enumerate(ARM)], axis=0)
    fur = (light < SHADOW[1]) & (np.ptp(col, axis=2).mean(1) < SHADOW[3])
    rim = (col.mean(2) > RIM[0]).mean(1) > RIM[1]
    return here & fur & (rim | (light < SHADOW[0]) | (mean[:, 2] - mean[:, 0] > SHADOW[2]))


def check(g):
    *_, inside, black, dark = look(g)
    ok = not inside.any() and len(black) > 1000 and dark.sum() <= LEFT_DARK
    print("[%s] no unpainted black skin inside his fur (%d triangles; %d more lie under leather or cloth), no dark patch behind his left arm (%d)"
          % ("PASS" if ok else "FAIL", inside.sum(), (black & ~inside).sum(), dark.sum()))
    print("EP2_HIDDEN_FUR: 1 checks, %d FAIL" % (0 if ok else 1))
    return 0 if ok else 1


def lay_flat(pos):
    """Each triangle seen along its widest side, in texels from the patch's middle, folded back into the patch."""
    n = np.abs(np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0])).argmax(1)
    plane = np.array([[2, 1], [0, 2], [0, 1]])[n]
    flat = np.take_along_axis(pos, plane[:, None, :].repeat(3, 1), 2) * DENSITY
    flat[..., 1] *= -1.0
    c = flat.mean(1, keepdims=True)
    reach = np.abs(flat - c).max(1, keepdims=True)
    room = np.maximum(HALF - reach, 1e-3)
    fold = np.abs(np.mod(c + room, 4.0 * room) - 2.0 * room) - room
    return np.clip(flat - c + fold, -HALF, HALF)


def in_the_open(at, tri):
    """Which of the triangles `at` (n, 3, 3) nothing of `tri` (m, 3, 3) covers: a ray from the middle, straight out, meets no skin."""
    n = np.cross(at[:, 1] - at[:, 0], at[:, 2] - at[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    start = at.mean(1) + n * 0.002
    a, b, c = tri[:, 0], tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]
    free = np.ones(len(at), bool)
    for i in range(len(at)):
        h = np.cross(n[i], c)
        det = (b * h).sum(1)
        det = np.where(np.abs(det) < 1e-12, 1e-12, det)
        s = start[i] - a
        u = (s * h).sum(1) / det
        q = np.cross(s, b)
        v = (q @ n[i]) / det
        t = (c * q).sum(1) / det
        free[i] = not ((u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0) & (t < COVER)).any()
    return free


def round_arm(g, prim, pos, corners, body):
    """Normals for the corners of laid skin on his left arm that is covered while he stands, which of it that is, and which of it is drawn
    inside out. It shows only when he reaches (POSE): the light falls on it there as on a round arm, straight out from its middle."""
    joints = names(g)
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), POSE)) as f:
        pose = {n: np.array(v).reshape(3, 4) for n, v in json.load(f).items()}
    ibm = g.read(g.j["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    a = prim["attributes"]
    w = g.read_float(a["WEIGHTS_0"]).astype(float)[corners]
    move = np.einsum("vk,vkij->vij", w / w.sum(1, keepdims=True), (np.array([pose[n] for n in joints]) @ ibm)[g.read(a["JOINTS_0"])[corners]])
    at = np.einsum("vij,vj->vi", move[:, :, :3], pos[corners]) + move[:, :, 3]
    top, elbow = pose["LeftArm"][:, 3], pose["LeftForeArm"][:, 3]
    along = np.clip((at - top) @ (elbow - top) / ((elbow - top) @ (elbow - top)), 0.0, 1.0)
    out = at - top - along[:, None] * (elbow - top)
    p = at.reshape(-1, 3, 3)
    flat = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    covered = ~in_the_open(pos[corners].reshape(-1, 3, 3), body)
    away = (flat * out.reshape(-1, 3, 3).sum(1)).sum(1) < 0.0
    out = np.einsum("vji,vj->vi", move[:, :, :3], out)
    return (out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)).reshape(-1, 3, 3), covered, away & covered


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else GLB
    g = Glb(path)
    if "--check" in sys.argv:
        return check(g)
    prim, pic, tri, pos, inside, _, dark = look(g)
    inside |= dark
    if not inside.any():
        print("no black skin inside his fur")
        return 0
    x, y = PATCH
    patch = pic[y - HALF:y + HALF, x - HALF:x + HALF].astype(int)
    assert (patch.mean(2) > FUR[0]).mean() > 0.95 and (np.ptp(patch, axis=2) < FUR[2]).mean() > 0.95, "the fur patch is not fur in this picture: choose another"
    a = prim["attributes"]
    skin, out = g.read(a["POSITION"]).astype(float), g.read_float(a["NORMAL"]).astype(float)
    c = pos.mean(1)
    hidden = inside & (c[:, 0] > ARM[0][0]) & (c[:, 1] > ARM[1][0]) & (c[:, 1] < ARM[1][1])
    turned, away = out[tri[inside]], np.zeros(inside.sum(), bool)
    lit, covered, away[hidden[inside]] = round_arm(g, prim, skin, tri[hidden].ravel(), pos)
    k = np.where(covered, 1.0, OPEN_REACH)[:, None, None]       # skin that shows in both poses is lit halfway between them
    mix = turned[hidden[inside]] * (1.0 - k) + lit * k
    turned[hidden[inside]] = mix / np.maximum(np.linalg.norm(mix, axis=2, keepdims=True), 1e-9)
    order = tri[inside]
    order[away] = order[away][:, ::-1]
    turned[away] = turned[away][:, ::-1]
    tri[inside] = order
    pos = skin[tri]
    corners = tri[inside].ravel()
    uv = (np.array(PATCH) + lay_flat(pos[inside]).reshape(-1, 2)) / np.array([pic.shape[1], pic.shape[0]])
    count = g.j["accessors"][a["POSITION"]]["count"]
    for key, index in list(a.items()):
        acc = g.j["accessors"][index]
        old = g.read(index)
        new = old[corners]
        if key == "TEXCOORD_0":
            new = uv.astype(np.float32) if old.dtype == np.float32 else np.round(uv * np.iinfo(old.dtype).max).astype(old.dtype)
        if key == "NORMAL":
            n = turned.reshape(-1, 3)
            new = n.astype(np.float32) if old.dtype == np.float32 else np.round(n * np.iinfo(old.dtype).max).astype(old.dtype)
        a[key] = g.add(np.concatenate([old, new]), acc["type"], 34962, acc.get("normalized", False), key == "POSITION")
    assert not prim.get("targets"), "blend shapes would need the new corners too"
    tri[inside] = count + np.arange(len(corners)).reshape(-1, 3)
    kind = np.uint16 if count + len(corners) < 65535 else np.uint32
    prim["indices"] = g.add(tri.reshape(-1, 1).astype(kind), "SCALAR", 34963)
    print("%d triangles laid on fur, %d corners added" % (inside.sum(), len(corners)))
    g.save(path)
    return check(Glb(path))


if __name__ == "__main__":
    sys.exit(main())
