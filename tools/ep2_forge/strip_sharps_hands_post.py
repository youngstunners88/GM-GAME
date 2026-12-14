#!/usr/bin/env python3
"""J6 (FIX THE SHIT 4, founder 2026-12-14, image j06: "I told you to remove this shit"): the upright post he circled at the front of the
Sharps' scope is not on the rifle at all. H7 (12-12) pressed the old ladder sight on the scoped rifle (sharps_scoped.glb) flat, and the
rifle alone shows no post (tools/ep2_shots/weapon_consistency_shot: hip-sharps_buffalo-gun.png). It comes with Lil Blunt's GLOVES:
sharps_hands.glb was cut out of his Meshy Sharps (tools/ep2_forge/graft_sharps_hands.py), and that model's own front sight - four small
islands at game z 0.24-0.26, standing up to 0.119 m over the bore (the barrel's top is ~0.016 m) - was left standing beside the support glove.

With them goes the flat piece under the post he circled with it: shards of that model's barrel shell lying on and beside the barrel's
top between the scope's front and the post (all of the gloves file there stands above the barrel; the support glove holds the fore-end
from below). This drops exactly those faces: every triangle whose three corners all belong to the post's islands, or all lie in the shard
window, becomes degenerate (its three indices
point at its first corner), so nothing else in the file moves - the gloves, cuff, materials and textures are byte-for-byte the same.
An island is the post when it lies wholly at z 0.235-0.27 and wholly above y 0.02, and reaches over y 0.06. Idempotent.

    python3 -I tools/ep2_forge/strip_sharps_hands_post.py src/episode2/extras/armory/sharps_hands.glb [--check]

--check: report the post's live triangles (exit 1 when any), change nothing.
"""
import json
import struct
import sys

Z_BAND = (0.235, 0.27)
Y_FLOOR = 0.02
Y_REACH = 0.06
# the flat piece under it, inside his circle: shards of the Meshy rifle's barrel shell lying on and beside the barrel's top, between the
# scope's front (game z 0.096) and the post; everything of the gloves file there stands above the barrel's top (0.016) - the support
# glove holds the fore-end from below and never reaches it
SHARDS_Z = (0.03, 0.45)
SHARDS_Y = 0.006


def main() -> int:
    path = sys.argv[1]
    check = "--check" in sys.argv
    data = bytearray(open(path, "rb").read())
    json_len = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(bytes(data[20:20 + json_len]))
    b0 = 20 + json_len + 8
    prim = gltf["meshes"][0]["primitives"][0]

    def where(i):
        a = gltf["accessors"][i]
        v = gltf["bufferViews"][a["bufferView"]]
        return a, b0 + v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", 0)

    a, o, st = where(prim["attributes"]["POSITION"])
    st = st or 12
    pts = [struct.unpack_from("<fff", data, o + i * st) for i in range(a["count"])]
    ia, io, _ = where(prim["indices"])
    fmt = {5121: "<B", 5123: "<H", 5125: "<I"}[ia["componentType"]]
    sz = struct.calcsize(fmt)
    idx = [struct.unpack_from(fmt, data, io + i * sz)[0] for i in range(ia["count"])]

    par = list(range(len(pts)))

    def root(x):
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x

    for t in range(0, len(idx), 3):
        if idx[t] == idx[t + 1] == idx[t + 2]:
            continue
        par[root(idx[t + 1])] = root(idx[t])
        par[root(idx[t + 2])] = root(idx[t])
    seen = {}
    for i, p in enumerate(pts):                        # glTF splits a vertex at UV seams: weld by position
        k = (round(p[0], 5), round(p[1], 5), round(p[2], 5))
        if k in seen:
            par[root(i)] = root(seen[k])
        else:
            seen[k] = i
    islands = {}
    for i in range(len(pts)):
        islands.setdefault(root(i), []).append(i)
    post = set()
    for vs in islands.values():
        ys = [pts[i][1] for i in vs]
        zs = [pts[i][2] for i in vs]
        if min(zs) >= Z_BAND[0] and max(zs) <= Z_BAND[1] and min(ys) > Y_FLOOR and max(ys) > Y_REACH:
            post.update(vs)
    def shard(t):                                      # the face's centre lies over the barrel's top, ahead of the scope's front
        c = [sum(pts[idx[t + k]][j] for k in range(3)) / 3.0 for j in range(3)]
        return SHARDS_Z[0] <= c[2] <= SHARDS_Z[1] and c[1] > SHARDS_Y
    live = [t for t in range(0, len(idx), 3) if not (idx[t] == idx[t + 1] == idx[t + 2])
            and (all(idx[t + k] in post for k in range(3)) or shard(t))]
    top = max((pts[i][1] for t in live for i in idx[t:t + 3]), default=0.0)
    if check:
        print("POST %d live triangles, standing to %.1f mm over the bore" % (len(live), top * 1000.0))
        return 1 if live else 0
    for t in live:
        for k in (1, 2):
            struct.pack_into(fmt, data, io + (t + k) * sz, idx[t])
    open(path, "wb").write(bytes(data))
    print("POST dropped: %d triangles (it stood %.1f mm over the bore)" % (len(live), top * 1000.0))
    return 0


if __name__ == "__main__":
    sys.exit(main())
