#!/usr/bin/env python3
"""H7 (FIX THE SHIT 3, founder 2026-12-12, image h4: "Remove thios from the rifle as it doesnt make sense").

The scoped Sharps (src/episode2/extras/armory/sharps_scoped.glb) still carries the base and lowered leaf of the original rifle's ladder
rear sight on the barrel, just ahead of the scope's objective: 0.10-0.20 m along the barrel (game z), standing up to 0.031 m high where
the barrel's top is ~0.016 m. build_scoped_sharps.py cut away only the faces above 0.027 m, so this part survived; from his eye, close to
the scope, it reads as an upright blade with a flat piece under it.

The mesh is a scan (Tripo): the sight's faces share vertices with the barrel, so deleting them leaves spikes and a gap (tried, measured).
Instead every vertex of that stretch that stands above the barrel's own top line is pressed down onto it. The top line is measured
across the barrel's width from the clean barrel on both sides of the stretch (2 mm bins in x). Only POSITION values of that stretch
change: the file keeps every byte of its layout, and the scope, its mounts, materials, textures and the rest of the rifle are untouched.
Idempotent.

    python3 -I tools/ep2_forge/strip_sharps_ladder.py src/episode2/extras/armory/sharps_scoped.glb [--check]

--check: report how far the stretch still stands above the barrel's line (exit 1 when over 1 mm), change nothing.
"""
import json
import struct
import sys

Z_SPOT = (0.095, 0.205)              # game z along the barrel: ahead of the scope tube's front (0.096), up to the barrel band
CLEAN = [(0.05, 0.07), (0.21, 0.25)]  # clean barrel either side: its top line comes from here
X_HALF = 0.034
BIN = 0.002


def main() -> int:
    path = sys.argv[1]
    check = "--check" in sys.argv
    data = bytearray(open(path, "rb").read())
    json_len = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(bytes(data[20:20 + json_len]))
    bin_start = 20 + json_len + 8
    prim = next(m for m in gltf["meshes"] if m["name"] == "Gun")["primitives"][0]
    acc = gltf["accessors"][prim["attributes"]["POSITION"]]
    view = gltf["bufferViews"][acc["bufferView"]]
    assert acc["componentType"] == 5126 and acc["type"] == "VEC3"
    p0 = bin_start + view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    stride = view.get("byteStride", 12)
    pts = [struct.unpack_from("<fff", data, p0 + i * stride) for i in range(acc["count"])]

    # the barrel's top line across its width, from the clean stretches (the lower of the two at each x: never above either)
    lines = []
    for z0, z1 in CLEAN:
        top = {}
        for x, y, z in pts:
            if z0 < z < z1 and abs(x) < X_HALF and y > -0.03:
                k = round(x / BIN)
                top[k] = max(top.get(k, -1.0), y)
        lines.append(top)
    cap = {k: min(lines[0][k], lines[1][k]) for k in lines[0] if k in lines[1]}

    def cap_at(x):
        k = round(x / BIN)
        for d in range(0, 6):                      # nearest measured bin
            for kk in (k - d, k + d):
                if kk in cap:
                    return cap[kk]
        return None

    worst = 0.0
    moved = 0
    for i, (x, y, z) in enumerate(pts):
        if not (Z_SPOT[0] < z < Z_SPOT[1] and abs(x) < X_HALF and y > 0.0):
            continue
        c = cap_at(x)
        if c is None or y <= c:
            continue
        worst = max(worst, y - c)
        moved += 1
        if not check:
            struct.pack_into("<f", data, p0 + i * stride + 4, c)
    if check:
        print("SIGHT stands %.1f mm above the barrel's line (%d vertices)" % (worst * 1000.0, moved))
        return 1 if worst > 0.001 else 0
    open(path, "wb").write(bytes(data))
    print("SIGHT pressed onto the barrel: %d vertices, the highest %.1f mm" % (moved, worst * 1000.0))
    return 0


if __name__ == "__main__":
    sys.exit(main())
