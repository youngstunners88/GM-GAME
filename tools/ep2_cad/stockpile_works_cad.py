"""THE STOCKPILE'S WORKINGS, IN CAD (New Fixes C4, founder 2026-11-29, image10: "The Stockpile needs serious work").

Run with FreeCAD's headless interpreter (FreeCAD 1.1.4: `freecadcmd` on PATH):

    STOCKPILE_CAD_OUT=<out_dir> freecadcmd tools/ep2_cad/stockpile_works_cad.py

Image10 showed one shed alone in the sand with a few props. A working gold-rush stockpile is a yard of machinery: a timber HEADFRAME over
the shaft with its sheave wheel, an elevated ORE BIN that empties through a CHUTE into carts, CARTS on RAILS between them, a SLUICE on
trestles, a LEAN-TO for tools, a rail FENCE round the works. This builds those hard-surface pieces as a KIT (repeated pieces - rail
lengths, fence panels, carts - are instanced by the game, not baked); tools/ep2_blender/build_stockpile_works.py adds the graded piles
and writes src/episode2/extras/stockpile/stockpile_works.glb.

Frame (each piece's own, the GAME's axes): y up, origin on the ground at the piece's footprint centre unless noted, +z the piece's
"front" (the chute's mouth, the sluice's tail, the lean-to's open side). Materials are the town's names so the game dresses them with
textures already in the pack: SP_Wood (timber), Planks (boards), Iron, Roof (tin), Dark (the shaft's mouth).
"""
import json
import math
import os

import FreeCAD  # noqa: F401  (freecadcmd)
import Mesh
import MeshPart
import Part
from FreeCAD import Vector

OUT = os.environ.get("STOCKPILE_CAD_OUT", os.path.abspath("stockpile_cad_out"))
os.makedirs(OUT, exist_ok=True)
GROUPS = {}


def add(piece, mat, shape):
    GROUPS.setdefault((piece, mat), []).append(shape)


def box(sx, sy, sz, cx, cy, cz):
    return Part.makeBox(sx, sy, sz, Vector(cx - sx / 2, cy - sy / 2, cz - sz / 2))


def beam(a, b, w, h):
    a, b = Vector(*a), Vector(*b)
    d = b - a
    s = Part.makeBox(w, h, d.Length, Vector(-w / 2, -h / 2, 0))
    z = Vector(0, 0, 1)
    ax = z.cross(d)
    if ax.Length > 1e-6:
        s.rotate(Vector(0, 0, 0), ax, math.degrees(z.getAngle(d)))
    elif d.z < 0:
        s.rotate(Vector(0, 0, 0), Vector(1, 0, 0), 180)
    s.translate(a)
    return s


def cyl(r, L, c, axis):
    ax = Vector(*axis)
    base = Vector(*c) - ax * (L / 2)
    return Part.makeCylinder(r, L, base, ax, 360)


def ring(r_out, r_in, L, c, axis):
    return cyl(r_out, L, c, axis).cut(cyl(r_in, L * 1.2, c, axis))


def headframe():
    """A 7.5 m two-post timber headframe over a 2 m shaft collar: legs battered in, back braces, cap, the sheave wheel at the top,
    a collar of squared timbers round a dark shaft mouth, a ladder up one leg."""
    P = "headframe"
    H = 7.5
    for sx in (-1, 1):
        add(P, "SP_Wood", beam((sx * 1.5, 0, 0.9), (sx * 0.75, H, 0.0), 0.24, 0.24))          # front legs, battered in
        add(P, "SP_Wood", beam((sx * 1.5, 0, -0.9), (sx * 0.75, H, 0.0), 0.24, 0.24))         # rear legs
        add(P, "SP_Wood", beam((sx * 1.2, 0, -4.2), (sx * 0.75, H - 1.2, -0.1), 0.22, 0.22))  # back braces (they take the rope's pull)
        for y in (2.4, 4.8):                                                                # girts round each leg pair
            k = y / H
            x = sx * (1.5 - 0.75 * k)
            add(P, "SP_Wood", box(0.14, 0.16, 1.8 * (1 - k) + 0.2, x, y, 0.0))
    for y in (2.4, 4.8):
        k = y / H
        add(P, "SP_Wood", box(2 * (1.5 - 0.75 * k) + 0.2, 0.16, 0.14, 0.0, y, 0.9 * (1 - k)))
        add(P, "SP_Wood", box(2 * (1.5 - 0.75 * k) + 0.2, 0.16, 0.14, 0.0, y, -0.9 * (1 - k)))
    add(P, "SP_Wood", box(2.0, 0.28, 0.6, 0.0, H + 0.14, 0.0))                                # the cap
    add(P, "Iron", ring(0.85, 0.72, 0.08, (0.0, H + 0.95, 0.0), (1, 0, 0)))                   # the sheave wheel (on edge, turning about x)
    for i in range(6):
        a = math.radians(30 * i)
        add(P, "Iron", beam((0.0, H + 0.95 - 0.74 * math.cos(a), -0.74 * math.sin(a)),
                            (0.0, H + 0.95 + 0.74 * math.cos(a), 0.74 * math.sin(a)), 0.03, 0.05))
    add(P, "Iron", cyl(0.1, 0.5, (0.0, H + 0.95, 0.0), (1, 0, 0)))                            # the hub on its axle
    for sx in (-1, 1):
        add(P, "SP_Wood", box(0.2, 0.7, 0.3, sx * 0.3, H + 0.55, 0.0))                       # the bearing blocks
    add(P, "Iron", beam((0.0, H + 0.15, -0.8), (0.0, 0.6, -4.0), 0.025, 0.025))             # the rope down the back to the hoist
    add(P, "Iron", beam((0.0, H + 0.15, 0.85), (0.0, 0.9, 0.85), 0.025, 0.025))             # ...and down the shaft
    # the shaft collar: squared timbers in a frame round the dark mouth
    for sx in (-1, 1):
        add(P, "SP_Wood", box(0.3, 0.3, 2.6, sx * 1.15, 0.15, 0.0))
        add(P, "SP_Wood", box(2.6, 0.3, 0.3, 0.0, 0.15, sx * 1.15))
    add(P, "Dark", box(2.0, 0.04, 2.0, 0.0, 0.02, 0.0))
    # a ladder up the front left leg
    for i in range(14):
        y = 0.4 + i * 0.45
        k = y / H
        add(P, "SP_Wood", box(0.5, 0.05, 0.05, -(1.5 - 0.75 * k) + 0.32, y, 0.9 * (1 - k) + 0.1))
    # the hoist: a drum on a timber frame behind it
    add(P, "SP_Wood", box(1.8, 0.2, 1.2, 0.0, 0.1, -4.4))
    for sx in (-1, 1):
        add(P, "SP_Wood", box(0.16, 1.2, 0.16, sx * 0.75, 0.7, -4.4))
    add(P, "Iron", cyl(0.32, 1.2, (0.0, 1.15, -4.4), (1, 0, 0)))
    add(P, "Iron", beam((0.75, 1.15, -4.4), (1.05, 1.5, -4.4), 0.05, 0.05))                 # the crank


def orebin():
    """An elevated ore bin on six posts (its floor 2.6 m up) with a sloped chute out of the front and a gate on its mouth."""
    P = "orebin"
    for sx in (-1, 1):
        for sz in (-1, 0, 1):
            add(P, "SP_Wood", box(0.22, 2.6, 0.22, sx * 1.2, 1.3, sz * 1.1))
        add(P, "SP_Wood", beam((sx * 1.2, 0.2, -1.1), (sx * 1.2, 2.4, 1.1), 0.1, 0.14))       # cross bracing each side
    add(P, "SP_Wood", box(2.8, 0.2, 2.8, 0.0, 2.7, 0.0))                                        # floor
    for sx in (-1, 1):
        add(P, "Planks", box(0.08, 1.6, 2.8, sx * 1.36, 3.6, 0.0))                              # walls
        add(P, "Planks", box(2.8, 1.6, 0.08, 0.0, 3.6, sx * 1.36))
    for sz in (-1, 1):
        add(P, "SP_Wood", box(3.0, 0.14, 0.14, 0.0, 4.4, sz * 1.4))                             # top rails
    add(P, "Iron", box(2.9, 0.05, 0.05, 0.0, 3.0, 1.42))                                        # iron straps
    add(P, "Iron", box(2.9, 0.05, 0.05, 0.0, 4.0, 1.42))
    # the chute: a sloped open trough from the bin's front wall down and out over the rails
    a, b = (0.0, 2.95, 1.4), (0.0, 1.55, 3.4)
    add(P, "Planks", beam(a, b, 0.9, 0.05))
    for sx in (-1, 1):
        add(P, "Planks", beam((sx * 0.45, a[1] + 0.18, a[2]), (sx * 0.45, b[1] + 0.18, b[2]), 0.05, 0.36))
    add(P, "Iron", box(0.9, 0.5, 0.04, 0.0, 3.2, 1.45))                                         # the gate on the chute's mouth
    add(P, "SP_Wood", beam((0.0, 0.0, 3.1), (0.0, 1.5, 3.1), 0.14, 0.14))                       # a prop under the chute's lip


def rails():
    """Ten metres of narrow-gauge track (0.6 m gauge): two iron rails on sleepers, along +z from z 0 to 10."""
    P = "rails"
    for sx in (-1, 1):
        add(P, "Iron", box(0.05, 0.08, 10.0, sx * 0.3, 0.12, 5.0))
    for i in range(17):
        add(P, "SP_Wood", box(1.0, 0.08, 0.18, 0.0, 0.04, 0.3 + i * 0.6))


def cart():
    """A side-tipping ore cart on the 0.6 m track: a tapered iron box on a timber frame, four flanged wheels."""
    P = "cart"
    body = Part.makeLoft([Part.makePolygon([Vector(-0.42, 0.42, -0.55), Vector(0.42, 0.42, -0.55), Vector(0.42, 0.42, 0.55),
                                            Vector(-0.42, 0.42, 0.55), Vector(-0.42, 0.42, -0.55)]),
                          Part.makePolygon([Vector(-0.55, 0.95, -0.65), Vector(0.55, 0.95, -0.65), Vector(0.55, 0.95, 0.65),
                                            Vector(-0.55, 0.95, 0.65), Vector(-0.55, 0.95, -0.65)])], True)
    inner = Part.makeLoft([Part.makePolygon([Vector(-0.38, 0.47, -0.51), Vector(0.38, 0.47, -0.51), Vector(0.38, 0.47, 0.51),
                                             Vector(-0.38, 0.47, 0.51), Vector(-0.38, 0.47, -0.51)]),
                           Part.makePolygon([Vector(-0.51, 1.0, -0.61), Vector(0.51, 1.0, -0.61), Vector(0.51, 1.0, 0.61),
                                             Vector(-0.51, 1.0, 0.61), Vector(-0.51, 1.0, -0.61)])], True)
    add(P, "Iron", body.cut(inner))
    add(P, "SP_Wood", box(0.7, 0.1, 1.2, 0.0, 0.37, 0.0))
    for sz in (-0.4, 0.4):
        add(P, "Iron", cyl(0.025, 0.72, (0.0, 0.2, sz), (1, 0, 0)))
        for sx in (-1, 1):
            add(P, "Iron", cyl(0.17, 0.05, (sx * 0.3, 0.2, sz), (1, 0, 0)))
            add(P, "Iron", cyl(0.2, 0.02, (sx * 0.3 + sx * -0.03, 0.2, sz), (1, 0, 0)))     # the flange, inside the rail


def sluice():
    """A 7 m sluice box falling 0.7 m from a head box at -z to its tail at +z, on four trestles, riffles across its floor."""
    P = "sluice"
    L, top, fall = 7.0, 1.5, 0.7
    a, b = (0.0, top, -L / 2), (0.0, top - fall, L / 2)
    add(P, "Planks", beam(a, b, 0.6, 0.05))
    for sx in (-1, 1):
        add(P, "Planks", beam((sx * 0.3, a[1] + 0.16, a[2]), (sx * 0.3, b[1] + 0.16, b[2]), 0.05, 0.32))
    for i in range(12):
        t = (i + 0.5) / 12
        z = -L / 2 + t * L
        y = top - fall * t + 0.05
        add(P, "SP_Wood", box(0.5, 0.05, 0.04, 0.0, y, z))                                     # riffles
    for i, t in enumerate((0.08, 0.36, 0.64, 0.92)):
        z = -L / 2 + t * L
        y = top - fall * t - 0.03
        for sx in (-1, 1):
            add(P, "SP_Wood", beam((sx * 0.55, 0.0, z), (sx * 0.32, y, z), 0.1, 0.1))           # battered trestle legs
        add(P, "SP_Wood", box(0.8, 0.1, 0.12, 0.0, y - 0.05, z))                               # cap
        add(P, "SP_Wood", beam((-0.45, 0.25, z), (0.4, y - 0.15, z), 0.05, 0.08))              # brace
    # the head box where the water comes in, a little higher
    add(P, "Planks", box(1.0, 0.7, 0.9, 0.0, top + 0.25, -L / 2 - 0.4))
    for sx in (-1, 1):
        add(P, "SP_Wood", box(0.12, top + 0.6, 0.12, sx * 0.42, (top + 0.6) / 2, -L / 2 - 0.4))


def leanto():
    """A tool lean-to: 3.6 x 2.4 m, its back wall planked, a tin roof falling to the back, open at +z, a workbench inside."""
    P = "leanto"
    W, D, hf, hb = 3.6, 2.4, 2.6, 2.0
    for sx in (-1, 1):
        add(P, "SP_Wood", box(0.16, hf, 0.16, sx * (W / 2 - 0.1), hf / 2, D / 2 - 0.1))
        add(P, "SP_Wood", box(0.16, hb, 0.16, sx * (W / 2 - 0.1), hb / 2, -D / 2 + 0.1))
        add(P, "SP_Wood", beam((sx * (W / 2 - 0.1), hf, D / 2 - 0.1), (sx * (W / 2 - 0.1), hb, -D / 2 + 0.1), 0.12, 0.16))   # rafters
        add(P, "Planks", box(0.04, hb, D - 0.2, sx * (W / 2 - 0.08), hb / 2, 0.0))             # side boards
    add(P, "Planks", box(W, hb, 0.04, 0.0, hb / 2, -D / 2 + 0.08))                              # back wall
    roof = beam((0.0, hf + 0.1, D / 2 + 0.3), (0.0, hb + 0.1, -D / 2 - 0.25), W + 0.4, 0.03)
    add(P, "Roof", roof)
    add(P, "SP_Wood", box(W - 0.4, 0.08, 0.7, 0.0, 0.85, -D / 2 + 0.5))                         # the bench top
    for sx in (-1, 1):
        add(P, "SP_Wood", box(0.08, 0.85, 0.08, sx * (W / 2 - 0.4), 0.42, -D / 2 + 0.75))
    for i in range(4):                                                                         # picks and shovels on the back wall
        x = -1.2 + i * 0.8
        add(P, "SP_Wood", beam((x, 0.9, -D / 2 + 0.14), (x + 0.1, 1.9, -D / 2 + 0.14), 0.04, 0.04))
        add(P, "Iron", box(0.2 if i % 2 else 0.5, 0.06 if i % 2 else 0.04, 0.04, x + 0.1, 1.92, -D / 2 + 0.15))


def fence():
    """One 3 m bay of post-and-rail fence along +z (z 0..3): a post at z 0, two split rails to the next bay's post."""
    P = "fence"
    add(P, "SP_Wood", box(0.14, 1.25, 0.14, 0.0, 0.62, 0.0))
    for y in (0.5, 1.05):
        add(P, "SP_Wood", beam((0.0, y, 0.0), (0.0, y - 0.03, 3.0), 0.07, 0.1))


def fence_post():
    """The post that closes a fence run."""
    add("post", "SP_Wood", box(0.14, 1.25, 0.14, 0.0, 0.62, 0.0))


headframe()
fence_post()
orebin()
rails()
cart()
sluice()
leanto()
fence()

report = {"groups": {}, "tris": 0}
for (piece, mat), shapes in sorted(GROUPS.items()):
    mesh = Mesh.Mesh()
    for shp in shapes:
        mesh.addMesh(MeshPart.meshFromShape(Shape=shp, LinearDeflection=0.01, AngularDeflection=0.6, Relative=False))
    mesh.write(os.path.join(OUT, "%s__%s.obj" % (piece, mat)))
    report["groups"]["%s/%s" % (piece, mat)] = mesh.CountFacets
    report["tris"] += mesh.CountFacets
json.dump(report, open(os.path.join(OUT, "stockpile_cad.json"), "w"), indent=1)
print("@@" + json.dumps({"ok": True, "tris": report["tris"], "groups": len(report["groups"])}))
