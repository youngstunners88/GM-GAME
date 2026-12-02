"""New Fixes C5 (founder 2026-11-29: "the bridge must be on the map"): ink Inferno's road and his timber bridge (Ep2TownBridge, world
x 96, south-east of the town) onto the chart's EXISTING river (y ~884) and railway (y ~904) south of the town inset.

The committed chart (src/episode2/ui/region_map.png, last redrawn in ea941717) no longer matches tools/ep2_map/build_map.py (that source
predates the bottom river, the railway and the Day-88 dock), and build_map.py needs DejaVuSerif at a Debian path. So this adds the strokes
to the PNG itself: only the pixels the strokes touch change, each to its nearest colour in the chart's own palette.

    ~/tools/venv-mocap/bin/python3 -I tools/ep2_map/add_bridge_c5.py src/episode2/ui/region_map.png
"""
import math
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONTS = ["/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf", "/usr/share/fonts/noto/NotoSerif-Regular.ttf"]
INK = "#49331f"
BRIDGE_X = 800              # map x of the crossing (clear of the RIVER label at ~723 and the Auction grounds label at ~1060)
RIVER_Y, RAIL_Y = 884, 904  # the chart's river and railway lines here


def font(size):
    for f in FONTS:
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def dashed(d, pts):
    """build_map.py's road(): 9 px dashes every 17 px, 3 px wide."""
    for a, b in zip(pts, pts[1:]):
        length = math.dist(a, b)
        for k in range(int(length / 17)):
            t = k * 17 / length
            u = min(1, (k * 17 + 9) / length)
            d.line((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u), fill=INK, width=3)


def main(path):
    src = Image.open(path)
    pal = src if src.mode == "P" else src.convert("P")
    im = src.convert("RGB")
    d = ImageDraw.Draw(im)
    # Inferno's road: out of the street's south end, behind the church and the Reserve, east to the crossing, over it
    dashed(d, [(372, 778), (420, 806), (660, 822), (BRIDGE_X, 846), (BRIDGE_X, RIVER_Y - 14)])
    # the bridge: two rails of a deck over the river and the railway, plank ticks between them
    for sx in (-7, 7):
        d.line((BRIDGE_X + sx, RIVER_Y - 16, BRIDGE_X + sx, RAIL_Y + 8), fill=INK, width=3)
    for y in range(RIVER_Y - 13, RAIL_Y + 7, 5):
        d.line((BRIDGE_X - 7, y, BRIDGE_X + 7, y), fill=INK, width=1)
    d.text((BRIDGE_X + 14, RIVER_Y - 22), "Bridge • to Blondie’s", font=font(17), fill=INK, anchor="lm")
    # only the pixels the strokes touched change (nearest colour already used by the chart)
    before = np.asarray(src.convert("RGB"), dtype=np.int32)
    after = np.asarray(im, dtype=np.int32)
    idx = np.array(pal, dtype=np.uint8)
    palette = np.array(pal.getpalette()[: 256 * 3], dtype=np.int32).reshape(-1, 3)
    used = np.unique(idx)
    ys, xs = np.nonzero(np.any(before != after, axis=2))
    for y, x in zip(ys, xs):
        idx[y, x] = used[int(np.argmin(((palette[used] - after[y, x]) ** 2).sum(axis=1)))]
    out = Image.fromarray(idx, mode="P")
    out.putpalette(pal.getpalette())
    if "transparency" in pal.info:
        out.info["transparency"] = pal.info["transparency"]
    out.save(path, optimize=True)
    print("C5 bridge inked into", path, "- pixels changed:", len(ys))


main(sys.argv[1])
