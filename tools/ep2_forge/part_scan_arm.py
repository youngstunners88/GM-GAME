#!/usr/bin/env python3
"""Give the forearm stub scanned into a weapon its own surface, "LilBluntScanArm", so the first-person view can leave it out and wear Lil
Blunt's own forearm (Ep2LilBluntArms.grow_on_scan). No vertex, face or texel changes: only which surface a face belongs to.
The stub is every bare-skin face past the glove: between glove and bracer, in the bracer's mouth, and all that lies beyond it.
Where the scan's bracer is not his (BRACERS), that loose piece gets the surface "LilBluntScanBracer" in the same way.
Run it again after replacing one of the models, after olive_gloves.py.

  python3 tools/ep2_forge/part_scan_arm.py [name ...]        # numpy scipy pillow opencv-python-headless
Prints each arm's place for Ep2LilBluntArms.SCAN_ARMS: the bracer's mouth, the way it opens and the wrist's radius there.
"""
import json
import os
import sys

import numpy as np
from scipy.spatial import cKDTree

import olive_gloves as og

SURFACE = "LilBluntScanArm"
# box: where the arm is, model metres. axis / at: the bracer's own axis and a point on it (a circle fitted to its band). gap: how far back
# along it bare skin shows between glove and bracer. mouth: where the skin leaves the bracer; past `clear` there is no leather left.
# reach: nothing further from the axis is skin while leather is near.
ARMS = {
    "winchester_1886": [{"box": og.B(.0, .4, -.05, .24, -.2, .12), "axis": (.693, -.686, -.223), "at": (.191, .077, -.054), "gap": -.13, "mouth": .055, "clear": .064, "reach": .083}],
    "winchester_1887": [{"box": og.B(-.06, .2, -.4, -.08, 0, .2), "axis": (.4, -.902, -.161), "at": (.018, -.206, .096), "gap": -.09, "mouth": .04, "clear": .053, "reach": .0715}],
    "mp18": [{"box": og.B(-.04, .2, -.35, -.05, -.13, .08), "axis": (.363, -.853, -.375), "at": (.028, -.152, -.005), "gap": -.09, "mouth": .036, "clear": .042, "reach": .061}],
    "thompson": [{"box": og.B(-.03, .26, -.34, -.05, -.05, .14), "axis": (.714, -.681, -.162), "at": (.064, -.167, .071), "gap": -.09, "mouth": .04, "clear": .044, "reach": .0615},
                 {"box": og.B(-.13, .0, -.2, -.04, -.4, -.24), "axis": (-.016, -.218, -.976), "at": (-.077, -.107, -.282), "gap": -.09, "mouth": -.045, "clear": .0, "reach": .05}],
    "pickaxe": [{"box": og.B(.24, .6, -.05, .3, -.2, .15), "axis": (.909, -.403, -.106), "at": (.352, .137, -.047), "gap": -.03, "mouth": .02, "clear": .003, "reach": .064}],
}

BRACER = "LilBluntScanBracer"
# a point inside the bracer: the loose piece that wraps it is the bracer
BRACERS = {"thompson": (.054, -.169, .069)}


def split(g, apart, name):
    """The faces `apart` of the gun's surface become a surface of their own."""
    prims, mats, acc = g.j["meshes"][0]["primitives"], g.j["materials"], g.j["accessors"]
    own = json.loads(json.dumps(mats[prims[0]["material"]]))
    own["name"] = name
    mats.append(own)
    prims.append({**prims[0], "material": len(mats) - 1})
    for p, t in ((prims[0], g.tris[0][~apart]), (prims[-1], g.tris[0][apart])):
        acc.append({"bufferView": g.add_view(t.astype("<u4").tobytes()), "componentType": 5125, "count": t.size, "type": "SCALAR"})
        p["indices"] = len(acc) - 1
    og._drop_unused_accessors(g.j)
    g.save()


def find_bracer(g, at):
    """The biggest loose piece whose middle lies within 3 cm of `at`."""
    tri = g.tris[0]
    weld = np.unique(np.round(g.pos, 5), axis=0, return_inverse=True)[1].reshape(-1)[tri]
    piece, _ = og.pieces(weld, weld.max() + 1)
    mid = g.pos[tri].mean(1)
    near = [i for i in np.unique(piece) if np.linalg.norm(mid[piece == i].mean(0) - at) < .03]
    return piece == max(near, key=lambda i: (piece == i).sum())


def find_arm(g, spec):
    """Which faces of the gun's surface are the arm, and the wrist's radius at the bracer's mouth."""
    tri = g.tris[0]
    mid, size = g.pos[tri].mean(1), og.area(g, tri)
    axis = np.array(spec["axis"]) / np.linalg.norm(spec["axis"])
    along = (mid - spec["at"]) @ axis
    off = np.linalg.norm(mid - spec["at"] - along[:, None] * axis, axis=1)
    near = cKDTree(mid).query(mid, 12)[1]
    colour = og.lab(np.median(og.texels(g, tri), 1))
    weight = size[near] + 1e-9
    smooth = (colour[near] * weight[..., None]).sum(1) / weight.sum(1)[:, None]
    here = ((mid >= spec["box"][:, 0]) & (mid <= spec["box"][:, 1])).all(1) & (off < .16)
    green = (smooth[:, 1] < -7) & (smooth[:, 2] > 7)
    arm = here & (((along > spec["gap"]) & green & (off < spec["reach"])) | (along > spec["clear"]))
    for _ in range(2):        # specks of one in the other
        share = arm[near].mean(1)
        arm = here & (along > spec["gap"]) & ((share > .7) | (arm & (share > .3)))
    far = ((g.pos[tri] - spec["at"]) @ axis).max(1)        # no face of the bracer reaches out of its own mouth
    arm |= here & (far > spec["clear"])
    ring = arm & (np.abs(along - spec["mouth"]) < .012)
    return arm, float(np.quantile(off[ring], .9))


def main():
    for name in [a for a in sys.argv[1:]] or list(ARMS):
        g = og.Glb(og.GUNS[name]["path"])
        prims, mats = g.j["meshes"][0]["primitives"], g.j["materials"]
        if name in BRACERS and not any(mats[p["material"]]["name"] == BRACER for p in prims):
            bracer = find_bracer(g, BRACERS[name])
            print("%s: %d bracer faces" % (name, bracer.sum()))
            split(g, bracer, BRACER)
            g = og.Glb(og.GUNS[name]["path"])
            prims, mats = g.j["meshes"][0]["primitives"], g.j["materials"]
        had = next((i for i, p in enumerate(prims) if mats[p["material"]]["name"] == SURFACE), None)
        if had is not None:
            print("%s: already has its arm apart (%d faces)" % (name, len(g.tris[had])))
            continue
        whole = np.zeros(len(g.tris[0]), bool)
        for spec in ARMS[name]:
            arm, r = find_arm(g, spec)
            whole |= arm
            axis = np.array(spec["axis"]) / np.linalg.norm(spec["axis"])
            print("%s: %d arm faces, mouth %s, opens %s, wrist radius %.3f" % (name, arm.sum(), (spec["at"] + axis * spec["mouth"]).round(3), axis.round(3), r))
        split(g, whole, SURFACE)
        print("%s: %d bytes" % (name, os.path.getsize(g.path)))


if __name__ == "__main__":
    main()
