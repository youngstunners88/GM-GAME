#!/usr/bin/env python3
"""Thicken the barman's arms in src/episode2/assets/town/bartender.glb in place.

Only the POSITION data of arm-weighted vertices changes (and that accessor's min/max); rig, skin, UVs, normals, textures and the
animation bytes are untouched. Each arm vertex moves radially away from the arm's own centre line (the centroid of its cross
section), by a girth factor that grows from the shoulder (sleeve) to the bare forearm and hand, scaled by its arm weight.

    python3 tools/ep2_motion/thicken_bartender_arms.py [--dry-run]

Running it twice thickens twice: it records the done marker in the GLB's asset.extras and refuses a second pass.
"""
from __future__ import annotations

import json
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
GLB = ROOT / "src/episode2/assets/town/bartender.glb"
MARK = "arms_thickened"
# girth factor along the arm, by the fraction of the way from the shoulder to the fingertips; the elbow (~0.41) stays near its
# own girth so the bent-elbow skin does not stretch, the bare forearm, wrist and hand carry the bulk
PROFILE = [(0.00, 1.00), (0.25, 1.06), (0.36, 1.06), (0.44, 1.08), (0.58, 1.48), (0.80, 1.55), (0.88, 1.40), (1.00, 1.25)]
SLICE = 0.008          # m: cross-section bin length for the centre line
HAND_EXTRA = 0.07      # m: the hand runs on past the hand bone's head


def read(path: Path):
    b = path.read_bytes()
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    off = 20 + jl
    bl = struct.unpack("<I", b[off:off + 4])[0]
    return j, bytearray(b[off + 8:off + 8 + bl])


def write(path: Path, j: dict, binb: bytearray) -> None:
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    binb = bytes(binb) + b"\0" * ((4 - len(binb) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(binb)
    out = struct.pack("<III", 0x46546C67, 2, total) + struct.pack("<II", len(js), 0x4E4F534A) + js
    out += struct.pack("<II", len(binb), 0x004E4942) + binb
    path.write_bytes(out)


def view(j, binb, i, dtype, n):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    item = np.dtype(dtype).itemsize * n
    stride = bv.get("byteStride", item)
    raw = np.frombuffer(bytes(binb), dtype=np.uint8)
    idx = start + np.arange(a["count"])[:, None] * stride + np.arange(item)[None, :]
    return np.frombuffer(raw[idx].tobytes(), dtype=dtype).reshape(a["count"], n), start, stride


def main() -> None:
    dry = "--dry-run" in sys.argv
    j, binb = read(GLB)
    if j.get("asset", {}).get("extras", {}).get(MARK):
        print("already thickened; nothing to do")
        return
    prim = j["meshes"][0]["primitives"][0]["attributes"]
    pacc = j["accessors"][prim["POSITION"]]
    pos, pstart, pstride = view(j, binb, prim["POSITION"], "<f4", 3)
    pos = pos.astype(np.float64)
    jt = {5121: "u1", 5123: "<u2"}[j["accessors"][prim["JOINTS_0"]]["componentType"]]
    joints, _, _ = view(j, binb, prim["JOINTS_0"], jt, 4)
    wct = j["accessors"][prim["WEIGHTS_0"]]["componentType"]
    weights, _, _ = view(j, binb, prim["WEIGHTS_0"], {5126: "<f4", 5121: "u1", 5123: "<u2"}[wct], 4)
    weights = weights.astype(np.float64) / {5126: 1.0, 5121: 255.0, 5123: 65535.0}[wct]
    skin = j["skins"][0]
    ibm, _, _ = view(j, binb, skin["inverseBindMatrices"], "<f4", 16)
    names = [j["nodes"][n]["name"] for n in skin["joints"]]
    head = {n: np.linalg.inv(ibm[i].reshape(4, 4).T)[:3, 3].astype(np.float64) for i, n in enumerate(names)}
    new = pos.copy()
    for side in ("Left", "Right"):
        ids = [names.index(side + s) for s in ("Arm", "ForeArm", "Hand")]
        w = np.zeros(len(pos))
        for k in range(4):
            w += np.where(np.isin(joints[:, k], ids), weights[:, k], 0.0)
        sel = np.where(w > 0.0)[0]
        hd = head[side + "Hand"] - head[side + "ForeArm"]
        pts = [head[side + "Arm"], head[side + "ForeArm"], head[side + "Hand"], head[side + "Hand"] + hd / np.linalg.norm(hd) * HAND_EXTRA]
        segs = [(pts[i], pts[i + 1]) for i in range(3)]
        lens = [np.linalg.norm(b - a) for a, b in segs]
        total = sum(lens)
        s_all = np.zeros(len(sel))
        dirs = np.zeros((len(sel), 3))
        best = np.full(len(sel), np.inf)
        acc = 0.0
        for (a, b), ln in zip(segs, lens):
            d = (b - a) / ln
            rel = pos[sel] - a
            t = np.clip(rel @ d, 0.0, ln)
            dist = np.linalg.norm(rel - np.outer(t, d), axis=1)
            take = dist < best
            best[take] = dist[take]
            s_all[take] = acc + t[take]
            dirs[take] = d
            acc += ln
        frac = s_all / total
        bins = np.floor(s_all / SLICE).astype(int)
        cent = {}
        for bi in np.unique(bins):
            m = bins == bi
            if m.sum() >= 6:
                cent[bi] = pos[sel][m].mean(axis=0)
        keys = np.array(sorted(cent))
        for n, vi in enumerate(sel):
            near = keys[np.argsort(np.abs(keys - bins[n]))[:3]]
            c = np.mean([cent[k] for k in near], axis=0)
            d = dirs[n]
            r = pos[vi] - c
            r -= d * (r @ d)
            f = np.interp(frac[n], [p[0] for p in PROFILE], [p[1] for p in PROFILE])
            new[vi] = pos[vi] + r * (f - 1.0) * min(1.0, w[vi])      # partial (shoulder-seam) weights barely move
        print(side, "verts", len(sel), "slices", len(keys))
    if dry:
        print("dry run: max move", float(np.abs(new - pos).max()))
        return
    raw = new.astype("<f4")
    for i in range(len(raw)):
        o = pstart + i * pstride
        binb[o:o + 12] = raw[i].tobytes()
    pacc["min"] = [float(v) for v in raw.min(axis=0)]
    pacc["max"] = [float(v) for v in raw.max(axis=0)]
    j.setdefault("asset", {}).setdefault("extras", {})[MARK] = True
    write(GLB, j, binb)
    print("wrote", GLB)


if __name__ == "__main__":
    main()
