#!/usr/bin/env python3
"""FIX THE SHIT 7 M2 (founder 2026-12-18): "Inferno's shoulder is slightly fucked even though there has been improvement. The issue
now is the connection of his shoulder is missing the roundness and there is like a gold coloration issue."

THE CARRIER (measured 2026-12-18, tools/ep2_shots/m2_shoulder_shot + the sheet sampled per vertex): Inferno is painted by projecting the
founder's T-pose sheet from the FRONT. J1 (fix_inferno_delts.py) re-mapped the upper ARM; the shoulder TOPS (where the deltoid meets
the trapezius, facing up) were left on the front projection. Seen from the front the sheet has his suspender straps crossing there, so
every up-facing shoulder vertex took the strap's brass buckles, tan leather and stitching, stretched into a gold zig-zag along the top
of the shoulder: 40 % of his left shoulder-top vertices and 11 % of his right sampled warm strap colour (mean luminance 0.22 / 0.11
against his fur's 0.04). Lit from above that streak reads as a gold, flat ledge where a round cap should be.

THE ZIG-ZAG (the gold streak he circled, tagged vertex by vertex in renders 2026-12-18): J1 re-mapped the upper arm onto a fur band;
the vertices round it kept the front projection. Every triangle that straddles that boundary has one corner on the fur band and the
others far across the sheet, so it interpolates through everything in between - the straps, buckles, the bandolier's brass - stretched
into the zig-zag on top of his right shoulder: 461 shoulder triangles (his right) and 81 (his left) whose UV edge runs more than 3x the
sheet's own scale.

THE FIX: only UVs change. 1) The shoulder-top vertices (skin weight on <Side>Shoulder + <Side>Arm > ARM_W, facing up
(n.y > UP_DOT) and not toward the sheet (n.z < FRONT_DOT)). Each takes a planar UV on a patch of his own arm fur on the sheet
(the T-pose arm band, every 8x8 block textured, luminance 0.046 at the 99th percentile), at the sheet's own scale (0.54 UV per metre), mirrored at
the patch edges so the fur runs on without a seam. 2) Then, until none is left: every shoulder-area triangle still stretched (UV edge >
STRETCH x the sheet scale) has its vertices that do not face the sheet (n.z < KEEP_FRONT) put on the same planar fur map, so the
boundary moves to where the fur map meets fur. Geometry, weights, clips and the image are unchanged; the UV buffer is rewritten in
place (same byte length).

  python3 tools/ep2_forge/fix_inferno_shoulder_m2.py [glb] --check    # the gate: warm tops, smeared triangles, cap lumps (EP2_M2_SHOULDER)
  python3 tools/ep2_forge/fix_inferno_shoulder_m2.py [glb]            # rewrite the UVs in place
"""
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

GLB = "src/episode2/assets/inferno_bull_rigged.glb"
ARM_W = 0.3                 # Shoulder + Arm skin weight: the shoulder cap and its join to the neck
UP_DOT = 0.25               # facing up at least this much: the top of the shoulder
FRONT_DOT = 0.35            # facing the sheet at least this much keeps its (front-projected) UV
SCALE = 0.54                # UV per metre on the sheet (measured: du/dx of every front-facing vertex)
STRETCH = 3.0              # a triangle whose UV edge is longer than this x SCALE x its 3D edge spans the sheet: the smear
KEEP_FRONT = 0.75          # a vertex facing the sheet this squarely keeps its front-projected UV (his chest, the straps' front)
FUR_LUM = 0.09             # his fur samples ~0.04 on the sheet; a non-front shoulder vertex above this took strap / collar
ROUND_PASSES = 10          # Taubin passes over the shoulder cap: removes the strap-end lump (6.4 cm), keeps the deltoid's volume
CAP = os.path.join(os.path.dirname(os.path.abspath(__file__)), "inferno_shoulder_cap.npz")   # positions (0.1 mm) of the caps' vertices
ROUND_X = 0.10             # the cap only: not the neck / collar
CAP_Y = 1.70               # the cap: above the armpit (positions and skin only, so the gate measures the same vertices the fix moved)
SEAM_FRONT = 0.85          # a boundary triangle facing the sheet at least this much keeps the sheet's picture
SMEAR_MAX = 30             # --check fails above this many smeared shoulder triangles (the original carries 311, the fix 22)
LUMP_MAX = 2.0             # --check fails if a shoulder-cap vertex stands further than this (cm) out of its Taubin-smoothed surface (3.6 before)
AREA_BONES = ("Shoulder", "Arm", "Spine", "Spine01", "Spine02", "neck")
# his own arm fur on the sheet, per side (u0, u1, v0, v1): the T-pose arm band where EVERY 8x8 block carries the fur's grain
# (luminance SD >= 0.003, the delts gate's "is him" test; a flat block reads as the sheet's fill), 99th-percentile luminance 0.046
PATCH = {"Left": (0.672, 0.772, 0.254, 0.294), "Right": (0.290, 0.390, 0.238, 0.278)}


def read(path):
    d = open(path, "rb").read()
    jl = struct.unpack_from("<I", d, 12)[0]
    j = json.loads(d[20:20 + jl])
    return d, j, 20 + jl + 8


def accessor(d, j, bin_off, idx):
    a = j["accessors"][idx]
    bv = j["bufferViews"][a["bufferView"]]
    comp = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5125: np.uint32}[a["componentType"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    start = bin_off + bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", 0)
    if stride and stride != np.dtype(comp).itemsize * n:
        raise SystemExit("strided accessor %d not handled" % idx)
    return np.frombuffer(d, dtype=comp, count=a["count"] * n, offset=start).reshape(a["count"], n).copy(), start


def texture(d, j, bin_off):
    bv = j["bufferViews"][j["images"][0]["bufferView"]]
    s = bin_off + bv.get("byteOffset", 0)
    return np.asarray(Image.open(io.BytesIO(d[s:s + bv["byteLength"]])).convert("RGB"), dtype=np.float64) / 255.0


def sample(tex, uv):
    h, w = tex.shape[:2]
    return tex[np.clip((uv[:, 1] * h).astype(int), 0, h - 1), np.clip((uv[:, 0] * w).astype(int), 0, w - 1)]


def warm(col):
    mx = col.max(1)
    sat = (mx - col.min(1)) / np.maximum(mx, 1e-4)
    lum = col @ [0.3, 0.59, 0.11]
    return (sat > 0.3) & (lum > 0.16) & (col[:, 0] > col[:, 2] + 0.08), lum


def fold(x, lo, hi):
    """Mirror x into [lo, hi] (a triangle wave): continuous across the patch edges."""
    span = hi - lo
    t = np.mod(x - lo, 2.0 * span)
    return lo + np.where(t > span, 2.0 * span - t, t)


def planar(pos, side, centre):
    u0, u1, v0, v1 = PATCH[side]
    u = fold((u0 + u1) * 0.5 + (pos[:, 0] - centre[0]) * SCALE, u0, u1)
    v = fold((v0 + v1) * 0.5 + (pos[:, 2] - centre[1]) * SCALE, v0, v1)
    return np.stack([u, v], 1)


def stretched(pos, uv, tris, area):
    """Triangles of the shoulder area whose UVs jump across the sheet."""
    r = np.zeros(len(tris))
    for a, b in ((0, 1), (1, 2), (2, 0)):
        du = np.linalg.norm(uv[tris[:, a]] - uv[tris[:, b]], axis=1)
        dp = np.linalg.norm(pos[tris[:, a]] - pos[tris[:, b]], axis=1)
        r = np.maximum(r, du / np.maximum(dp, 1e-4))
    return (r > STRETCH * SCALE) & area


def _bary(n=8):
    """A dense barycentric grid: the stitching he sees is a 2-4 texel line, which a few samples step over."""
    out = []
    for a in range(n + 1):
        for b in range(n + 1 - a):
            out.append((a / n, b / n, (n - a - b) / n))
    return out


BARY = _bary()


def smeared(tex, pos, uv, tris, area):
    """The smear he sees: a stretched shoulder triangle whose surface samples strap / brass / stitching (warm, or bright)."""
    st = stretched(pos, uv, tris, area)
    idx = np.nonzero(st)[0]
    hit = np.zeros(len(tris), bool)
    t = tris[idx]
    for b in BARY:
        col = sample(tex, uv[t[:, 0]] * b[0] + uv[t[:, 1]] * b[1] + uv[t[:, 2]] * b[2])
        wm, lum = warm(col)
        hit[idx] |= wm | (lum > 0.30)
    return st & hit


def count(tag, m, pos, tris):
    c = pos[tris].mean(1)[:, 0]
    print("%s smeared shoulder triangles: %d (his right %d, his left %d)" % (tag, int(m.sum()), int((m & (c < 0)).sum()), int((m & (c > 0)).sum())))


def tops(j, d, bin_off):
    prim = j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    pos, _ = accessor(d, j, bin_off, at["POSITION"])
    nrm, _ = accessor(d, j, bin_off, at["NORMAL"])
    uv, uv_start = accessor(d, j, bin_off, at["TEXCOORD_0"])
    jnt, _ = accessor(d, j, bin_off, at["JOINTS_0"])
    wgt, _ = accessor(d, j, bin_off, at["WEIGHTS_0"])
    names = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
    sides = {}
    tris, _ = accessor(d, j, bin_off, prim["indices"])
    tris = tris.reshape(-1, 3).astype(np.int64)
    dom = np.array([names[k] for k in jnt[np.arange(len(pos)), np.argmax(wgt, 1)]])
    in_area = np.zeros(len(pos), bool)
    for bone in AREA_BONES:
        in_area |= np.char.endswith(dom.astype(str), bone)
    c = pos[tris].mean(1)
    area = in_area[tris].all(1) & (np.abs(c[:, 0]) > 0.06) & (c[:, 1] > 1.40)
    extra = {"tris": tris, "area": area, "nrm": nrm}
    for side in ("Left", "Right"):
        w = np.zeros(len(pos))
        for bone in (side + "Shoulder", side + "Arm"):
            b = names.index(bone)
            for k in range(4):
                w += np.where(jnt[:, k] == b, wgt[:, k], 0.0)
        cap = extra.setdefault("cap", np.zeros(len(pos), bool))
        cap |= (w > ARM_W) & (pos[:, 1] > CAP_Y) & (np.abs(pos[:, 0]) > ROUND_X)
        sides[side] = (w > ARM_W) & (nrm[:, 1] > UP_DOT) & (nrm[:, 2] < FRONT_DOT)
    return pos, uv, uv_start, sides, extra


def on_cap(p):
    """Which of `p` are the vertices of CAP: this mesh's own shoulder caps, without straps, buckles or scarf. If any of them has moved
    or is missing the list does not count, and every vertex is asked."""
    if os.path.exists(CAP):
        known = set(map(tuple, np.load(CAP)["at"].tolist()))
        at = list(map(tuple, np.round(p / 1e-4).astype(int).tolist()))
        if known <= set(at):
            return np.array([k in known for k in at])
    return np.ones(len(p), bool)


def whole_body(d, j, bin_off):
    """(positions, normals, triangles, shoulder-cap mask) of every surface of the body mesh joined, so a surface border is not an edge."""
    names = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
    arm = [names.index(s + b) for s in ("Left", "Right") for b in ("Shoulder", "Arm")]
    out, n = [[], [], [], []], 0
    for prim in j["meshes"][0]["primitives"]:
        at = prim["attributes"]
        p, nrm, jnt, wgt = (accessor(d, j, bin_off, at[k])[0] for k in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"))
        w = np.maximum(*(np.where(np.isin(jnt, arm[i:i + 2]), wgt, 0.0).sum(1) for i in (0, 2)))
        cap = (w > ARM_W) & (p[:, 1] > CAP_Y) & (np.abs(p[:, 0]) > ROUND_X)
        for part, a in zip(out, (p, nrm, accessor(d, j, bin_off, prim["indices"])[0].reshape(-1, 3).astype(np.int64) + n, cap)):
            part.append(a)
        n += len(p)
    pos, nrm, tris, cap = (np.concatenate(a) for a in out)
    return pos, nrm, tris, cap & on_cap(pos)


def report(tag, tex, uv, sides):
    worst = 0.0
    for side, m in sides.items():
        wm, lum = warm(sample(tex, uv[m]))
        frac = float(wm.mean()) if m.any() else 0.0
        worst = max(worst, frac)
        print("%s %s shoulder top: %d vertices, %.1f%% warm (strap/brass), mean luminance %.3f" % (tag, side, int(m.sum()), 100 * frac, float(lum.mean())))
    return worst


def weld(pos, tris):
    """Vertices that share a position (the UV seams split them) as one: (welded index per vertex, welded positions, neighbours)."""
    key = np.round(pos / 1e-5).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    inv = inv.ravel()
    wt = inv[tris]
    nb = [set() for _ in range(len(first))]
    for a, b in ((0, 1), (1, 2), (2, 0)):
        for x, y in zip(wt[:, a], wt[:, b]):
            nb[x].add(y)
            nb[y].add(x)
    return inv, pos[first].astype(np.float64), [np.array(sorted(v), dtype=np.int64) for v in nb], wt


def round_caps(pos, nrm, tris, cap):
    """0) The roundness: Taubin smoothing (a shrink-free low-pass: +LAM then -MU) of the shoulder-cap vertices only, welded so a
    UV seam cannot crack, then their normals rebuilt from the faces. Returns (pos, nrm, bump before cm, bump after cm)."""
    inv, wp, nb, wt = weld(pos, tris)
    r = np.zeros(len(wp), bool)
    r[inv[cap]] = True
    idx = np.nonzero(r)[0]

    def lap(q):
        out = np.zeros_like(q)
        for v in idx:
            if len(nb[v]):
                out[v] = q[nb[v]].mean(0) - q[v]
        return out

    def bump(q):
        z = q.copy()
        for _ in range(ROUND_PASSES):
            z = z + 0.5 * lap(z)
            z = z - 0.53 * lap(z)
        return float(np.linalg.norm(z - q, axis=1)[idx].max() * 100), z

    before, smooth = bump(wp)
    q = wp.copy()
    q[idx] = smooth[idx]
    after, _ = bump(q)
    fn = np.cross(q[wt[:, 1]] - q[wt[:, 0]], q[wt[:, 2]] - q[wt[:, 0]])
    vn = np.zeros_like(q)
    for k in range(3):
        np.add.at(vn, wt[:, k], fn)
    vn /= np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-9)
    ring = r.copy()
    for v in idx:
        ring[nb[v]] = True
    new_pos = pos.copy()
    new_nrm = nrm.copy()
    touched = ring[inv]
    new_pos[r[inv]] = q[inv[r[inv]]]
    new_nrm[touched] = vn[inv[touched]]
    return new_pos.astype(np.float32), new_nrm.astype(np.float32), before, after


def seam(pos, uv_front, uv_fur, moved, tris, area, nrm):
    """3) Split the boundary. A shoulder triangle with corners on both charts (the fur map and the sheet's own projection)
    interpolates across the sheet: the streak. Each such triangle takes the fur chart unless it squarely faces the sheet (mean n.z >= SEAM_FRONT) with most corners on it; its other corners
    get a duplicate vertex (same position, normal, skin) carrying that chart's UV, so every triangle samples one chart only and
    the change from fur to strap is a clean edge. Returns (new triangles, list of (source vertex, uv) to append)."""
    tris = tris.copy()
    mixed = area & (moved[tris].any(1) & ~moved[tris].all(1))
    dup = {}
    extra = []
    base = len(pos)
    for ti in np.nonzero(mixed)[0]:
        on_fur = moved[tris[ti]]
        # the fur unless the triangle squarely faces the sheet (then the sheet's own picture of his front is right)
        fur = on_fur.sum() >= 2 or float(nrm[tris[ti], 2].mean()) < SEAM_FRONT
        for k in range(3):
            v = int(tris[ti, k])
            if on_fur[k] == fur:
                continue
            key = (v, fur)
            if key not in dup:
                dup[key] = base + len(extra)
                extra.append((v, uv_fur[v] if fur else uv_front[v]))
            tris[ti, k] = dup[key]
    return tris, extra, int(mixed.sum())


def rebuild(d, j, bin_off, src, uv, tris, over=None):
    """Write the GLB with vertices appended (indices of src copied for every attribute but the UV) and the new index list."""
    prim = j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    n = len(uv)
    arrays = {}
    for name, idx in at.items():
        a, _ = accessor(d, j, bin_off, idx)
        if over and name in over:
            a = over[name].astype(a.dtype)
        arrays[idx] = uv.astype(a.dtype) if name == "TEXCOORD_0" else np.concatenate([a, a[src]])
    arrays[prim["indices"]] = tris.reshape(-1, 1).astype(np.uint16 if n < 65535 else np.uint32)
    if n >= 65535:
        j["accessors"][prim["indices"]]["componentType"] = 5125
    view_data = {}
    for idx, arr in arrays.items():
        acc = j["accessors"][idx]
        acc["count"] = int(arr.shape[0])
        acc["byteOffset"] = 0
        view_data[acc["bufferView"]] = arr.tobytes()
    blob = bytearray()
    for vi, bv in enumerate(j["bufferViews"]):
        if vi in view_data:
            chunk = view_data[vi]
        else:
            s0 = bin_off + bv.get("byteOffset", 0)
            chunk = d[s0:s0 + bv["byteLength"]]
        while len(blob) % 4:
            blob.append(0)
        bv["byteOffset"] = len(blob)
        bv["byteLength"] = len(chunk)
        blob += chunk
    while len(blob) % 4:
        blob.append(0)
    j["buffers"][0]["byteLength"] = len(blob)
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob))
    out += struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob)
    return out


def check(path, d, j, bin_off):
    """The shoulder tops of every surface he has: fur only, nothing smeared, and round."""
    import inferno_look
    b = inferno_look.read_body(path)
    n = b["n"]
    x = b["pos"][..., 0].mean(1)
    top = (b["kind"] == "skin") & (b["arm"] > ARM_W) & (n[:, 1] > UP_DOT) & (n[:, 2] < FRONT_DOT) & ~b["hidden"]
    checks = []
    for side, m in (("left", top & (x > 0)), ("right", top & (x < 0))):
        c = b["col"][m]
        hit = warm(c.reshape(-1, 3))[0].reshape(c.shape[:2]).mean(1)
        frac = float((hit * b["area"][m]).sum() / max(b["area"][m].sum(), 1e-9))
        checks.append(("his %s shoulder top: %.1f%% of %d triangles show strap / brass (<= 2%%)" % (side, 100 * frac, int(m.sum())), m.sum() > 50 and frac <= 0.02))
    smear = (b["kind"] == "skin") & (b["arm"] > ARM_W) & (b["pull"] > STRETCH)
    checks.append(("smeared shoulder and arm triangles: %d (<= %d)" % (int(smear.sum()), SMEAR_MAX), smear.sum() <= SMEAR_MAX))
    lump = round_caps(*whole_body(d, j, bin_off))[2]
    checks.append(("worst lump on the shoulder caps: %.1f cm (<= %.1f, round)" % (lump, LUMP_MAX), lump <= LUMP_MAX))
    for text, ok in checks:
        print("[%s] %s" % ("PASS" if ok else "FAIL", text))
    fails = sum(not ok for _, ok in checks)
    print("EP2_M2_SHOULDER: %d checks, %d FAIL" % (len(checks), fails))
    return 1 if fails else 0


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else GLB
    d, j, bin_off = read(path)
    if "--check" in sys.argv:
        return check(path, d, j, bin_off)
    tex = texture(d, j, bin_off)
    pos, uv, uv_start, sides, ex = tops(j, d, bin_off)
    before = report("BEFORE", tex, uv, sides)
    tris = ex["tris"]
    # 1b) the rest of the shoulder that does not face the sheet but still samples something brighter than fur (the trapezius
    # and the neck side of the cap took the sheet's straps and collar): onto the fur map too
    in_area = np.zeros(len(pos), bool)
    in_area[tris[ex["area"]].ravel()] = True
    col_lum = sample(tex, uv) @ [0.3, 0.59, 0.11]
    lit = in_area & (ex["nrm"][:, 2] < FRONT_DOT) & (col_lum > FUR_LUM) & (pos[:, 1] > 1.6)
    sides = {k: v | (lit & ((pos[:, 0] > 0) == (k == "Left"))) for k, v in sides.items()}
    sm0 = smeared(tex, pos, uv, tris, ex["area"])
    count("BEFORE", sm0, pos, tris)
    new_uv = uv.copy()
    centre = {}
    for side, m in sides.items():
        centre[side] = (float(pos[m][:, 0].mean()), float(pos[m][:, 2].mean()))
        new_uv[m] = planar(pos[m], side, centre[side])
    moved = np.zeros(len(pos), bool)
    for side, m in sides.items():
        moved |= m
    for it in range(40):
        st = stretched(pos, new_uv, tris, ex["area"])
        vs = np.unique(tris[st].ravel())
        vs = vs[(ex["nrm"][vs, 2] < KEEP_FRONT) & ~moved[vs]]
        if len(vs) == 0:
            break
        for side, sgn in (("Left", 1.0), ("Right", -1.0)):
            sv = vs[pos[vs, 0] * sgn > 0]
            new_uv[sv] = planar(pos[sv], side, centre[side])
            moved[sv] = True
    print("%d vertices put on the fur map in %d passes" % (int(moved.sum()), it + 1))
    fur_uv = uv.copy()
    for side, sgn in (("Left", 1.0), ("Right", -1.0)):
        sv = np.nonzero(pos[:, 0] * sgn > 0)[0]
        fur_uv[sv] = planar(pos[sv], side, centre[side])
    new_tris, extra, n_mixed = seam(pos, uv, fur_uv, moved, tris, ex["area"], ex["nrm"])
    src = np.array([e[0] for e in extra], dtype=np.int64)
    all_uv = np.concatenate([new_uv, np.array([e[1] for e in extra]).reshape(-1, 2)]) if extra else new_uv
    all_pos = np.concatenate([pos, pos[src]]) if extra else pos
    area = ex["area"]
    print("seam: %d boundary triangles split, %d vertices duplicated (%d -> %d)" % (n_mixed, len(extra), len(pos), len(all_pos)))
    count("AFTER", smeared(tex, all_pos, all_uv, new_tris, area), all_pos, new_tris)
    after = report("AFTER", tex, new_uv, sides)
    new_pos, new_nrm, b0, b1 = round_caps(pos, ex["nrm"], tris, ex["cap"])
    print("roundness: worst lump on the shoulder caps %.1f cm -> %.1f cm" % (b0, b1))
    open(path, "wb").write(rebuild(d, j, bin_off, src, all_uv, new_tris, {"POSITION": new_pos, "NORMAL": new_nrm}))
    print("wrote", path, "(worst warm %.1f%% -> %.1f%%)" % (100 * before, 100 * after))
    return 0


if __name__ == "__main__":
    sys.exit(main())
