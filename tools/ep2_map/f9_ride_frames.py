#!/usr/bin/env python3
"""F9 (FIX THE SHIT 1): read the ride capture (tools/ep2_shots/auction_road_ride.tscn) and say what the founder saw.

  python3 tools/ep2_map/f9_ride_frames.py .farm/f9/ride [--gate]

Writes, into the ride folder:
  contact_sheet.png   every frame, labelled with metres ridden and road s (read it - this is the ride he took)
  F9_RIDE.md          per-frame flags + the crown table

Flags:
  INSIDE      the eye is inside geometry: one flat colour covers most of the frame and the sky is gone (a mountain,
              a rock or a tree trunk around the camera). Candidate "riding through a mountain" frames.
  CROWN_HOLE  a landmark oak's crown (its projected box, from ride.json) is mostly sky: the "half appearing" tree.
              Measured as the share of crown-box pixels that look like the sky sampled straight above the box.
  CROWN_POP   the crown's filled share jumps between consecutive frames by more than POP (the 60 m LOD hand-over
              with no cross-fade shows as a step here).

--gate exits 1 on any INSIDE frame, any CROWN_HOLE at or inside GATE_DIST, or any CROWN_POP. Thresholds are
deliberately simple; confirm every flag by opening the frame before you act on it.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageStat

INSIDE_SHARE = 0.72      # one colour bucket covering this share of the frame
# a full oak crown box: at least this share is leaves/limbs, not sky. Calibrated 2026-12-09 by tools/ep2_shots/f9_oak_coverage.tscn (the
# crown rendered with and without the tree, exact): a whole, solid landmark oak covers 0.22-0.50 of its own box (the box takes in the sky
# around the dome), and this sky-contrast read gives 0.35-0.60 for it at dusk. The old 0.55 came from crops in the wrong pixel space.
CROWN_FILLED_MIN = 0.30
POP = 0.18               # a step in the filled share between two frames 10 m apart
GATE_DIST = 160.0        # the brief: "from 150 m down to the gate" (+ margin)


def bucket(px: tuple[int, int, int]) -> tuple[int, int, int]:
    return (px[0] // 24, px[1] // 24, px[2] // 24)


def inside_share(img: Image.Image) -> float:
    small = img.convert("RGB").resize((96, 54))
    counts: dict = {}
    for px in small.getdata():
        b = bucket(px)
        counts[b] = counts.get(b, 0) + 1
    return max(counts.values()) / (96 * 54)


def crown_filled(img: Image.Image, rect: list[int]) -> float | None:
    if not rect:
        return None
    w, h = img.size
    x0, y0, x1, y1 = max(0, rect[0]), max(0, rect[1]), min(w - 1, rect[2]), min(h - 1, rect[3])
    if x1 - x0 < 6 or y1 - y0 < 6:
        return None
    if rect[0] <= 0 or rect[1] <= 0 or rect[2] >= w - 1:
        return None                                      # the crown runs off the frame: no sky strip above it to read against
    # the sky reference: a strip just above the crown box (or the top rows when the box touches the top)
    ry0 = max(0, y0 - max(6, (y1 - y0) // 6))
    ref = img.crop((x0, ry0, x1, max(ry0 + 3, y0))) if y0 > 3 else img.crop((x0, 0, x1, 3))
    sky = ImageStat.Stat(ref.convert("RGB")).mean
    # the crown proper: the upper two thirds of the box (the bottom third is trunk and ground)
    box = img.crop((x0, y0, x1, y0 + (y1 - y0) * 2 // 3)).convert("RGB").resize((48, 32))
    filled = 0
    for p in box.getdata():
        d = abs(p[0] - sky[0]) + abs(p[1] - sky[1]) + abs(p[2] - sky[2])
        if d > 60:
            filled += 1
    return filled / (48 * 32)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("ride")
    ap.add_argument("--gate", action="store_true")
    a = ap.parse_args()
    root = Path(a.ride)
    meta = json.loads((root / "ride.json").read_text())
    frames = meta["frames"]
    lines = ["# F9 ride", "", f"{len(frames)} frames every {meta['step']} m (from={meta['from']})", "",
             "| frame | ridden m | road s | inside | oak crowns (dist m: filled share, LOD) | flags |", "|---|---|---|---|---|---|"]
    last: dict = {}
    fail = False
    # the oak's LOD hand-over distance; 0 = none (F9 2026-12-09: one tree at every distance). Old ride.json files carry no key: 60 m.
    lod_far = float(meta.get("lod_far", 60.0))
    thumbs = []
    for fr in frames:
        img = Image.open(root / fr["frame"]).convert("RGB")
        ins = inside_share(img)
        flags = []
        if ins >= INSIDE_SHARE:
            flags.append("INSIDE")
            fail = True
        cells = []
        for oak in fr.get("oaks", []):
            near = lod_far <= 0.0 or oak["dist_m"] < lod_far
            rect = oak["rect"] if near else oak.get("rect_far", [])
            # the boxes are in the camera viewport's pixels (1280x720 under the project's stretch when the ride.json predates "view");
            # the PNG is the window's: scale them, or a 640x360 ride measures the wrong pixels (found 2026-12-09)
            vw, vh = fr.get("view", [1280, 720])
            if rect and (vw, vh) != img.size:
                rect = [round(rect[0] * img.size[0] / vw), round(rect[1] * img.size[1] / vh),
                        round(rect[2] * img.size[0] / vw), round(rect[3] * img.size[1] / vh)]
            share = crown_filled(img, rect)
            if share is None:
                continue
            cells.append(f"{oak['name']} {oak['dist_m']:.0f}: {share:.2f} {'near' if near else 'far'}")
            if share < CROWN_FILLED_MIN and oak["dist_m"] <= GATE_DIST:
                flags.append(f"CROWN_HOLE {oak['name']}")
                fail = True
            prev = last.get(oak["name"])
            if prev is not None and abs(share - prev) > POP:
                flags.append(f"CROWN_POP {oak['name']} {prev:.2f}->{share:.2f}")
                fail = True
            last[oak["name"]] = share
        lines.append(f"| {fr['frame']} | {fr['walked_m']:.0f} | {fr['road_s']:.0f} | {ins:.2f} | {'; '.join(cells)} | {' '.join(flags)} |")
        t = img.resize((256, 144))
        d = ImageDraw.Draw(t)
        d.rectangle([0, 0, 255, 14], fill=(0, 0, 0))
        d.text((3, 1), f"{fr['frame'][5:8]} rode {fr['walked_m']:.0f}m s={fr['road_s']:.0f} {' '.join(f.split()[0] for f in flags)}",
               fill=(255, 80, 80) if flags else (255, 255, 255))
        thumbs.append(t)
    cols = 6
    rows = (len(thumbs) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * 256, max(1, rows) * 144), (0, 0, 0))
    for i, t in enumerate(thumbs):
        sheet.paste(t, ((i % cols) * 256, (i // cols) * 144))
    sheet.save(root / "contact_sheet.png")
    (root / "F9_RIDE.md").write_text("\n".join(lines))
    print("\n".join(lines))
    print(f"F9_RIDE: {'FAIL' if fail else 'PASS'} (sheet {root / 'contact_sheet.png'})")
    return 1 if (a.gate and fail) else 0


if __name__ == "__main__":
    sys.exit(main())
