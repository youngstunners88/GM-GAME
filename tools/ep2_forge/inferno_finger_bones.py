#!/usr/bin/env python3
"""Finger bones for Inferno, so his hands can close on a gun.

His hands are modelled half open and the rig ends at the hand bone. This adds <Side>Fingers1 (at the knuckles), <Side>Fingers2 (at the
middle joints) and LeftThumb1, all at rest, and shares the hand's own skin weight out to them. At rest the model is unchanged; only
Ep2BullHipFire bends them. The layout lives in HANDS (metres, in the hand bone's frame of the 2.4 m model).

  python3 tools/ep2_forge/inferno_finger_bones.py [glb] --check     # the gate (EP2_FINGER_BONES)
  python3 tools/ep2_forge/inferno_finger_bones.py [glb]             # rewrite in place
"""
import json
import struct
import sys

import numpy as np

import fix_inferno_shoulder_m2 as m2

HANDS = {
    "Right": {"fingers": (0, 1, 0), "muzzle": (-0.15, 0, -0.99), "palm": (0.99, 0, -0.15), "knuckle": 0.082, "middle": 0.135, "depth": -0.03,
              "thumb_side": (0.055, 0.085), "thumb_from": (0.01, 0.035), "thumb_to": (0.12, 0.13)},
    "Left": {"fingers": (0, -1, 0), "muzzle": (0.43, 0, 0.9), "palm": (-0.9, 0, 0.43), "knuckle": 0.20, "middle": 0.26, "depth": 0.02,
             "thumb_side": (0.055, 0.085), "thumb_from": (0.13, 0.16), "thumb_to": (0.27, 0.28), "thumb_at": (0.0, -0.15, 0.07)},
}
NEW = ("RightFingers1", "RightFingers2", "LeftFingers1", "LeftFingers2", "LeftThumb1")
UNITS = 100.0       # the rig's bones are in centimetres


def unit(v):
    v = np.array(v, dtype=np.float64)
    return v / np.linalg.norm(v)


def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def shares(p, c):
    """Fingers1, Fingers2 and thumb share of the hand's weight at p (metres, hand frame)."""
    along, across = p @ unit(c["fingers"]), p @ unit(c["muzzle"])
    thumb = ramp(*c["thumb_side"], across) * ramp(*c["thumb_from"], along) * (1 - ramp(*c["thumb_to"], along))
    f1 = ramp(c["knuckle"] - 0.018, c["knuckle"] + 0.018, along) * (1 - thumb)
    f2 = ramp(c["middle"] - 0.014, c["middle"] + 0.014, along)
    return f1 * (1 - f2), f1 * f2, thumb


def joints_of(side, c):
    f, n = unit(c["fingers"]), unit(c["palm"])
    a, b = f * c["knuckle"] + n * c["depth"], f * c["middle"] + n * c["depth"]
    out = [(side + "Fingers1", side + "Hand", a, a), (side + "Fingers2", side + "Fingers1", b, b - a)]
    if "thumb_at" in c:
        t = np.array(c["thumb_at"], dtype=np.float64)
        out.append((side + "Thumb1", side + "Hand", t, t))
    return out


def check(j, d, off):
    names = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
    skin = [p["attributes"] for p in j["meshes"][0]["primitives"]]
    jnt, wgt = (np.concatenate([m2.accessor(d, j, off, a[k])[0] for a in skin]) for k in ("JOINTS_0", "WEIGHTS_0"))
    fails = 0
    for b in NEW:
        n = int(((jnt == names.index(b)) & (wgt > 0.5)).any(1).sum()) if b in names else 0
        fails += n < 20
        print("[%s] %s carries %d vertices" % ("PASS" if n >= 20 else "FAIL", b, n))
    ok = bool(np.allclose(wgt.sum(1), 1, atol=0.01))
    fails += not ok
    print("[%s] every vertex's skin weights add up to 1" % ("PASS" if ok else "FAIL"))
    print("EP2_FINGER_BONES: %d checks, %d FAIL" % (len(NEW) + 1, fails))
    return 1 if fails else 0


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = args[0] if args else m2.GLB
    d, j, off = m2.read(path)
    if "--check" in sys.argv:
        return check(j, d, off)
    skin = j["skins"][0]
    names = [j["nodes"][k]["name"] for k in skin["joints"]]
    if NEW[0] in names:
        raise SystemExit("he already has finger bones")
    at = j["meshes"][0]["primitives"][0]["attributes"]
    pos = m2.accessor(d, j, off, at["POSITION"])[0].astype(np.float64)
    jnt = m2.accessor(d, j, off, at["JOINTS_0"])[0]
    wgt = m2.accessor(d, j, off, at["WEIGHTS_0"])[0]
    ia = j["accessors"][skin["inverseBindMatrices"]]
    iv = j["bufferViews"][ia["bufferView"]]
    ibm = np.frombuffer(d, np.float32, ia["count"] * 16, off + iv.get("byteOffset", 0) + ia.get("byteOffset", 0)).reshape(-1, 4, 4).transpose(0, 2, 1)
    ibm = [m.astype(np.float64) for m in ibm]
    full = np.zeros((len(pos), len(names) + len(NEW)))
    for k in range(4):
        np.add.at(full, (np.arange(len(pos)), jnt[:, k]), wgt[:, k])
    for side, c in HANDS.items():
        h = names.index(side + "Hand")
        bind = ibm[h]
        local = (pos @ bind[:3, :3].T + bind[:3, 3]) / UNITS
        hand_w = full[:, h].copy()
        part = shares(local, c)
        for i, (name, parent, at_hand, at_parent) in enumerate(joints_of(side, c)):
            j["nodes"].append({"name": name, "translation": (at_parent * UNITS).tolist()})
            node = len(j["nodes"]) - 1
            j["nodes"][skin["joints"][names.index(parent)]].setdefault("children", []).append(node)
            skin["joints"].append(node)
            names.append(name)
            move = np.eye(4)
            move[:3, 3] = -at_hand * UNITS
            ibm.append(move @ bind)
            full[:, len(names) - 1] = hand_w * part[i]
            full[:, h] -= hand_w * part[i]
    top = np.argsort(-full, axis=1)[:, :4]
    w4 = np.take_along_axis(full, top, 1)
    w4 = np.clip(w4, 0, None)
    w4 /= w4.sum(1, keepdims=True)
    top = np.where(w4 > 0, top, 0)
    # the inverse bind matrices grow: give them a view of their own at the end of the file
    blob = d[off:off + j["buffers"][0]["byteLength"]]
    blob += b"\0" * (-len(blob) % 4)
    mats = np.array(ibm).transpose(0, 2, 1).astype(np.float32).tobytes()
    j["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(mats)})
    ia.update(bufferView=len(j["bufferViews"]) - 1, byteOffset=0, count=len(ibm))
    blob += mats
    j["buffers"][0]["byteLength"] = len(blob)
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    flat = struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js
    flat += struct.pack("<II", len(blob), 0x004E4942) + blob
    off = 28 + len(js)
    uv = m2.accessor(flat, j, off, at["TEXCOORD_0"])[0]
    tris = m2.accessor(flat, j, off, j["meshes"][0]["primitives"][0]["indices"])[0].reshape(-1, 3)
    out = m2.rebuild(flat, j, off, np.zeros(0, dtype=np.int64), uv, tris, {"JOINTS_0": top, "WEIGHTS_0": w4})
    with open(path, "wb") as f:
        f.write(out)
    print("added %s; %d -> %d bytes" % (", ".join(NEW), len(d), len(out)))
    d, j, off = m2.read(path)
    return check(j, d, off)


if __name__ == "__main__":
    sys.exit(main())
