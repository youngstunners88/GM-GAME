#!/usr/bin/env python3
"""L1 gate (FIX THE SHIT 6, founder 2026-12-17, image l1: "These women are totally deformed") for the Grand Hotel parlour's
Scarlett & Daisy (his own Tripo models, rigged onto the town skeleton by tools/ep2_motion/rig_onto_town_skeleton.py).

Measured on the shipped GLBs (12-15 rig, before the 12-17 re-rig):
  * Scarlett's LeftArm joint sat at 1.55 m, ABOVE her head joint (1.41), and 0.11 m higher than her RightArm: the arm rest tilted
    ~45 deg down, so every clip folded her forearm across her face (his image: the hand through her face).
  * Daisy's long open coat hangs straight down under her T-pose arms, inside the arm band, so its panels rode the arm bones and flew
    out as spikes whenever a clip lowered her arms (his image: the dress "torn into spikes").
Re-rigged from their own rest meshes with the current script (donor shoulder kept, ARM_DROP 0.06, ARM_TAIL), same mesh, texture,
joints and clips.

Checks, per GLB, read straight from its skin (glTF y up):
  1. both arm joints at shoulder height: level (|dy| <= 0.04 m) and below the head joint;
  2. nothing hanging below an arm rides it: every vertex with >= 0.5 of its weight on that arm's chain lies no more than 0.09 m
     under the arm's centreline (the arm's own thickness), so a coat or robe panel stays on the torso;
  3. the fingertips ride the hand: vertices out past the hand joint carry >= 0.5 arm-chain weight (a fingertip left on the torso is
     stretched into a long sliver by every clip);
  4. knees and ankles sit inside the legs, front to back (a joint in front of the leg swings the shin round empty air);
  5. nothing but the body between hip and bust: no coat panel stands out beside the waist.

    python3 tools/ep2_forge/hotel_women_rig_check.py <hotel_scarlett.glb> <hotel_daisy.glb>    # exit 1 on any failure
"""
import json
import struct
import sys

import numpy as np

COMP = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
ARM_LEVEL = 0.04
HANG_MAX = 0.09
TIP_SHARE = 0.5
LEG_IN = 0.02
WAIST_HALF = 0.26


def load(path):
    d = open(path, "rb").read()
    n, = struct.unpack_from("<I", d, 12)
    g = json.loads(d[20:20 + n])
    off = 20 + n
    blen, = struct.unpack_from("<I", d, off)
    return g, d[off + 8:off + 8 + blen]


def acc(g, b, i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    dt = np.dtype(COMP[a["componentType"]])
    k = NCOMP[a["type"]]
    start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = v.get("byteStride", 0) or dt.itemsize * k
    raw = np.frombuffer(b, np.uint8, count=stride * (a["count"] - 1) + dt.itemsize * k, offset=start)
    out = np.lib.stride_tricks.as_strided(raw, (a["count"], dt.itemsize * k), (stride, 1)).copy().view(dt).reshape(a["count"], k)
    if a.get("normalized"):
        out = out.astype(np.float64) / np.iinfo(dt).max
    return out.astype(np.float64)


def check(path):
    g, b = load(path)
    skin = g["skins"][0]
    names = [g["nodes"][j]["name"] for j in skin["joints"]]
    ibm = acc(g, b, skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    jpos = {nm: np.linalg.inv(m)[:3, 3] for nm, m in zip(names, ibm)}
    prim = next(p for m in g["meshes"] for p in m["primitives"] if "JOINTS_0" in p["attributes"])
    node = next(n for n in g["nodes"] if "mesh" in n and "skin" in n)
    P = acc(g, b, prim["attributes"]["POSITION"])
    J = acc(g, b, prim["attributes"]["JOINTS_0"]).astype(int)
    W = acc(g, b, prim["attributes"]["WEIGHTS_0"])
    # the skinned mesh's own node transform (bind space): Tripo/Blender exports leave it identity; honour scale if not
    if "scale" in node:
        P = P * np.array(node["scale"])
    ok = True
    head = jpos["Head"][1]
    la, ra = jpos["LeftArm"], jpos["RightArm"]
    good = abs(la[1] - ra[1]) <= ARM_LEVEL and la[1] < head and ra[1] < head
    print("  [%s] arm joints level at the shoulder: L %.3f R %.3f head %.3f" % ("PASS" if good else "FAIL", la[1], ra[1], head))
    ok &= good
    for pre in ("Left", "Right"):
        chain = [pre + "Arm", pre + "ForeArm", pre + "Hand"]
        ids = [names.index(c) for c in chain]
        share = np.zeros(len(P))
        for k in range(4):
            share += np.where(np.isin(J[:, k], ids), W[:, k], 0.0)
        hand, fore = jpos[pre + "Hand"], jpos[pre + "ForeArm"]
        tip = hand + (hand - fore)
        pts = [jpos[pre + "Arm"], fore, hand, tip]
        best = np.full(len(P), np.inf)
        cy = np.zeros(len(P))
        for a0, a1 in zip(pts[:-1], pts[1:]):
            d = a1 - a0
            t = np.clip(((P - a0) @ d) / max(1e-9, d @ d), 0, 1)
            cp = a0 + t[:, None] * d
            dist = np.linalg.norm(P - cp, axis=1)
            closer = dist < best
            best[closer] = dist[closer]
            cy[closer] = cp[closer, 1]
        riders = share >= 0.5
        hang = np.maximum(0.0, cy[riders] - P[riders, 1])
        worst = float(hang.max()) if hang.size else 0.0
        good = worst <= HANG_MAX
        print("  [%s] %s arm: nothing hangs on it (deepest rider %.3f m under the arm, max %.2f; %d riders)" % (
            "PASS" if good else "FAIL", pre, worst, HANG_MAX, int(riders.sum())))
        ok &= good
        sg = 1.0 if hand[0] > 0 else -1.0
        out = (P[:, 0] * sg > abs(hand[0]) + 0.02) & (P[:, 1] > jpos["neck"][1] - 0.35)
        loose = int((out & (share < TIP_SHARE)).sum())
        good = out.sum() > 0 and loose == 0
        print("  [%s] %s fingertips ride the hand: %d of %d past the hand joint left on the torso" % (
            "PASS" if good else "FAIL", pre, loose, int(out.sum())))
        ok &= good
    for joint in ("LeftLeg", "RightLeg", "LeftFoot", "RightFoot"):
        x, y, z = jpos[joint]
        leg = P[(np.abs(P[:, 1] - y) < 0.02) & (np.abs(P[:, 0] - x) < 0.09)]
        lo, hi = leg[:, 2].min(), leg[:, 2].max()
        good = lo + LEG_IN <= z <= hi - LEG_IN
        print("  [%s] %s sits in the leg: z %.3f in %.3f..%.3f" % ("PASS" if good else "FAIL", joint, z, lo, hi))
        ok &= good
    waist = P[(P[:, 1] > jpos["Spine02"][1]) & (P[:, 1] < jpos["Spine01"][1])]
    half = float(np.abs(waist[:, 0]).max())
    good = half <= WAIST_HALF
    print("  [%s] nothing hangs beside the waist: half width %.3f m, max %.2f" % ("PASS" if good else "FAIL", half, WAIST_HALF))
    ok &= good
    return ok


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    allok = True
    for p in sys.argv[1:]:
        print(p)
        allok &= check(p)
    print("HOTEL_WOMEN_RIG: %s" % ("PASS" if allok else "FAIL"))
    return 0 if allok else 1


if __name__ == "__main__":
    sys.exit(main())
