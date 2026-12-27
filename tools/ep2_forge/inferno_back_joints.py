#!/usr/bin/env python3
"""Inferno's back and shoulders bend with his chest: three follower joints for the skin his hips and lower spine carry.

`Spine` carries his arms, neck and head, but the skin of his back and the back of his delts hangs on `Hips`, `Spine02` and `Spine01`.
Each of those gets a child joint (Back*) with no offset and no clip track, which takes over its weight above the waist. Unmoved, a
follower is its parent, so every clip draws the same body; Ep2BullBar.bend_back turns the followers with `Spine`.
Weight moved to `Spine` itself would change his walk. For a re-exported model this runs last, after inferno_back.py.

  python3 tools/ep2_forge/inferno_back_joints.py [glb] --check     # the gate (EP2_BACK_JOINTS)
  python3 tools/ep2_forge/inferno_back_joints.py [glb]             # rewrite in place
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ep2_lips"))
from glb import Glb  # noqa: E402

GLB = "src/episode2/assets/inferno_bull_rigged.glb"
FOLLOW = {"Hips": "BackHips", "Spine02": "BackSpine02", "Spine01": "BackSpine01"}
LOW, HIGH = 1.25, 1.55      # native metres: over his belt pouches, under his armpits
LEFT_BEHIND = 0.02          # --check: most weight a vertex above HIGH may still have on Hips, Spine02 or Spine01


def share(y):
    s = np.clip((y - LOW) / (HIGH - LOW), 0.0, 1.0)
    return s * s * (3.0 - 2.0 * s)


def names(g):
    return [g.j["nodes"][n]["name"] for n in g.j["skins"][0]["joints"]]


def prims(g):
    return [p for m in g.j["meshes"] for p in m["primitives"] if "JOINTS_0" in p["attributes"]]


def check(g):
    have = names(g)
    old = [have.index(b) for b in FOLLOW]
    worst = 0.0
    for p in prims(g):
        a = p["attributes"]
        w = np.where(np.isin(g.read(a["JOINTS_0"]), old), g.read_float(a["WEIGHTS_0"]), 0.0).sum(1)
        high = g.read(a["POSITION"])[:, 1] > HIGH
        worst = max(worst, float(w[high].max(initial=0.0)))
    ok = set(FOLLOW.values()) <= set(have) and worst <= LEFT_BEHIND
    print("[%s] the skin over his armpits follows his chest (most weight left behind %.3f)" % ("PASS" if ok else "FAIL", worst))
    print("EP2_BACK_JOINTS: 1 checks, %d FAIL" % (0 if ok else 1))
    return 0 if ok else 1


def split(j, w, y, pairs):
    """One vertex: move share(y) of each parent's weight to its follower. With no slot left, the pair nearest to whole goes whole."""
    parts = {}
    for b, v in zip(j, w):
        if v > 0.0:
            parts[int(b)] = parts.get(int(b), 0.0) + float(v)
    s = {b: float(share(y)) for b in parts if b in pairs}
    while len(parts) + sum(0.0 < k < 1.0 for k in s.values()) > 4:
        b = min((b for b in s if 0.0 < s[b] < 1.0), key=lambda b: parts[b] * min(s[b], 1.0 - s[b]))
        s[b] = round(s[b])
    out = []
    for b, v in parts.items():
        k = s.get(b, 0.0)
        out += [(b, v * (1.0 - k))] * (k < 1.0) + [(pairs.get(b), v * k)] * (k > 0.0)
    out += [(0, 0.0)] * (4 - len(out))
    return [o[0] for o in out], [o[1] for o in out]


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else GLB
    g = Glb(path)
    if "--check" in sys.argv:
        return check(g)
    have = names(g)
    if FOLLOW["Hips"] in have:
        print("already has the follower joints")
        return 0
    skin = g.j["skins"][0]
    ibm = g.read(skin["inverseBindMatrices"])
    pairs = {}
    for parent, name in FOLLOW.items():
        slot = have.index(parent)
        g.j["nodes"].append({"name": name})
        g.j["nodes"][skin["joints"][slot]].setdefault("children", []).append(len(g.j["nodes"]) - 1)
        pairs[slot] = len(skin["joints"])
        skin["joints"].append(len(g.j["nodes"]) - 1)
        ibm = np.concatenate([ibm, ibm[slot:slot + 1]])
    skin["inverseBindMatrices"] = g.add(ibm, "MAT4")
    moved = 0
    for p in prims(g):
        a = p["attributes"]
        pos, jnt, wgt = g.read(a["POSITION"]), g.read(a["JOINTS_0"]), g.read(a["WEIGHTS_0"])
        assert wgt.dtype == np.float32
        rows = np.nonzero((pos[:, 1] > LOW) & (np.isin(jnt, list(pairs)) & (wgt > 0.0)).any(1))[0]
        for i in rows:
            jnt[i], wgt[i] = split(jnt[i], wgt[i], pos[i, 1], pairs)
        for key, arr in (("JOINTS_0", jnt), ("WEIGHTS_0", wgt)):
            acc = g.j["accessors"][a[key]]
            start = g.j["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0)
            g.bin[start:start + arr.nbytes] = arr.tobytes()
        moved += len(rows)
    g.save(path)
    print("%d vertices follow his chest" % moved)
    return check(Glb(path))


if __name__ == "__main__":
    sys.exit(main())
