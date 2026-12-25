#!/usr/bin/env python3
"""Give the barman real hands: five fingers and a thumb with their bones, grafted at the wrist from the stockpile crew's weighmaster
(src/episode2/extras/stockpile/crew/crew_weighmaster.glb, the same rig naming).

The barman's mitts are cut off at the wrist; the donor's hands are turned, scaled and stitched to the cut ring, their wrists swollen or
narrowed to his. His body, clips and textures are untouched; his elbow and wrist joints are first seated in the middle of his arms (seat_arm_bones); the hands are a second surface with their own small texture,
its tone matched to his forearm at the seam. New bones: LeftHandThumb1 .. RightHandPinky3, children of his hand bones.

    python3 tools/ep2_motion/graft_bartender_hands.py [--in GLB] [--out GLB]     # numpy + Pillow; refuses a GLB that already has fingers
"""
from __future__ import annotations

import argparse
import io
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
BARMAN = ROOT / "src/episode2/assets/town/bartender.glb"
DONOR = ROOT / "src/episode2/extras/stockpile/crew/crew_weighmaster.glb"
FINGERS = [f"Hand{f}{i}" for f in ("Thumb", "Index", "Middle", "Ring", "Pinky") for i in (1, 2, 3)]
HAND_LEN = 0.117          # wrist to the middle fingertip in his mesh units (0.979 tall = 1.76 m): 21 cm, a stout man's hand
CUT_BACK = 0.034          # the cut lies this far up the forearm from the wrist joint: the narrowest of his wrist
BLEND = 0.088             # over this length past the cut the donor's girth goes from his wrist's to its own
HAND_TEX = 512
TYPES = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, path: Path):
        b = path.read_bytes()
        n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        self.bin = b[28 + n:]
        self.arr = [self._read(a) for a in self.j["accessors"]]
        self.img = [self._view(i["bufferView"]) for i in self.j.get("images", [])]

    def _view(self, i: int) -> bytes:
        v = self.j["bufferViews"][i]
        return self.bin[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]

    def _read(self, a: dict) -> np.ndarray:
        t, c = np.dtype(TYPES[a["componentType"]]), WIDTH[a["type"]]
        v = self.j["bufferViews"][a["bufferView"]]
        at, stride = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride") or t.itemsize * c
        raw = np.frombuffer(self.bin, np.uint8)
        idx = at + np.arange(a["count"])[:, None] * stride + np.arange(t.itemsize * c)[None]
        return np.frombuffer(raw[idx].tobytes(), t).reshape(a["count"], c).copy()

    def add(self, data: np.ndarray, comp: int, kind: str, bounds: bool = False) -> int:
        a = {"componentType": comp, "count": len(data), "type": kind}
        if bounds:
            a["min"], a["max"] = [float(x) for x in data.min(0)], [float(x) for x in data.max(0)]
        self.j["accessors"].append(a)
        self.arr.append(data.astype(TYPES[comp]))
        return len(self.arr) - 1

    def write(self, path: Path) -> None:
        used = sorted({v for m in self.j["meshes"] for p in m["primitives"] for v in [*p["attributes"].values(), p["indices"]]}
                      | {s["inverseBindMatrices"] for s in self.j["skins"]}
                      | {v for an in self.j.get("animations", []) for s in an["samplers"] for v in (s["input"], s["output"])})
        new = {o: i for i, o in enumerate(used)}
        out, views, accs = bytearray(), [], []

        def put(raw: bytes, target: int | None = None) -> int:
            while len(out) % 4:
                out.append(0)
            views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(raw)} | ({"target": target} if target else {}))
            out.extend(raw)
            return len(views) - 1
        index = {p["indices"] for m in self.j["meshes"] for p in m["primitives"]}
        vert = {v for m in self.j["meshes"] for p in m["primitives"] for v in p["attributes"].values()}
        for o in used:
            a = {k: v for k, v in self.j["accessors"][o].items() if k not in ("bufferView", "byteOffset")}
            a["bufferView"] = put(self.arr[o].tobytes(), 34963 if o in index else 34962 if o in vert else None)
            accs.append(a)
        for m in self.j["meshes"]:
            for p in m["primitives"]:
                p["attributes"] = {k: new[v] for k, v in p["attributes"].items()}
                p["indices"] = new[p["indices"]]
        for s in self.j["skins"]:
            s["inverseBindMatrices"] = new[s["inverseBindMatrices"]]
        for an in self.j.get("animations", []):
            for s in an["samplers"]:
                s["input"], s["output"] = new[s["input"]], new[s["output"]]
        for im, raw in zip(self.j["images"], self.img):
            im["bufferView"] = put(raw)
        self.j["accessors"], self.j["bufferViews"] = accs, views
        while len(out) % 4:
            out.append(0)
        self.j["buffers"] = [{"byteLength": len(out)}]
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(out)) + struct.pack("<II", len(js), 0x4E4F534A) + js
                         + struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def unit(v: np.ndarray) -> np.ndarray:
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def across(v: np.ndarray, axis: np.ndarray) -> np.ndarray:
    return unit(v - axis * (v @ axis))


def rests(g: Glb) -> tuple[dict, list]:
    s = g.j["skins"][0]
    names = [g.j["nodes"][k]["name"] for k in s["joints"]]
    inv = g.arr[s["inverseBindMatrices"]].reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    return {n: np.linalg.inv(m) for n, m in zip(names, inv)}, names


def weld(p: np.ndarray, tris: np.ndarray, tol: float) -> np.ndarray:
    _, inv = np.unique(np.round(p / tol).astype(np.int64), axis=0, return_inverse=True)
    return inv.reshape(-1)[tris]


def rim_loop(p: np.ndarray, tris: np.ndarray, near: np.ndarray, tol: float) -> list[int]:
    """The longest open edge loop among vertices marked `near`: one vertex index per step."""
    w = weld(p, tris, tol)
    rep: dict[int, int] = {}
    for a, b in zip(w.reshape(-1), tris.reshape(-1)):
        rep.setdefault(int(a), int(b))
    count: dict[tuple[int, int], int] = {}
    for t in w:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            if a != b:
                count[(min(a, b), max(a, b))] = count.get((min(a, b), max(a, b)), 0) + 1
    link: dict[int, list[int]] = {}
    for (a, b), n in count.items():
        if n == 1 and near[rep[a]] and near[rep[b]]:
            link.setdefault(a, []).append(b)
            link.setdefault(b, []).append(a)
    best: list[int] = []
    seen: set[int] = set()
    for s in link:
        if s in seen:
            continue
        loop, cur, prev = [s], s, -1
        seen.add(s)
        while True:
            step = [x for x in link[cur] if x != prev and x not in seen]
            if not step:
                break
            prev, cur = cur, step[0]
            seen.add(cur)
            loop.append(cur)
        if len(loop) > len(best):
            best = loop
    return [rep[x] for x in best]


def slice_plane(P, attrs, tris, keep):
    """Clip triangles to keep >= 0, cutting the ones that cross (attributes interpolated). `attrs` is a list of per-vertex arrays."""
    P, attrs, keep = P.copy(), [a.astype(float).copy() for a in attrs], keep.copy()
    newP, newA, cache, out = [], [[] for _ in attrs], {}, []

    def cut(a: int, b: int) -> int:
        key = (min(a, b), max(a, b))
        if key not in cache:
            a, b = key
            t = keep[a] / (keep[a] - keep[b])
            newP.append(P[a] + (P[b] - P[a]) * t)
            for k, at in enumerate(attrs):
                newA[k].append(at[a] + (at[b] - at[a]) * t)
            cache[key] = len(P) + len(newP) - 1
        return cache[key]
    for t in tris:
        s = keep[t] >= 0
        if s.all():
            out.append(t)
        elif s.any():
            poly = []
            for i in range(3):
                a, b = int(t[i]), int(t[(i + 1) % 3])
                if s[i]:
                    poly.append(a)
                if s[i] != s[(i + 1) % 3]:
                    poly.append(cut(a, b))
            out += [[poly[0], poly[i], poly[i + 1]] for i in range(1, len(poly) - 1)]
    if newP:
        P = np.r_[P, np.array(newP)]
        attrs = [np.r_[a, np.array(n)] for a, n in zip(attrs, newA)]
    return P, attrs, np.array(out, int)


def quat_mat(q: np.ndarray) -> np.ndarray:
    x, y, z, w = q / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def mat_quat(r: np.ndarray) -> np.ndarray:
    k = np.array([[r[0, 0] - r[1, 1] - r[2, 2], 0, 0, 0], [r[0, 1] + r[1, 0], r[1, 1] - r[0, 0] - r[2, 2], 0, 0],
                  [r[0, 2] + r[2, 0], r[1, 2] + r[2, 1], r[2, 2] - r[0, 0] - r[1, 1], 0], [r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1], r.trace()]]) / 3
    _, v = np.linalg.eigh(k, "L")
    q = v[:, -1]
    return q if q[3] >= 0 else -q


def seat_arm_bones(man: Glb, skin_at) -> None:
    """His elbow and wrist joints lay some 8 cm in front of the arm they move, so a turned wrist swung the hand off the forearm. Put them
    in the middle of the arm. The skin's rest shape and every pose of his clips stay exactly as they were."""
    j = man.j
    skin = j["skins"][0]
    ids = {j["nodes"][k]["name"]: k for k in skin["joints"]}
    parent = {c: i for i, n in enumerate(j["nodes"]) for c in n.get("children", [])}
    old, names = rests(man)
    new = {n: m.copy() for n, m in old.items()}
    for side in ("Left", "Right"):
        e, w = old[side + "ForeArm"][:3, 3], old[side + "Hand"][:3, 3]
        ax = unit(w - e)
        c = skin_at - e
        t = c @ ax
        off = c - ax * t[:, None]
        m = (np.sign(e[0]) * skin_at[:, 0] > 0.12) & (t > 0.03) & (t < 0.105) & (np.linalg.norm(off, axis=1) < 0.1)
        mid = (off[m].min(0) + off[m].max(0)) / 2
        mid -= ax * (mid @ ax)
        new[side + "ForeArm"][:3, 3] = e + mid
        new[side + "Hand"][:3, 3] = w + mid
        s = old[side + "Arm"][:3, 3]
        a, b = unit(old[side + "Arm"][:3, 1]), unit(e + mid - s)                 # the upper arm's own axis follows the elbow
        v, cs = np.cross(a, b), a @ b
        k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
        new[side + "Arm"][:3, :3] = (np.eye(3) + k + k @ k / (1 + cs)) @ old[side + "Arm"][:3, :3]
        print(f"{side} elbow and wrist moved by {np.round(mid, 3)}")
    fix = {n: np.linalg.inv(old[n]) @ new[n] for n in names}

    def local(n: int) -> np.ndarray:
        x = j["nodes"][n]
        m = np.eye(4)
        m[:3, :3] = quat_mat(np.array(x.get("rotation", [0, 0, 0, 1.0]))) * np.array(x.get("scale", [1, 1, 1.0]))
        m[:3, 3] = x.get("translation", [0, 0, 0])
        return m

    def solve(loc: dict) -> dict:
        g: dict = {}

        def world(n: int) -> np.ndarray:
            if n not in g:
                g[n] = (world(parent[n]) if n in parent else np.eye(4)) @ loc.get(n, local(n))
            return g[n]
        want = {ids[n]: world(ids[n]) @ fix[n] for n in names}
        return {k: np.linalg.inv(want[parent[k]] if parent[k] in want else world(parent[k])) @ m for k, m in want.items()}
    rest = solve({})
    arms = [ids[s + b] for s in ("Left", "Right") for b in ("Arm", "ForeArm", "Hand")]
    for an in j.get("animations", []):
        ch = {(c["target"]["node"], c["target"]["path"]): an["samplers"][c["sampler"]] for c in an["channels"]}
        times = np.unique(np.concatenate([man.arr[x["input"]][:, 0] for x in an["samplers"]]))

        def value(n: int, path: str, t: float, default):
            x = ch.get((n, path))
            if x is None:
                return np.array(default, float)
            ti, v = man.arr[x["input"]][:, 0].astype(float), man.arr[x["output"]].astype(float)
            i = int(np.clip(np.searchsorted(ti, t) - 1, 0, max(len(ti) - 2, 0)))
            if len(ti) == 1:
                return v[0]
            f = np.clip((t - ti[i]) / (ti[i + 1] - ti[i]), 0, 1)
            b = v[i + 1] if path != "rotation" or v[i] @ v[i + 1] >= 0 else -v[i + 1]
            return v[i] * (1 - f) + b * f
        out = {n: ([], [], []) for n in arms}
        for t in times:
            loc = {}
            for n in ids.values():
                x = j["nodes"][n]
                m = np.eye(4)
                m[:3, :3] = quat_mat(value(n, "rotation", t, x.get("rotation", [0, 0, 0, 1.0]))) * value(n, "scale", t, x.get("scale", [1, 1, 1.0]))
                m[:3, 3] = value(n, "translation", t, x.get("translation", [0, 0, 0]))
                loc[n] = m
            now = solve(loc)
            for n in arms:
                sc = np.linalg.norm(now[n][:3, :3], axis=0)
                q = mat_quat(now[n][:3, :3] / sc)
                if out[n][1] and out[n][1][-1] @ q < 0:
                    q = -q
                for lst, v in zip(out[n], (now[n][:3, 3], q, sc)):
                    lst.append(v)
        ti = man.add(times.reshape(-1, 1), 5126, "SCALAR", True)
        for n in arms:
            for path, v, kind in zip(("translation", "rotation", "scale"), out[n], ("VEC3", "VEC4", "VEC3")):
                if (n, path) in ch:
                    ch[(n, path)]["input"], ch[(n, path)]["output"] = ti, man.add(np.array(v), 5126, kind)
                    ch[(n, path)]["interpolation"] = "LINEAR"
    for n in arms:
        m = rest[n]
        sc = np.linalg.norm(m[:3, :3], axis=0)
        j["nodes"][n].update(translation=m[:3, 3].tolist(), rotation=mat_quat(m[:3, :3] / sc).tolist(), scale=sc.tolist())
        j["nodes"][n].pop("matrix", None)
    inv = np.stack([np.linalg.inv(new[n]).T.reshape(16) for n in names])
    skin["inverseBindMatrices"] = man.add(inv, 5126, "MAT4")


def ease(a: float, b: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def follow_arm(P: np.ndarray, dense: np.ndarray, names: list, rb: dict, side: str) -> None:
    """His sleeve and forearm follow the arm inside them. Half of that skin was weighted to his body (the arm lay fused to his flank), so it
    stayed behind or tore off at the cuff whenever the arm lifted."""
    s, e, w = (rb[side + b][:3, 3] for b in ("Arm", "ForeArm", "Hand"))
    upper, fore = np.linalg.norm((e - s)[:2]), np.linalg.norm(w - e)
    far = w + unit(w - e) * 0.13
    top = s + np.array([0.0, 0.0, 0.75 * (e - s)[2]])         # the middle of his sleeve at the shoulder: it hangs behind the joint
    best, along = np.full(len(P), 9.0), np.zeros(len(P))
    at = 0.0
    for p, q in ((top, e), (e, far)):
        ln = np.linalg.norm(q - p)
        t = np.clip((P - p) @ (q - p) / ln ** 2, 0, 1)
        d = np.linalg.norm(P - p - (q - p) * t[:, None], axis=1)
        along = np.where(d < best, at + t * ln, along)
        best = np.minimum(best, d)
        at += ln
    keep = (1 - ease(0.056, 0.076, best)) * ease(0.10 * upper, 0.90 * upper, along) * (np.sign(e[0]) * P[:, 0] > 0)
    ke, kw = ease(-0.045, 0.045, along - upper), ease(-0.02, 0.02, along - upper - fore)
    new = np.zeros_like(dense)
    new[:, names.index(side + "Arm")] = 1 - ke
    new[:, names.index(side + "ForeArm")] = ke * (1 - kw)
    new[:, names.index(side + "Hand")] = ke * kw
    dense[:] = dense * (1 - keep)[:, None] + new * keep[:, None]


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--in", dest="src", type=Path, default=BARMAN)
    ap.add_argument("--out", type=Path, default=BARMAN)
    o = ap.parse_args()
    man, don = Glb(o.src), Glb(DONOR)
    names = rests(man)[1]
    rd, dn = rests(don)
    if "LeftHandIndex1" in names:
        raise SystemExit("he already has fingers: run it on the GLB from before the graft (git show <commit>:<path>)")
    pr = man.j["meshes"][0]["primitives"][0]
    at = pr["attributes"]
    keys = list(at)
    P = man.arr[at["POSITION"]].astype(float)
    J, W = man.arr[at["JOINTS_0"]].astype(int), man.arr[at["WEIGHTS_0"]].astype(float)
    tris = man.arr[pr["indices"]].reshape(-1, 3).astype(int)
    dp = don.j["meshes"][0]["primitives"][0]
    da = dp["attributes"]
    DP, DN, DU = (don.arr[da[k]].astype(float) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
    DJ, DW = don.arr[da["JOINTS_0"]].astype(int), don.arr[da["WEIGHTS_0"]].astype(float)
    dt = don.arr[dp["indices"]].reshape(-1, 3).astype(int)
    dtex = Image.open(io.BytesIO(don.img[don.j["textures"][don.j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]])).convert("RGB")
    btex = Image.open(io.BytesIO(man.img[man.j["textures"][man.j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]])).convert("RGB")

    def sample(im: Image.Image, uv: np.ndarray) -> np.ndarray:
        px = np.asarray(im)
        x = np.clip((uv[:, 0] % 1.0) * im.width, 0, im.width - 1).astype(int)
        y = np.clip((uv[:, 1] % 1.0) * im.height, 0, im.height - 1).astype(int)
        return px[y, x].astype(float)

    body_uv = man.arr[at["TEXCOORD_0"]].astype(float)[tris].mean(1)
    col = sample(btex, body_uv)
    seat_arm_bones(man, P[tris].mean(1)[(col[:, 0] > 1.5 * col[:, 2]) & (col[:, 0] > 60)])
    rb = rests(man)[0]
    N, U = man.arr[at["NORMAL"]].astype(float), man.arr[at["TEXCOORD_0"]].astype(float)
    dense = np.zeros((len(P), len(names)))
    np.add.at(dense, (np.arange(len(P))[:, None], J), W)
    ddense = np.zeros((len(DP), len(dn)))
    np.add.at(ddense, (np.arange(len(DP))[:, None], DJ), DW)
    for side in ("Left", "Right"):
        follow_arm(P, dense, names, rb, side)
    out = {k: [] for k in ("P", "N", "U", "W", "T")}
    base = 0
    tones = []
    new_names, new_rest = [], {}
    all_names = names + [s + f for s in ("Left", "Right") for f in FINGERS]
    for side in ("Left", "Right"):
        hb, fb = rb[side + "Hand"], rb[side + "ForeArm"]
        wrist = hb[:3, 3]
        axis = unit(wrist - fb[:3, 3])
        fwd = across(np.array([0.0, 0.0, 1.0]), axis)
        palm = np.cross(axis, fwd) if side == "Left" else np.cross(fwd, axis)
        # --- cut off the mitt: everything of this arm past the plane
        arm = dense[:, [names.index(side + b) for b in ("Arm", "ForeArm", "Hand")]].sum(1)
        s = (P - wrist) @ axis + CUT_BACK
        near = np.linalg.norm((P - wrist) - axis * ((P - wrist) @ axis)[:, None], axis=1) < 0.13
        mine = (arm > 0.5) & near
        # half of the mitt is weighted to his hips (it lay fused to them): his skin's colour tells it from the apron
        tone = sample(btex, U[tris].mean(1))
        t_mine = (mine[tris].sum(1) >= 2) | (near[tris].all(1) & (tone[:, 0] > 1.5 * tone[:, 2]) & (tone[:, 0] > 60) & (np.sign(wrist[0]) * P[tris].mean(1)[:, 0] > 0.17))
        other, limb = tris[~t_mine], tris[t_mine]
        P, (N, U, dense), limb = slice_plane(P, [N, U, dense], limb, -((P - wrist) @ axis + CUT_BACK))
        # --- the donor's hand in his frame
        h = rd[side + "Hand"][:3, 3]
        dal = unit(rd[side + "HandMiddle1"][:3, 3] - h)
        dth = across(rd[side + "HandIndex1"][:3, 3] - rd[side + "HandPinky1"][:3, 3], dal)
        dpl = np.cross(dal, dth) if side == "Left" else np.cross(dth, dal)
        turn = np.stack([axis, fwd, palm], 1) @ np.stack([dal, dth, dpl], 1).T
        cols = [dn.index(side + b) for b in ["ForeArm", "Hand"] + FINGERS]
        own = ddense[:, cols].sum(1) > 0.6
        reach = ((DP - h) @ dal)[own].max()
        k = HAND_LEN / reach
        q = (DP - h) @ turn.T * k + wrist
        qn = DN @ turn.T
        t = dt[own[dt].all(1)]
        q, (qn, qu, qw), t = slice_plane(q, [qn, DU, ddense], t, (q - wrist) @ axis + CUT_BACK - 0.0015)
        use = np.unique(t)
        # --- fit its wrist to his: radius by angle, faded out over BLEND
        limb_near = np.abs((P - wrist) @ axis + CUT_BACK) < 1e-5
        ring_b = rim_loop(P, limb, limb_near, 1e-5)
        ring_d = rim_loop(q, t, np.abs((q - wrist) @ axis + CUT_BACK - 0.0015) < 1e-5, 1e-5)
        mid_b = P[ring_b].mean(0)
        mid_d = q[ring_d].mean(0)

        def polar(x: np.ndarray, c: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
            d = x - c
            u, v = d @ fwd, d @ palm
            return np.arctan2(v, u), np.hypot(u, v)

        def girth(ring: np.ndarray, c: np.ndarray):
            a, r = polar(ring, c)
            i = np.argsort(a)
            return lambda x: np.interp(x, a[i], r[i], period=2 * np.pi)
        gb, gd = girth(P[ring_b], mid_b), girth(q[ring_d], mid_d)
        along = (q - wrist) @ axis + CUT_BACK
        f = np.clip(along / BLEND, 0, 1)
        f = 1 - f * f * (3 - 2 * f)
        a, r = polar(q, mid_d)
        want = r * (1 + (gb(a) / np.maximum(gd(a), 1e-5) - 1) * f)
        # the last of any offset between the two wrists
        shift = (mid_b - mid_d) - axis * ((mid_b - mid_d) @ axis)
        q = q + shift + (np.cos(a) * (want - r))[:, None] * fwd + (np.sin(a) * (want - r))[:, None] * palm
        print(f"{side}: scale {k:.3f}, rings {len(ring_b)} / {len(ring_d)}, girth his {gb(a).mean():.4f} hers {gd(a).mean():.4f}, {len(t)} triangles")
        # --- the band between the two rings, wound outwards
        ab, _ = polar(P[ring_b], mid_b)
        ad, _ = polar(q[ring_d], mid_b)
        ib, idd = [ring_b[i] for i in np.argsort(ab)], [ring_d[i] for i in np.argsort(ad)]
        ab, ad = np.sort(ab), np.sort(ad)
        remap = -np.ones(len(q), int)
        remap[use] = np.arange(len(use))
        nb = len(use)
        # his ring again on this surface: his place, his normal and weights, the donor's nearest texel
        ruv = qu[[idd[int(np.argmin(np.abs(np.angle(np.exp(1j * (ad - x))))))] for x in ab]]
        band = []
        i = kk = 0
        while i < len(ib) or kk < len(idd):
            na = ab[i + 1] if i + 1 < len(ib) else ab[(i + 1) % len(ib)] + 2 * np.pi
            nd = ad[kk + 1] if kk + 1 < len(idd) else ad[(kk + 1) % len(idd)] + 2 * np.pi
            A, D = nb + i % len(ib), int(remap[idd[kk % len(idd)]])
            if kk >= len(idd) or (i < len(ib) and na <= nd):
                band.append([A, D, nb + (i + 1) % len(ib)])
                i += 1
            else:
                band.append([A, D, int(remap[idd[(kk + 1) % len(idd)]])])
                kk += 1
        hw = np.zeros((len(q), len(all_names)))
        hw[:, names.index(side + "ForeArm")] = qw[:, dn.index(side + "ForeArm")]
        hw[:, names.index(side + "Hand")] = qw[:, dn.index(side + "Hand")]
        for fn in FINGERS:
            hw[:, all_names.index(side + fn)] = qw[:, dn.index(side + fn)]
        rw = np.zeros((len(ib), len(all_names)))
        rw[:, :len(names)] = dense[ib]
        VP = np.r_[q[use], P[ib]]
        VN = np.r_[qn[use], N[ib]]
        T = np.r_[remap[t], np.array(band)]
        c0 = VP[T].mean(1) - mid_b
        fn_ = np.cross(VP[T[:, 1]] - VP[T[:, 0]], VP[T[:, 2]] - VP[T[:, 0]])
        side_out = np.einsum("ij,ij->i", fn_[len(t):], c0[len(t):] - axis * (c0[len(t):] @ axis)[:, None])
        if side_out.sum() < 0:                             # one winding for the whole band
            T[len(t):] = T[len(t):][:, ::-1]
        T = np.r_[T, T[len(t):][:, ::-1]]                  # and both faces, so no sliver of it can show the dark inside
        out["P"].append(VP)
        out["N"].append(VN)
        out["U"].append(np.r_[qu[use], ruv])
        out["W"].append(np.r_[hw[use], rw])
        out["T"].append(T + base)
        base += len(VP)
        tones.append((sample(btex, U[ib]).mean(0), sample(dtex, qu[idd]).mean(0)))
        tris = np.r_[other, limb]
        for fn in FINGERS:
            m = np.eye(4)
            m[:3, :3] = turn @ rd[side + fn][:3, :3]
            m[:3, 3] = turn @ (rd[side + fn][:3, 3] - h) * k + wrist + shift
            new_names.append(side + fn)
            new_rest[side + fn] = m
    # --- his own surface, only the vertices still in use
    used = np.unique(tris)
    back = -np.ones(len(P), int)
    back[used] = np.arange(len(used))

    def four(w: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        j = np.argsort(-w, 1)[:, :4]
        v = np.take_along_axis(w, j, 1)
        j[v <= 1e-5] = 0
        v[v <= 1e-5] = 0
        return j, v / v.sum(1, keepdims=True)

    def surface(p, n, u, w, t, mat) -> dict:
        j, v = four(w)
        return {"attributes": {"POSITION": man.add(p, 5126, "VEC3", True), "NORMAL": man.add(unit(n), 5126, "VEC3"),
                               "TEXCOORD_0": man.add(u, 5126, "VEC2"), "JOINTS_0": man.add(j, 5121, "VEC4"), "WEIGHTS_0": man.add(v, 5126, "VEC4")},
                "indices": man.add(t.reshape(-1, 1), 5123, "SCALAR"), "material": mat}
    body = surface(P[used], N[used], U[used], dense[used], back[tris], pr["material"])
    # --- the hands' texture: the donor's texels they use, toned to his forearm
    HU, HT = np.concatenate(out["U"]) % 1.0, np.concatenate(out["T"])
    gain = np.mean([a for a, _ in tones], 0) / np.mean([b for _, b in tones], 0)
    print("tone: his", np.mean([a for a, _ in tones], 0).round(), "donor", np.mean([b for _, b in tones], 0).round(), "gain", gain.round(2))
    from PIL import ImageDraw
    full = dtex.width
    mask = Image.new("L", dtex.size, 0)
    dr = ImageDraw.Draw(mask)
    for t in HT:
        dr.polygon([tuple(x) for x in (HU[t] * [full, dtex.height])], fill=255, outline=255)
    m = np.asarray(mask) > 0
    px = np.clip(np.asarray(dtex).astype(float) * gain, 0, 255)
    flat = px[m].mean(0)
    for _ in range(12):                                # bleed the skin past the islands so mip levels never pick up other colours
        grow = np.zeros_like(m)
        acc = np.zeros_like(px)
        cnt = np.zeros(m.shape)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            sm = np.roll(m, (dy, dx), (0, 1))
            acc += np.roll(px, (dy, dx), (0, 1)) * sm[..., None]
            cnt += sm
        grow = (cnt > 0) & ~m
        px[grow] = acc[grow] / cnt[grow][:, None]
        m = m | grow
    px[~m] = flat
    ys, xs = np.nonzero(np.asarray(mask))
    lo, hi = np.array([xs.min(), ys.min()]) - 8, np.array([xs.max(), ys.max()]) + 9
    lo, hi = np.maximum(lo, 0), np.minimum(hi, [dtex.width, dtex.height])
    crop = Image.fromarray(px.astype(np.uint8)).crop((*lo, *hi)).resize((HAND_TEX, HAND_TEX), Image.LANCZOS)
    buf = io.BytesIO()
    crop.save(buf, "JPEG", quality=88)
    man.img.append(buf.getvalue())
    man.j["images"].append({"name": "Hands_Color", "mimeType": "image/jpeg", "bufferView": 0})
    man.j["textures"].append({"sampler": 0, "source": len(man.img) - 1})
    man.j["materials"].append({"name": "BarmanHands", "pbrMetallicRoughness": {"baseColorTexture": {"index": len(man.j["textures"]) - 1}, "metallicFactor": 0.0, "roughnessFactor": 0.62}})
    HU = (HU * [dtex.width, dtex.height] - lo) / (hi - lo)
    hands = surface(np.concatenate(out["P"]), np.concatenate(out["N"]), HU, np.concatenate(out["W"]), HT, len(man.j["materials"]) - 1)
    man.j["meshes"][0]["primitives"] = [body, hands]
    # --- the finger bones
    nodes, skin = man.j["nodes"], man.j["skins"][0]
    where = {nodes[i]["name"]: i for i in skin["joints"]}
    inv = [man.arr[skin["inverseBindMatrices"]]]
    world = dict(rb) | new_rest
    for n in new_names:
        parent = n[:-1] + str(int(n[-1]) - 1) if n[-1] != "1" else ("Left" if n.startswith("Left") else "Right") + "Hand"
        loc = np.linalg.inv(world[parent]) @ world[n]
        r = loc[:3, :3] / np.linalg.norm(loc[:3, :3], axis=0)
        w = np.sqrt(max(0.0, 1 + r[0, 0] + r[1, 1] + r[2, 2])) / 2
        if w > 1e-3:
            qv = [(r[2, 1] - r[1, 2]) / (4 * w), (r[0, 2] - r[2, 0]) / (4 * w), (r[1, 0] - r[0, 1]) / (4 * w), w]
        else:
            raise SystemExit("half-turn at " + n)
        nodes.append({"name": n, "translation": loc[:3, 3].tolist(), "rotation": [float(x) for x in np.array(qv) / np.linalg.norm(qv)]})
        where[n] = len(nodes) - 1
        nodes[where[parent]].setdefault("children", []).append(where[n])
        skin["joints"].append(where[n])
        inv.append(np.linalg.inv(world[n]).T.reshape(1, 16).astype("<f4"))
    skin["inverseBindMatrices"] = man.add(np.concatenate(inv), 5126, "MAT4")
    man.j["asset"].setdefault("extras", {})["hands_grafted"] = True
    man.write(o.out)
    print(f"{o.out}: {o.out.stat().st_size // 1024} KB (was {o.src.stat().st_size // 1024 if o.src != o.out else '-'}), body {len(tris)} + hands {len(HT)} triangles, {len(skin['joints'])} bones")


if __name__ == "__main__":
    main()
