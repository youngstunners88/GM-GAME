#!/usr/bin/env python3
"""FIX THE SHIT 4 J1 (founder 2026-12-14): "Inferno's side delts are still fucked. The texture is off" - his circles on the
upper arm at the range and in the lift (docs/founder-feedback/2026-12-14_fix_the_shit_4/images/j01a, j01b).

THE CARRIER (measured, not guessed): Inferno (src/episode2/assets/inferno_bull_rigged.glb) is painted by projecting the founder's
T-pose sheet from the FRONT (tools/ep2_blender/rig_inferno_new.py, "paint: front projection"). In the T the arm runs along x, so
every vertex of the deltoid and the upper arm that faces up, down, sideways or back takes the colour of the sheet straight in front
of it: the arm's top rim, or, just past the rim, the sheet's background fill (blocky grey-brown columns grown from his body colours).
That is the grey streak and the smeared cap he circled. 75% of the upper-arm vertices face away from the sheet.

THE FIX: only the UVs of the upper arm (deltoids included) change. Each upper-arm vertex gets a position on a cylinder round its arm
bone: t along the bone, theta round it (0 = facing the sheet). Vertices that face the sheet AND sample his fur are the reference.
Every other upper-arm vertex takes the UV of the reference fur at the same t and a folded angle: the band the sheet shows is
wrapped round the whole arm (mirrored at its edges, continuous at the back), so the cap, the top and the back of the arm are the
same black fur the front shows, never the rim or the fill. Geometry, weights, clips, the image: unchanged (the GLB's UV buffer is
rewritten in place, same byte length).

  python3 tools/ep2_forge/fix_inferno_delts.py [glb] --check     # report: upper-arm vertices sampling background fill / the rim
  python3 tools/ep2_forge/fix_inferno_delts.py [glb]             # rewrite the UVs in place

numpy + PIL only (no Blender: the GLB is edited as glTF, so nothing else in it is re-exported).
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image

GLB = "src/episode2/assets/inferno_bull_rigged.glb"
FRONT = np.array([0.0, 0.0, 1.0])          # glTF +Z = Blender -Y: the way he faces (the sheet's camera)
UP = np.array([0.0, 1.0, 0.0])
ARM_W = 0.5                                # Shoulder + Arm skin weight: the deltoid and the upper arm
CAP_T = -0.35                              # how far past the shoulder joint (in arm lengths) the deltoid cap reaches
FRONT_DOT = 0.35                          # a vertex facing the sheet at least this much keeps its UV (and may be a reference)
FLAT_SD = 0.02                             # an 8x8 block flatter than this is the sheet's background fill, not his fur
RIM_LUM = 0.42                             # brighter than this on his arm is the sheet's rim light / outline


def read_glb(path):
    d = open(path, "rb").read()
    jl = struct.unpack_from("<I", d, 12)[0]
    j = json.loads(d[20:20 + jl])
    bin_off = 20 + jl + 8
    return d, j, bin_off


def accessor(d, j, bin_off, idx):
    a = j["accessors"][idx]
    bv = j["bufferViews"][a["bufferView"]]
    comp = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5125: np.uint32}[a["componentType"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    start = bin_off + bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", 0)
    item = np.dtype(comp).itemsize * n
    if stride and stride != item:
        raise SystemExit("strided accessor %d not handled" % idx)
    arr = np.frombuffer(d, dtype=comp, count=a["count"] * n, offset=start).reshape(a["count"], n)
    return arr, start


def texture(d, j, bin_off):
    bv = j["bufferViews"][j["images"][0]["bufferView"]]
    raw = d[bin_off + bv.get("byteOffset", 0): bin_off + bv.get("byteOffset", 0) + bv["byteLength"]]
    return np.asarray(Image.open(io.BytesIO(raw)).convert("RGB"), dtype=np.float64) / 255.0


def fur_mask(tex):
    """True on his own painted pixels: the background fill is constant per 8x8 block (rig_inferno_new.py fills on a 1/8 grid)."""
    lum = tex @ np.array([0.299, 0.587, 0.114])
    h, w = lum.shape
    sd = lum[:h // 8 * 8, :w // 8 * 8].reshape(h // 8, 8, w // 8, 8).std((1, 3))
    char = sd >= FLAT_SD
    # close small flat holes inside him (flat dark fur): a block is his if most of its 5x5 neighbourhood is
    pad = np.pad(char.astype(float), 2)
    acc = sum(pad[2 + dy:2 + dy + char.shape[0], 2 + dx:2 + dx + char.shape[1]] for dy in range(-2, 3) for dx in range(-2, 3))
    return (char | (acc >= 15)), lum


def sample(mask_blocks, lum, uv):
    h, w = lum.shape
    px = np.clip((uv[:, 0] * w).astype(int), 0, w - 1)
    py = np.clip((uv[:, 1] * h).astype(int), 0, h - 1)            # glTF v runs top-down: row = v * h
    return mask_blocks[np.clip(py // 8, 0, mask_blocks.shape[0] - 1), np.clip(px // 8, 0, mask_blocks.shape[1] - 1)], lum[py, px]


def is_fur(tex, uv):
    """His black fur: dark and nearly grey (the straps, buckles and bandana are brown, brass or red)."""
    h, w, _ = tex.shape
    px = np.clip((uv[:, 0] * w).astype(int), 0, w - 1)
    py = np.clip((uv[:, 1] * h).astype(int), 0, h - 1)
    # a 5x5 average, so one bright hair does not decide it
    acc = np.zeros((len(uv), 3))
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            acc += tex[np.clip(py + dy, 0, h - 1), np.clip(px + dx, 0, w - 1)]
    c = acc / 25.0
    lum = c @ np.array([0.299, 0.587, 0.114])
    return (lum < 0.24) & (c.max(1) - c.min(1) < 0.075)


def arm_frames(j, d, bin_off, prim, skin):
    names = [j["nodes"][k]["name"] for k in skin["joints"]]
    ibm, _ = accessor(d, j, bin_off, skin["inverseBindMatrices"])
    bind = {}
    for k, nm in enumerate(names):
        m = ibm[k].reshape(4, 4).T                                # glTF matrices are column-major
        bind[nm] = np.linalg.inv(m)[:3, 3]
    return names, bind


def upper_arm(j, d, bin_off):
    mesh = j["meshes"][0]
    prim = mesh["primitives"][0]
    at = prim["attributes"]
    pos, _ = accessor(d, j, bin_off, at["POSITION"])
    nrm, _ = accessor(d, j, bin_off, at["NORMAL"])
    uv, uv_start = accessor(d, j, bin_off, at["TEXCOORD_0"])
    jnt, _ = accessor(d, j, bin_off, at["JOINTS_0"])
    wts, _ = accessor(d, j, bin_off, at["WEIGHTS_0"])
    if wts.dtype != np.float32:
        wts = wts.astype(np.float64) / np.iinfo(wts.dtype).max
    names, bind = arm_frames(j, d, bin_off, prim, j["skins"][0])
    sides = {}
    for side in ("Left", "Right"):
        want = [names.index(side + "Shoulder"), names.index(side + "Arm")]
        w = sum(np.where(jnt == k, wts, 0.0).sum(1) for k in want)
        a0, a1 = bind[side + "Arm"], bind[side + "ForeArm"]
        axis = a1 - a0
        length = np.linalg.norm(axis)
        axis = axis / length
        f = FRONT - axis * FRONT.dot(axis)
        f /= np.linalg.norm(f)
        u = UP - axis * UP.dot(axis) - f * UP.dot(f)
        u /= np.linalg.norm(u)
        rel = pos.astype(np.float64) - a0
        t = rel @ axis / length
        r = rel - np.outer(rel @ axis, axis)
        theta = np.arctan2(r @ u, r @ f)
        idx = np.nonzero((w > ARM_W) & (t > CAP_T) & (t < 1.02))[0]
        sides[side] = {"idx": idx, "t": t[idx], "theta": theta[idx], "radius": np.linalg.norm(r[idx], axis=1),
                       "front": nrm[idx].astype(np.float64) @ FRONT, "length": length}
    return pos, nrm, uv, uv_start, sides


def report(tag, mask, lum, uv, sides):
    out = {}
    for side, s in sides.items():
        inside, l = sample(mask, lum, uv[s["idx"]].astype(np.float64))
        out[side] = (len(s["idx"]), float((~inside).mean()), float((l > RIM_LUM).mean()))
        print("%s %s upper arm: %d vertices, %.1f%% on the background fill, %.1f%% on the rim light" % (
            tag, side, out[side][0], 100 * out[side][1], 100 * out[side][2]))
    return out


def fold(theta, tmax):
    """Wrap the whole circle into the band the sheet shows (-tmax..tmax): kept inside it, mirrored outside, 0 at the back."""
    a = np.abs(theta)
    inside = a <= tmax
    folded = np.where(inside, a, tmax * (np.pi - a) / (np.pi - tmax))
    return np.sign(theta) * folded


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else GLB
    d, j, bin_off = read_glb(path)
    tex = texture(d, j, bin_off)
    mask, lum = fur_mask(tex)
    pos, nrm, uv, uv_start, sides = upper_arm(j, d, bin_off)
    before = report("BEFORE" if "--check" not in sys.argv else "NOW", mask, lum, uv, sides)
    if "--check" in sys.argv:
        bad = max(v[1] for v in before.values())
        print("J1_DELTS: %s" % ("FIXED" if bad < 0.03 else "BROKEN (the cap samples the sheet's background)"))
        return 0 if bad < 0.03 else 1
    new_uv = uv.astype(np.float64).copy()
    for side, s in sides.items():
        cur = uv[s["idx"]].astype(np.float64)
        inside, l = sample(mask, lum, cur)
        keep = (s["front"] > FRONT_DOT) & inside & (l < RIM_LUM)         # faces the sheet and samples him: the sheet is right here
        ref = keep & is_fur(tex, cur) & (s["t"] > 0.02)                   # ...and it is his arm's black fur: the lookup's source
        tmax = float(np.percentile(np.abs(s["theta"][ref]), 90))
        rad = float(np.median(s["radius"]))
        # lookup space: along the bone (in metres-ish: arm lengths x length) and round it (arc length at the median radius)
        key = lambda t, th: np.stack([t * s["length"], th * rad], 1)
        rk = key(s["t"][ref], s["theta"][ref])
        ruv = cur[ref]
        fix = ~keep                                                        # straps over the chest stay; the rim and the fill go
        q = key(np.clip(s["t"][fix], 0.03, 0.98), fold(s["theta"][fix], tmax))
        # inverse-distance blend of the 4 nearest reference vertices
        dd = ((q[:, None, :] - rk[None, :, :]) ** 2).sum(2)
        nn = np.argsort(dd, 1)[:, :4]
        dn = np.take_along_axis(dd, nn, 1)
        wgt = 1.0 / (np.sqrt(dn) + 1e-4)
        wgt /= wgt.sum(1, keepdims=True)
        new = (ruv[nn] * wgt[:, :, None]).sum(1)
        # a blend of references either side of a gap (under the armpit, between two strands of the band) can still land on the fill:
        # those take their nearest reference's UV as it is
        ok, lnew = sample(mask, lum, new)
        off = ~ok | (lnew > RIM_LUM)
        new[off] = ruv[nn[off, 0]]
        ids = s["idx"][fix]
        new_uv[ids] = new
        print("%s: %d reference fur vertices (band +-%.0f deg), %d re-mapped" % (side, int(ref.sum()), np.degrees(tmax), int(fix.sum())))
    report("AFTER", mask, lum, new_uv, sides)
    out = bytearray(d)
    blob = new_uv.astype(np.float32).tobytes()
    out[uv_start:uv_start + len(blob)] = blob
    open(path, "wb").write(bytes(out))
    print("wrote", path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
