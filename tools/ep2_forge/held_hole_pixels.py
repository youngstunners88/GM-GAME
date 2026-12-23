#!/usr/bin/env python3
"""Count the pin-holes in the first-person weapons: magenta backdrop that shows INSIDE a weapon's silhouette (tools/ep2_shots/held_weapons_shot.tscn).

    python3 tools/ep2_forge/held_hole_pixels.py <dir with key_*.png> [<second dir to compare>]

A magenta region that never reaches the frame's border and is thinner than MAX_WIDTH pixels is a hole; wider ones are real openings
(the trigger guard, the space between bow and string).
"""
import glob
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

MAX_WIDTH = 9


def holes(path):
    p = np.asarray(Image.open(path).convert("RGB")).astype(int)
    mag = (p[..., 0] - p[..., 1] > 90) & (p[..., 2] - p[..., 1] > 90)
    lab, n = ndimage.label(mag)
    if n == 0:
        return 0
    border = set(np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    total = 0
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        if i in border:
            continue
        part = np.pad(lab[sl] == i, 1)
        if ndimage.distance_transform_edt(part).max() * 2 <= MAX_WIDTH:
            total += int(part.sum())
    return total


if __name__ == "__main__":
    dirs = sys.argv[1:]
    sums = [0] * len(dirs)
    for f in sorted(glob.glob(os.path.join(dirs[0], "key_*.png"))):
        row = [holes(os.path.join(d, os.path.basename(f))) for d in dirs]
        sums = [a + b for a, b in zip(sums, row)]
        if any(row):
            print("%-44s %s" % (os.path.basename(f), "  ".join("%6d" % r for r in row)))
    print("%-44s %s" % ("TOTAL", "  ".join("%6d" % r for r in sums)))
