"""THE BATHHOUSE (Bldg_B) AND THE ASSAY OFFICE'S COUNTER (Bldg_C), IN CAD.

    TOWN_CAD_OUT=<dir> freecadcmd tools/ep2_cad/bath_assay_cad.py
    blender -b --factory-startup -P tools/ep2_blender/build_town_interior_kit.py -- --cad <dir> --prefix Shp_ \
        --out src/episode2/extras/town/shops_kit.glb

Game frame, y up, metres; every piece's front faces +z and stands on its own origin (base centre) unless said otherwise.
  bath_tub      roll-top copper tub on claw feet, long axis x, full of water and suds, its tap post at +x
  bath_bays     the brass curtain rails round the three tubs, their wall plates, brackets and posts, and the heavy curtains between the bays;
                origin = the rail's corner at the street end, x towards the wall, the row runs along -z
  bath_drape    the curtain across one bay, drawn shut (2.55 m along -z from its origin); the game gathers it along its rail
  bath_boiler   copper water boiler on a firebox, its flue and the hot pipe leaving at +x
  wash_bench    2.4 m bench with three basins, jugs and mirrors (stands against a wall at its back)
  towel_shelf   shelves of folded and rolled towels
  bath_counter  the attendant's counter with towels, soap and the bell
  duckboard     slatted board by a tub
  towel_line    two posts, a line and four towels (outdoors)
  porch_tub     a wooden wash tub with its scrubbing board
  assay_counter wall to wall (5.7 m): counter, brass teller's cage with a wide middle opening, the staff gate shut and padlocked
  assay_gold    a tray of poured bars and nuggets
  frame         a gilt picture frame, opening 16:9, 1.6 m wide, centred on its origin
"""
import json
import math
import os
import sys

import FreeCAD  # noqa: F401
import Mesh
import MeshPart

os.environ["TOWN_CAD_ONLY"] = "-"                      # the helpers only, none of the town kit's own pieces
sys.path.insert(0, os.path.join(os.getcwd(), "tools", "ep2_cad"))
from town_interior_cad import (OUT, O, X, Y, Z, GROUPS, add, arc_tube, box, chamfer, cyl, cyl_between, deflection, fillet, hrand, moved,  # noqa: E402
                               ogee_run, prism_xy, raised_panel, revolve, sphere, turned, v)
import Part  # noqa: E402


def towel(P, at, w=0.34, d=0.24, h=0.055, mat="Towel"):
    add(P, mat, chamfer(box((w, h, d), (at[0], at[1] + h / 2, at[2])), 0.014), 2)


def rolled(P, at, r=0.05, L=0.34, mat="Towel"):
    add(P, mat, cyl(r, L, (at[0], at[1] + r, at[2]), "x"), 2)


def bath_tub():
    P = "bath_tub"
    a, b = 0.80, 0.37                                  # half length and half width at the rim
    def oval(k, y):
        w = Part.Wire([Part.Ellipse(v(0, y, 0), a * k, b * (k * 0.8 + 0.2 * k * k)).toShape()])
        w.rotate(v(0, y, 0), X, 90)
        return w
    outer = Part.makeLoft([oval(k, y) for k, y in ((0.70, 0.13), (0.86, 0.22), (0.95, 0.40), (1.0, 0.62))], True)
    inner = Part.makeLoft([oval(k, y) for k, y in ((0.64, 0.17), (0.81, 0.25), (0.91, 0.41), (0.965, 0.63))], True)
    add(P, "Copper", outer.cut(inner), 0)
    n = 26
    pts = [v(a * math.cos(t), 0.62, b * math.sin(t)) for t in [2 * math.pi * i / n for i in range(n)]]
    for i in range(n):                                 # the rolled rim
        add(P, "Copper", cyl_between(pts[i], pts[(i + 1) % n], 0.026), 2)
    add(P, "BathWater", Part.makeLoft([oval(0.90, 0.40), oval(0.935, 0.50)], True))
    for i in range(26):                                # suds
        t, r = 2 * math.pi * hrand(i, 1), 0.74 * math.sqrt(hrand(i, 2))
        add(P, "Foam", sphere(0.045 + 0.05 * hrand(i, 3), (a * r * math.cos(t), 0.495, b * r * math.sin(t))), 2)
    for sx in (-1, 1):
        for sz in (-1, 1):
            f = v(sx * 0.50, 0, sz * 0.20)
            add(P, "Iron", turned([(0.0, 0.0), (0.0, 0.045), (0.03, 0.045), (0.07, 0.022), (0.13, 0.030), (0.19, 0.040), (0.19, 0.0)], f), 2)
    add(P, "Brass", cyl(0.018, 0.92, (0.93, 0.46, 0.0)))
    add(P, "Brass", arc_tube((0.86, 0.90, 0), (1, 0, 0), (0, 1, 0), 0.07, 0.016, 180))
    add(P, "Brass", cyl(0.016, 0.07, (0.79, 0.865, 0)))
    for sz in (-1, 1):
        add(P, "Brass", cyl(0.010, 0.10, (0.93, 0.80, sz * 0.05), "z"), 2)
        add(P, "Porcelain", sphere(0.022, (0.93, 0.80, sz * 0.105)), 2)


RAIL_Y, HEM_Y, BAY_DEEP = 2.44, 0.11, 2.20            # rail height, hem above the floor, rail to wall
BAY_ENDS = (0.0, -2.71, -5.21, -8.36)                 # the lines between the bays, from the street end


def drape(P, run, at, along):
    """A pleated cloth `run` m long from `at`, hung from rings on the rail; `along` is "x" or "-z"."""
    n = int(round(run / 0.17)) * 6
    mid = [(run * i / n, 0.040 * math.sin(math.pi * i / 3.0) + 0.006 * math.sin(i * 1.7)) for i in range(n + 1)]

    def put(u, w, y):
        return v(at[0] + u, y, at[1] + w) if along == "x" else v(at[0] + w, y, at[1] - u)
    for mat, lo, hi, half in (("RedCloth", HEM_Y + 0.075, RAIL_Y - 0.055, 0.006), ("GoldCloth", HEM_Y, HEM_Y + 0.075, 0.008)):
        ring = [put(u, w + half, lo) for u, w in mid] + [put(u, w - half, lo) for u, w in reversed(mid)]
        add(P, mat, Part.Face(Part.makePolygon(ring + [ring[0]])).extrude(v(0, hi - lo, 0)))
    for k in range(int(round(run / 0.17)) + 1):
        c = put(min(max(k * 0.17, 0.02), run - 0.02), 0.0, RAIL_Y - 0.018)
        add(P, "Brass", cyl(0.034, 0.007, (c.x, c.y, c.z), "x" if along == "x" else "z"), 2)           # the rings


def bath_bays():
    P = "bath_bays"
    add(P, "Brass", cyl_between((0, RAIL_Y, 0.06), (0, RAIL_Y, BAY_ENDS[-1] - 0.06), 0.014))
    for z in BAY_ENDS:
        add(P, "Brass", cyl_between((0, RAIL_Y, z), (BAY_DEEP, RAIL_Y, z), 0.014))
        add(P, "Brass", cyl(0.045, 0.014, (BAY_DEEP - 0.007, RAIL_Y, z), "x"))              # the plate on the wall
        add(P, "Iron", cyl_between((BAY_DEEP - 0.01, RAIL_Y - 0.20, z), (BAY_DEEP - 0.20, RAIL_Y - 0.012, z), 0.008), 2)
        add(P, "DarkWood", chamfer(box((0.06, RAIL_Y + 0.03, 0.06), (0, (RAIL_Y + 0.03) / 2, z)), 0.008))   # the post under the corner
        add(P, "Brass", cyl(0.055, 0.016, (0, 0.008, z)))
        add(P, "Brass", sphere(0.036, (0, RAIL_Y + 0.055, z)), 2)
        drape(P, BAY_DEEP - 0.05, (0.025, z), "x")


def bath_drape():
    drape("bath_drape", 2.55, (0.0, 0.0), "-z")


def bath_boiler():
    P = "bath_boiler"
    add(P, "Brick", box((0.95, 0.50, 0.85), (0, 0.25, 0)))
    add(P, "Iron", chamfer(box((0.36, 0.28, 0.03), (0, 0.26, 0.44)), 0.008))
    add(P, "Glow", box((0.22, 0.05, 0.012), (0, 0.18, 0.457)))
    add(P, "Brass", cyl(0.012, 0.06, (0.13, 0.28, 0.47), "z"), 2)
    add(P, "Copper", revolve([(0.50, 0.0), (0.50, 0.36), (1.62, 0.36), (1.74, 0.30), (1.82, 0.16), (1.84, 0.0)], "y"), 0)
    for y in (0.62, 1.05, 1.50):
        add(P, "Brass", revolve([(y, 0.355), (y, 0.375), (y + 0.045, 0.375), (y + 0.045, 0.355)], "y"))
    for i in range(14):
        t = 2 * math.pi * i / 14
        add(P, "Brass", sphere(0.012, (0.375 * math.cos(t), 1.072, 0.375 * math.sin(t))), 2)
    add(P, "Brass", cyl(0.085, 0.035, (0, 1.30, 0.37), "z"))              # the gauge
    add(P, "Porcelain", cyl(0.072, 0.006, (0, 1.30, 0.390), "z"))
    needle = box((0.008, 0.055, 0.004), (0, 1.322, 0.395))
    needle.rotate(v(0, 1.30, 0.395), Z, -38)
    add(P, "Ebony", needle, 2)
    add(P, "Iron", cyl(0.10, 5.2, (0, 4.40, -0.12)))                      # the flue, up through the ceiling
    add(P, "Copper", cyl_between((0.30, 1.55, 0), (0.62, 1.55, 0), 0.03))
    add(P, "Copper", arc_tube((0.62, 1.65, 0), (0, -1, 0), (1, 0, 0), 0.10, 0.03, 90))
    add(P, "Copper", cyl_between((0.72, 1.65, 0), (0.72, 2.50, 0), 0.03))
    add(P, "Brass", cyl(0.045, 0.05, (0.72, 2.05, 0)), 2)


def wash_bench():
    P = "wash_bench"
    L = 2.4
    add(P, "GunWood", fillet(box((L, 0.05, 0.52), (0, 0.80, 0)), 0.012))
    for x in (-1.12, 0.0, 1.12):
        for z in (-0.20, 0.20):
            add(P, "DarkWood", box((0.07, 0.78, 0.07), (x, 0.39, z)))
    add(P, "DarkWood", box((L - 0.1, 0.03, 0.40), (0, 0.22, 0)))
    add(P, "DarkWood", box((L, 0.09, 0.03), (0, 0.73, 0.22)))
    add(P, "DarkWood", box((L, 0.10, 0.03), (0, 0.875, -0.245)))
    for i, x in enumerate((-0.80, 0.0, 0.80)):
        add(P, "Porcelain", revolve([(0.825, 0.0), (0.825, 0.10), (0.85, 0.12), (0.93, 0.19), (0.945, 0.205), (0.95, 0.20), (0.935, 0.185),
                                     (0.86, 0.11), (0.845, 0.0)], "y", (x, 0, 0.03)))
        add(P, "BathWater", cyl(0.165, 0.004, (x, 0.905, 0.03)))
        jug = revolve([(0.825, 0.0), (0.825, 0.055), (0.90, 0.085), (0.99, 0.070), (1.05, 0.042), (1.09, 0.058), (1.09, 0.050), (1.05, 0.034), (1.0, 0.0)], "y",
                      (x + 0.29, 0, -0.10))
        add(P, "Porcelain", jug)
        add(P, "Porcelain", arc_tube((x + 0.35, 0.98, -0.10), (0, 1, 0), (1, 0, 0), 0.055, 0.009, 180), 2)
        add(P, "GunWood", box((0.46, 0.66, 0.03), (x, 1.52, -0.25)))
        add(P, "Mirror", box((0.38, 0.58, 0.006), (x, 1.52, -0.233)))
        add(P, "Brass", sphere(0.022, (x, 1.865, -0.24)), 2)
        towel(P, (x - 0.30, 0.825, 0.05), 0.16, 0.24, 0.04)
        add(P, "Ivory", fillet(box((0.08, 0.03, 0.05), (x + 0.10, 0.84, 0.215)), 0.012), 2)


def towel_shelf():
    P = "towel_shelf"
    for sx in (-1, 1):
        add(P, "DarkWood", box((0.04, 1.90, 0.36), (sx * 0.88, 0.95, 0)))
    for y in (0.12, 0.55, 0.98, 1.41, 1.84):
        add(P, "DarkWood", box((1.76, 0.03, 0.36), (0, y, 0)))
    add(P, "DarkWood", box((1.76, 1.86, 0.015), (0, 0.95, -0.175)))
    for r, y in enumerate((0.135, 0.565, 0.995, 1.425)):
        for c in range(4):
            x = -0.63 + c * 0.42
            m = ["Towel", "Porcelain", "Cloth"][(r * 2 + c) % 3] if (r + c) % 3 == 0 else "Towel"
            if (r + c) % 2:
                for k in range(4):
                    towel(P, (x, y + k * 0.058, 0.02), 0.33, 0.26, 0.055, m)
            else:
                for k in range(3):
                    rolled(P, (x, y, -0.09 + k * 0.105), 0.05, 0.34, m)
                for k in range(2):
                    rolled(P, (x, y + 0.088, -0.038 + k * 0.105), 0.05, 0.34, m)


def bath_counter():
    P = "bath_counter"
    L, D, H = 2.4, 0.62, 1.02
    zf = D / 2 - 0.03
    add(P, "DarkWood", box((L, H, D - 0.03), (0, H / 2, -0.015)))
    for i in range(3):
        raised_panel(P, "GunWood", 0.66, 0.62, (-0.78 + i * 0.78, 0.54, zf + 0.012), 0.022, 0.014)
    ogee_run(P, "DarkWood", -L / 2, L / 2, 0.0, zf + 0.012, 0.12, 0.035)
    add(P, "GunWood", fillet(box((L + 0.16, 0.06, 0.76), (0, 1.05, 0)), 0.018))
    for k in range(5):
        towel(P, (-0.78, 1.08 + k * 0.058, -0.05), 0.36, 0.28, 0.055)
    for k in range(3):
        rolled(P, (-0.30, 1.08, -0.16 + 0.105 * k), 0.05, 0.32)
    for k in range(2):
        rolled(P, (-0.30, 1.168, -0.108 + 0.105 * k), 0.05, 0.32)
    for k in range(6):
        add(P, "Ivory", fillet(box((0.10, 0.04, 0.06), (0.30 + 0.12 * (k % 3), 1.10 + 0.042 * (k // 3), -0.10)), 0.012), 2)
    add(P, "Brass", revolve([(0.0, 0.0), (0.0, 0.045), (0.02, 0.040), (0.036, 0.018), (0.045, 0.0)], "y", (0.80, 1.08, 0.14)))
    add(P, "ClearGlass", revolve([(0.0, 0.0), (0.0, 0.055), (0.16, 0.055), (0.20, 0.03), (0.24, 0.03), (0.24, 0.0)], "y", (0.90, 1.08, -0.16)), 2)


def duckboard():
    P = "duckboard"
    for z in (-0.18, 0.18):
        add(P, "DarkWood", box((0.90, 0.03, 0.05), (0, 0.015, z)))
    for i in range(9):
        add(P, "Straw", box((0.075, 0.018, 0.48), (-0.40 + i * 0.10, 0.039, 0)))


def towel_line():
    P = "towel_line"
    for sx in (-1, 1):
        add(P, "DarkWood", cyl(0.035, 1.95, (sx * 1.15, 0.975, 0)))
        add(P, "DarkWood", box((0.06, 0.05, 0.34), (sx * 1.15, 1.86, 0)))
    add(P, "Burlap", cyl(0.007, 2.3, (0, 1.88, 0), "x"), 2)
    for i, (x, h, m) in enumerate(((-0.80, 0.92, "Towel"), (-0.27, 0.78, "Porcelain"), (0.27, 0.95, "Towel"), (0.80, 0.80, "RedCloth"))):
        for s in (-1, 1):
            t = box((0.42, h * (1.0 if s > 0 else 0.7), 0.006), (x, 1.885 - h * (0.5 if s > 0 else 0.35), s * 0.014))
            t.rotate(v(x, 1.885, 0), X, -s * 2.0)
            add(P, m, t)
        add(P, "Straw", box((0.015, 0.07, 0.03), (x - 0.17, 1.885, 0)), 2)
        add(P, "Straw", box((0.015, 0.07, 0.03), (x + 0.17, 1.885, 0)), 2)


def porch_tub():
    P = "porch_tub"
    add(P, "GunWood", revolve([(0.0, 0.0), (0.0, 0.30), (0.42, 0.36), (0.42, 0.335), (0.05, 0.28), (0.05, 0.0)], "y"))
    for y, r in ((0.08, 0.314), (0.32, 0.349)):
        add(P, "Iron", revolve([(y, r - 0.006), (y, r + 0.006), (y + 0.035, r + 0.011), (y + 0.035, r)], "y"))
    add(P, "BathWater", cyl(0.32, 0.01, (0, 0.34, 0)))
    for i in range(12):
        t, r = 2 * math.pi * hrand(i, 5), 0.26 * math.sqrt(hrand(i, 6))
        add(P, "Foam", sphere(0.04 + 0.03 * hrand(i, 7), (r * math.cos(t), 0.345, r * math.sin(t))), 2)
    board = [("GunWood", box((0.34, 0.62, 0.022), (0, 0.40, 0)))] + [("Tin", cyl(0.010, 0.28, (0, 0.28 + 0.035 * i, 0.012), "x")) for i in range(9)]
    for m, s in board:
        s.rotate(v(0, 0.1, 0), X, -24)
        add(P, m, moved(s, (0.02, 0.0, 0.05)), 2)


def assay_counter():
    P = "assay_counter"
    L, D, H = 5.70, 0.72, 1.06
    zf = D / 2 - 0.03
    gate0, gate1 = 1.98, 2.78                           # the staff gate's bay
    add(P, "DarkWood", box((gate0 + L / 2, H - 0.02, D - 0.03), ((gate0 - L / 2) / 2, H / 2, -0.015)))
    add(P, "DarkWood", box((L / 2 - gate1, H - 0.02, D - 0.03), ((gate1 + L / 2) / 2, H / 2, -0.015)))
    for i in range(6):
        raised_panel(P, "GunWood", 0.64, 0.66, (-2.44 + i * 0.79, 0.56, zf + 0.012), 0.024, 0.016)
    ogee_run(P, "DarkWood", -L / 2, gate0, 0.0, zf + 0.012, 0.14, 0.04)
    ogee_run(P, "DarkWood", -L / 2, gate0, 0.955, zf + 0.012, 0.07, 0.05, flip=True)
    add(P, "GunWood", fillet(box((gate0 + L / 2, 0.065, 0.86), ((gate0 - L / 2) / 2, H + 0.02, 0)), 0.02))
    # the gate: a barred door from floor to cage top, shut, a hasp and a brass padlock on it
    gx, gw = (gate0 + gate1) / 2, gate1 - gate0
    for x in (gate0 + 0.03, gate1 - 0.03):
        add(P, "Iron", box((0.05, 2.36, 0.05), (x, 1.18, 0.24)))
    for y in (0.10, 1.10, 2.33):
        add(P, "Iron", box((gw, 0.06, 0.045), (gx, y, 0.24)))
    add(P, "DarkWood", box((gw - 0.10, 0.94, 0.03), (gx, 0.60, 0.24)))
    raised_panel(P, "GunWood", gw - 0.24, 0.74, (gx, 0.60, 0.255), 0.022, 0.016)
    for i in range(6):
        add(P, "Iron", cyl(0.011, 1.22, (gate0 + 0.13 + i * (gw - 0.26) / 5, 1.71, 0.24)), 2)
    add(P, "Iron", box((0.16, 0.05, 0.02), (gate0 + 0.05, 1.23, 0.28)))
    add(P, "Brass", fillet(box((0.085, 0.10, 0.035), (gate0 + 0.05, 1.13, 0.30)), 0.010))
    add(P, "Iron", arc_tube((gate0 + 0.05, 1.18, 0.30), (1, 0, 0), (0, 1, 0), 0.026, 0.007, 180), 2)
    # the cage: brass bars each side of a wide opening he does business through, an arched rail over it
    o0, o1 = -1.25, 1.10
    for a, b in ((-L / 2 + 0.03, o0), (o1, gate0)):
        n = max(2, int(round((b - a) / 0.105)))
        for i in range(n + 1):
            add(P, "Brass", cyl(0.0085, 1.02, (a + (b - a) * i / n, 1.60, 0.24)), 2)
        for y in (1.115, 1.62, 2.11):
            add(P, "Brass", box((b - a, 0.028, 0.022), ((a + b) / 2, y, 0.24)))
        for x in (a, b):
            add(P, "Brass", turned([(1.09, 0.0), (1.09, 0.036), (1.14, 0.030), (1.17, 0.020), (2.10, 0.020), (2.13, 0.034), (2.17, 0.022), (2.23, 0.030),
                                    (2.27, 0.0)], v(x, 0, 0.24)))
    n, rise, xm, hw = 18, 0.42, (o0 + o1) / 2, (o1 - o0) / 2
    arch = [v(xm - hw * math.cos(math.pi * i / n), 2.13 + rise * math.sin(math.pi * i / n), 0.24) for i in range(n + 1)]
    for i in range(n):
        add(P, "Brass", cyl_between(arch[i], arch[i + 1], 0.017), 2)
    # the balance on its box, weights, the ledger, the touchstone and samples
    T = H + 0.052
    bx = 1.52
    add(P, "GunWood", chamfer(box((0.52, 0.09, 0.26), (bx, T + 0.045, -0.12)), 0.010))
    add(P, "Brass", turned([(0.09, 0.0), (0.09, 0.05), (0.11, 0.045), (0.14, 0.014), (0.46, 0.011), (0.50, 0.018), (0.52, 0.0)], v(bx, T, -0.12)))
    beam = cyl(0.007, 0.44, (0, 0, 0), "x")
    beam.rotate(O, Z, 4)
    add(P, "Brass", moved(beam, (bx, T + 0.46, -0.12)), 2)
    for s in (-1, 1):
        px, py = bx + s * 0.215, T + 0.46 + s * 0.015
        for t in (0, 120, 240):
            add(P, "Brass", cyl_between((px, py, -0.12), (px + 0.06 * math.cos(math.radians(t)), py - 0.25, -0.12 + 0.06 * math.sin(math.radians(t))), 0.0018), 2)
        add(P, "Brass", revolve([(0.0, 0.0), (0.0, 0.05), (0.014, 0.072), (0.017, 0.072), (0.006, 0.05), (0.006, 0.0)], "y", (px, py - 0.262, -0.12)))
    add(P, "Gold", fillet(box((0.045, 0.025, 0.03), (bx - 0.215, T + 0.205, -0.12)), 0.008), 2)
    for k in range(5):
        add(P, "Brass", cyl(0.012 + 0.004 * k, 0.03 + 0.006 * k, (bx - 0.18 + 0.075 * k, T + 0.015 + 0.003 * k, 0.12)), 2)
    add(P, "Leather", box((0.46, 0.03, 0.33), (-1.75, T + 0.015, 0.02)))
    add(P, "Paper", box((0.43, 0.02, 0.30), (-1.75, T + 0.036, 0.02)))
    for k in range(7):
        x, z = -2.45 + 0.11 * (k % 4), -0.18 + 0.12 * (k // 4)
        add(P, "Ore", sphere(0.030 + 0.014 * hrand(k, 1), (x, T + 0.022, z)), 2)
        add(P, "Gold", sphere(0.012, (x + 0.016, T + 0.045, z + 0.014)), 2)


def assay_gold():
    P = "assay_gold"
    add(P, "DarkWood", fillet(box((0.62, 0.025, 0.34), (0, 0.0125, 0)), 0.008))
    def bar(x, y, z, deg=0.0):
        w = [Part.makePolygon([v(sx * a, yy, sz * b) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]) for a, b, yy in ((0.085, 0.034, 0), (0.072, 0.024, 0.036))]
        s = Part.makeLoft(w, True)
        s.rotate(O, Y, deg)
        add(P, "Gold", moved(s, (x, y, z)))
    for i in range(3):
        for k in range(3):
            bar(-0.19 + 0.18 * i, 0.025, -0.09 + 0.085 * k)
    for i in range(2):
        for k in range(2):
            bar(-0.10 + 0.18 * i, 0.062, -0.05 + 0.085 * k)
    bar(-0.01, 0.099, -0.01, 12)
    for k in range(7):
        add(P, "Gold", sphere(0.014 + 0.010 * hrand(k, 4), (0.24 + 0.05 * hrand(k, 8), 0.035, -0.12 + 0.04 * k)), 2)


def frame():
    P = "frame"
    w, h, t = 1.6, 0.9, 0.085
    for sy in (-1, 1):
        add(P, "Gold", chamfer(box((w + 2 * t, t, 0.045), (0, sy * (h + t) / 2, 0.0225)), 0.014))
    for sx in (-1, 1):
        add(P, "Gold", chamfer(box((t, h, 0.045), (sx * (w + t) / 2, 0, 0.0225)), 0.014))
        for sy in (-1, 1):
            add(P, "Gold", revolve([(0.0, 0.0), (0.0, 0.062), (0.018, 0.055), (0.030, 0.0)], "z", (sx * (w + t) / 2, sy * (h + t) / 2, 0.042)), 2)
    add(P, "DarkWood", box((w + 0.02, h + 0.02, 0.010), (0, 0, 0.005)))


failed = {}
for fn in (bath_tub, bath_bays, bath_drape, bath_boiler, wash_bench, towel_shelf, bath_counter, duckboard, towel_line, porch_tub, assay_counter, assay_gold, frame):
    try:
        fn()
    except Exception as ex:
        failed[fn.__name__] = repr(ex)
tris = {}
for (piece, mat), shapes in sorted(GROUPS.items()):
    mesh = Mesh.Mesh()
    for shp, lod in shapes:
        lin, ang = deflection(max(shp.BoundBox.DiagonalLength, 1e-4), lod)
        mesh.addMesh(MeshPart.meshFromShape(Shape=shp, LinearDeflection=lin, AngularDeflection=ang, Relative=False))
    mesh.write(os.path.join(OUT, "%s__%s.obj" % (piece, mat)))
    tris[piece] = tris.get(piece, 0) + mesh.CountFacets
print("@@" + json.dumps({"ok": not failed, "tris": tris, "failed": failed}))
