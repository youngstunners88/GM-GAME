#!/usr/bin/env python3
"""F9 (FIX THE SHIT 1): audit the auction road against everything standing on or beside it.

Reads the JSON written by tools/ep2_shots/auction_road_obstacles.tscn (every mesh footprint in the ROAD FRAME:
s = metres along the road from the trail fork, d = metres to its right, y = world height; plus LOD nodes and, for
the Logan's-Lake route, the lake's terrain height sampled on a 2 m grid) and reports, per route:

  ON_ROAD     non-flat meshes whose footprint overlaps the road strip (|d| <= ROAD_HALF + margin) and rise above
              RIDE_CLEAR (a rider would pass through them)
  EYE_INSIDE  metres of road where the mounted eye (MOUNTED_EYE) lies inside a mesh's bounding box -> "riding
              through a mountain". AABBs are conservative: treat each hit as a CANDIDATE and confirm it in a capture.
  CORRIDOR    tall meshes inside the roam corridor (|d| <= CORRIDOR) - fine for scatter, wrong for a mountain
  BURIED      metres of road where the lent room's terrain stands above the road strip (lake route only)
  LOD         nodes with a visibility_range hand-over seen from the road with fade_mode DISABLED (a visible pop)
  HORIZON     the tallest landforms in view, with bearing and distance from the road (the "mountains" a rider sees)

and draws a top-down PNG (road, corridor, every footprint coloured by height, hits in red).

  python3 tools/ep2_map/f9_road_audit.py .farm/f9/obstacles.json --out .farm/f9 [--route trail] [--gate]

--gate exits 1 when the LIVE route (trail, the one the session plays since New Fixes C7) has any ON_ROAD or
EYE_INSIDE hit, or any un-faded LOD hand-over within LOD_SIGHT of the road. Ignore-list a mesh only with a reason
(IGNORE below), never by widening a margin.

Run the probe with a REAL renderer (xvfb-run + gl_compatibility): under --headless the dummy renderer returns an
identity transform for every MultiMesh instance and the scatter collapses onto its node's origin.
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

LIVE_ROUTE = "trail"          # LogansLakeChamber._on_road_start() returns false since C7: the lake hand-over is dead code
RIDE_CLEAR = 1.2              # anything taller than this on the strip is in the horse's way (posts, fences, rocks, trees)
EYE = 2.18                    # AuctionRoadChamber.MOUNTED_EYE
HEADROOM = EYE + 0.8          # a crown or beam whose underside is above this passes over a mounted rider
STRIP_MARGIN = 0.5
LOD_SIGHT = 250.0             # an LOD hand-over this close to the road is in the rider's view
BURY = 0.3                    # terrain this far above the road strip covers it
# meshes that legitimately stand on the strip (path substring -> reason). Keep this list short and explained.
IGNORE = {
    "Camera3D/": "the player's own camera and viewmodel",
    "AuctionHouse/Auc_Building": "the hall itself, at the road's end (PORCH_S)",
    "AuctionHouse/Auc_Stage": "inside the hall",
    "AuctionGate": "the gate arch the road passes under (posts stand outside the strip, the beam is above the eye)",
    "PaintedSign_": "boards on the gate arch",
    "Horse": "the player's own horse and the claim wagon's team (actors, they move)",
    "Harness": "the claim wagon's team",
    "char1": "people (actors)",
    "visitor_": "visitor rigs (actors)",
    "FarMarkers/FarLamp": "the gate's lamp posts (beside the strip)",
    "Auc_LampPost": "lamp posts lining the lit road in (beside the strip)",
    "FounderWing": "the vultures (they fly)",
    "FounderHand": "the vultures (they fly)",
    "FounderBody": "the vultures (they fly)",
    # F9 2026-12-09:
    "ActualLogansLake/ShoreAndMountain": "a heightfield: its box is the whole lake and its foot (trap 3); judged by sampling instead "
                                         "(BURIED, RIDE BEFORE THE FORK) and by tests/ep2_auction_road_f9_test (no foot triangle over the road)",
    "ClaimWagon": "the claim checkpoint across the road until the papers are shown (CLAIM beat, by design); rolled aside and solid "
                  "after (tests/ep2_auction_road_f9_test)",
    "AuctionHouse/Band": "the band on the stage inside the hall, seen only through its doors (the hall people's CROWD_DRAW_FAR)",
}


def ignored(path: str) -> str | None:
    for k, why in IGNORE.items():
        if k in path:
            return why
    return None


def merge(spans: list[tuple[float, float]]) -> list[tuple[float, float]]:
    out: list[tuple[float, float]] = []
    for a, b in sorted(spans):
        if out and a <= out[-1][1]:
            out[-1] = (out[-1][0], max(out[-1][1], b))
        else:
            out.append((a, b))
    return out


def audit(road: dict, route: str, data: dict) -> dict:
    half = float(road["half"]) + STRIP_MARGIN
    corridor = float(road["corridor"])
    s_start, s_end = float(road["start_s"]), float(road["porch_s"])
    meshes = data["meshes"]
    on_road, eye_inside, corridor_hits, horizon = [], [], [], []
    for m in meshes:
        if m.get("flat"):
            continue
        why = ignored(m["path"])
        ov_s0, ov_s1 = max(m["s0"], s_start), min(m["s1"], s_end)
        crosses_strip = m["d0"] <= half and m["d1"] >= -half and ov_s0 < ov_s1
        if crosses_strip and m["y1"] > RIDE_CLEAR and m["y0"] < HEADROOM and why is None:
            on_road.append({**m, "metres": round(ov_s1 - ov_s0, 1)})
        if crosses_strip and m["y0"] <= EYE <= m["y1"] and why is None:
            eye_inside.append((ov_s0, ov_s1, m["path"], m.get("i")))
        if m["d0"] <= corridor and m["d1"] >= -corridor and ov_s0 < ov_s1 and m["y1"] - m["y0"] > 6.0 and why is None:
            corridor_hits.append(m)
        if m["y1"] - m["y0"] >= 12.0:
            cs, cd = (m["s0"] + m["s1"]) / 2, (m["d0"] + m["d1"]) / 2
            nearest_s = min(max(cs, s_start), s_end)
            horizon.append({"path": m["path"], "i": m.get("i"), "height": round(m["y1"] - m["y0"], 1),
                            "from_road_m": round(math.hypot(cs - nearest_s, cd), 0), "at_s": round(nearest_s, 0),
                            "side": "right" if cd > 0 else "left"})
    eye_spans = merge([(a, b) for a, b, _, _ in eye_inside])
    buried = []
    for s, d, h in data.get("terrain", []):
        if abs(d) <= half and s_start <= s <= s_end and h > BURY:
            buried.append((s - 1.0, s + 1.0))
    buried = merge(buried)
    ride_buried = 0.0
    ride = data.get("ride", [])
    for i in range(1, len(ride)):
        q = ride[i]
        if len(q) > 2 and q[2] > -999 and q[2] - (q[3] if len(q) > 3 else 0.0) > BURY:
            ride_buried += math.hypot(q[0] - ride[i - 1][0], q[1] - ride[i - 1][1])
    lod = []
    for n in data.get("lod", []):
        dist = abs(n["d"]) if s_start <= n["s"] <= s_end else math.hypot(min(abs(n["s"] - s_start), abs(n["s"] - s_end)), n["d"])
        handover = n["begin"] if n["begin"] > 0 else n["end"]
        if dist <= LOD_SIGHT and n["fade"] == 0 and handover > 0 and ignored(n["path"]) is None:
            # actors (anything skinned) are listed but do not gate: the founder's report is the trees and the land
            lod.append({**n, "from_road_m": round(dist, 1), "handover_m": handover, "actor": "Skeleton3D" in n["path"]})
    horizon.sort(key=lambda h: (-h["height"], h["from_road_m"]))
    return {
        "route": route,
        "on_road": sorted(on_road, key=lambda m: m["s0"]),
        "eye_inside_m": round(sum(b - a for a, b in eye_spans), 1),
        "eye_inside_spans": [(round(a), round(b)) for a, b in eye_spans],
        "eye_inside_meshes": sorted({p for _, _, p, _ in eye_inside}),
        "corridor": corridor_hits,
        "buried_m": round(sum(b - a for a, b in buried), 1),
        "buried_spans": [(round(a), round(b)) for a, b in buried],
        "lod_unfaded": lod,
        "ride_buried_m": round(ride_buried, 1),
        "horizon": horizon[:12],
    }


def draw(road: dict, data: dict, rep: dict, png: Path) -> None:
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        print("  (Pillow missing: no top-down PNG)")
        return
    W, H = 1000, 1100
    s_min, s_max, d_lim = -130.0, 470.0, 280.0
    sx = H / (s_max - s_min)
    sy = W / (2 * d_lim)

    def px(s: float, d: float) -> tuple[float, float]:
        return ((d + d_lim) * sy, H - (s - s_min) * sx)

    img = Image.new("RGB", (W, H), (158, 128, 92))
    g = ImageDraw.Draw(img)
    for s, d, h in data.get("terrain", []):
        if abs(d) <= d_lim:
            v = max(0, min(255, int(120 + h * 6)))
            x, y = px(s, d)
            g.rectangle([x, y - 2 * sx, x + 2 * sy, y], fill=(70, v, 70))
    c = float(road["corridor"])
    g.rectangle([*px(road["start_s"], -c)[:1], px(road["porch_s"], -c)[1], px(road["start_s"], c)[0], px(road["start_s"], c)[1]],
                outline=(230, 210, 150))
    hits = {id(m) for m in rep["on_road"]} | {id(m) for m in rep["corridor"]}
    for m in data["meshes"]:
        if m.get("flat"):
            continue
        tall = m["y1"] - m["y0"]
        col = (min(255, 60 + int(tall * 4)), 60, min(255, 40 + int(tall * 2)))
        if id(m) in hits:
            col = (230, 20, 20)
        elif ignored(m["path"]):
            col = (90, 90, 90)
        x0, y0 = px(m["s1"], m["d0"])
        x1, y1 = px(m["s0"], m["d1"])
        if x1 < 0 or x0 > W or y1 < 0 or y0 > H:
            continue
        g.rectangle([x0, y0, x1, y1], outline=col)
    ride = data.get("ride", [])
    if len(ride) > 1:                     # the lake trail ridden before the fork (cyan), lake ground above it in green dots
        g.line([px(q[0], q[1]) for q in ride], fill=(0, 230, 255), width=2)
        for q in ride:
            if len(q) > 2 and q[2] > -999 and q[2] - (q[3] if len(q) > 3 else 0.0) > BURY:
                x, y = px(q[0], q[1])
                g.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(0, 160, 0))
    g.line([px(road["start_s"], 0), px(road["porch_s"], 0)], fill=(255, 210, 40), width=3)
    for name, s in (("claim", road["claim_s"]), ("spook", road["spook_s"]), ("gate", road["arrive_s"]), ("fork drawn", road["fork_drawn"])):
        x, y = px(s, 0)
        g.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(0, 200, 255))
        g.text((x + 8, y - 6), f"{name} s={s:.0f}", fill=(255, 255, 255))
    for a, b in rep["eye_inside_spans"]:
        g.line([px(a, 0), px(b, 0)], fill=(255, 0, 0), width=7)
    for a, b in rep["buried_spans"]:
        g.line([px(a, 1.5), px(b, 1.5)], fill=(0, 90, 0), width=5)
    g.text((10, 10), f"route={rep['route']}  ON_ROAD={len(rep['on_road'])}  EYE_INSIDE={rep['eye_inside_m']} m  "
                     f"BURIED={rep['buried_m']} m  LOD_unfaded={len(rep['lod_unfaded'])}", fill=(255, 255, 255))
    g.text((10, 26), "up = toward the grounds; yellow = road; red = in the way; grey = allowed (IGNORE); box = corridor",
           fill=(255, 255, 255))
    img.save(png)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("json")
    ap.add_argument("--out", default=".farm/f9")
    ap.add_argument("--route", default="all")
    ap.add_argument("--gate", action="store_true")
    a = ap.parse_args()
    src = json.loads(Path(a.json).read_text())
    road = src["road"]
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    fail = False
    lines = ["# F9 auction road audit", ""]
    for route, data in src["routes"].items():
        if a.route != "all" and route != a.route:
            continue
        rep = audit(road, route, data)
        live = route == LIVE_ROUTE
        draw(road, data, rep, out / f"f9_topdown_{route}.png")
        (out / f"f9_audit_{route}.json").write_text(json.dumps(rep, indent=1))
        lines += [f"## route `{route}`{' (LIVE)' if live else ' (not reachable since C7 - for the record)'}", "",
                  f"- ON_ROAD (taller than {RIDE_CLEAR} m on the strip): **{len(rep['on_road'])}**"]
        for m in rep["on_road"][:25]:
            lines.append(f"  - `{m['path']}`{'#'+str(m['i']) if m.get('i') is not None else ''} s {m['s0']:.0f}..{m['s1']:.0f} "
                         f"d {m['d0']:.1f}..{m['d1']:.1f} top {m['y1']:.1f} m")
        lines += [f"- EYE_INSIDE (mounted eye inside a mesh box): **{rep['eye_inside_m']} m** {rep['eye_inside_spans']}",
                  *[f"  - `{p}`" for p in rep["eye_inside_meshes"][:20]],
                  f"- CORRIDOR (> 6 m tall within {road['corridor']} m): **{len(rep['corridor'])}**",
                  f"- BURIED (lent terrain over the strip): **{rep['buried_m']} m** {rep['buried_spans']}",
                  f"- RIDE BEFORE THE FORK: trail under the copied lake's ground for **{rep['ride_buried_m']} m** "
                  f"(the lake trail's own centre line, {len(data.get('ride', []))} points)",
                  f"- LOD hand-overs with no fade within {LOD_SIGHT:.0f} m: **{sum(1 for n in rep['lod_unfaded'] if not n['actor'])}** "
                  f"scenery (gates) + {sum(1 for n in rep['lod_unfaded'] if n['actor'])} actors (listed in the JSON, do not gate)"]
        for n in [n for n in rep["lod_unfaded"] if not n["actor"]][:20]:
            lines.append(f"  - `{n['path']}` begin {n['begin']} end {n['end']} (margins {n['begin_margin']}/{n['end_margin']}), "
                         f"{n['from_road_m']} m from the road")
        lines += ["- HORIZON (tallest landforms in view):"]
        for h in rep["horizon"]:
            lines.append(f"  - `{h['path']}`{'#'+str(h['i']) if h.get('i') is not None else ''} {h['height']} m tall, "
                         f"{h['from_road_m']} m {h['side']} of the road at s {h['at_s']}")
        lines.append("")
        if live and (rep["on_road"] or rep["eye_inside_m"] > 0 or any(not n["actor"] for n in rep["lod_unfaded"])):
            fail = True
    (out / "F9_AUDIT.md").write_text("\n".join(lines))
    print("\n".join(lines))
    print(f"F9_AUDIT: {'FAIL' if fail else 'PASS'} (report {out / 'F9_AUDIT.md'})")
    return 1 if (a.gate and fail) else 0


if __name__ == "__main__":
    sys.exit(main())
