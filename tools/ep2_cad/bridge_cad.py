"""INFERNO'S BRIDGE, IN CAD (New Fixes C5, founder 2026-11-29: "He must drive over a bridge that crosses the river and railway and the
bridge must be on the map").

Run with FreeCAD's headless interpreter (FreeCAD 1.1.4 here: `freecadcmd` on PATH):

    BRIDGE_CAD_OUT=<out_dir> freecadcmd tools/ep2_cad/bridge_cad.py

A period timber road trestle, built as a KIT of repeatable pieces so the game instances them along the crossing (Ep2TownBridge) instead
of shipping one long mesh:
  deck    one 4 m bay: two sawn stringers, cross planks, a curb log each side, railing posts + top and mid rails
  bent_N  a trestle bent N metres tall (N = 2, 4, 7): a capped row of four posts (the outer two battered), a sill, X-bracing, iron bolts
  girder  the 8 m bay over the railway: a deep built-up timber girder each side with iron rods (no bent stands on the track)
  abut    a dressed-stone abutment where the ramp meets the ground
Each (piece, material) group is tessellated to one OBJ in <out_dir> plus <out_dir>/bridge_cad.json; tools/ep2_blender/build_bridge.py
assembles them into src/episode2/extras/town/bridge_kit.glb.

Frame (the GAME's): y up, the roadway along +z, x across it. Deck pieces: the plank top is y 0 at the bay's start z 0 .. 4. Bents: the cap's
top is y -0.5 (under the stringers), posts run DOWN from there; the game sinks a bent into the ground when it is taller than needed.
Materials are the town kit's names (Trim = timber, Planks = deck boards, Iron, Sandstone), so Ep2GoldTown's textures dress the bridge.
"""
import json
import math
import os

import FreeCAD  # noqa: F401  (freecadcmd)
import Mesh
import MeshPart
import Part
from FreeCAD import Vector

OUT = os.environ.get("BRIDGE_CAD_OUT", os.path.abspath("bridge_cad_out"))
os.makedirs(OUT, exist_ok=True)

BAY = 4.0                 # deck bay length (m)
ROAD_W = 3.8              # between the curbs
DECK_W = 4.4              # plank length (across)
RAIL_X = 2.1              # railing line
CAP_TOP = -0.5            # bent cap top, under the stringers
POSTS_X = (-1.9, -0.65, 0.65, 1.9)

GROUPS = {}


def add(piece, mat, shape):
    GROUPS.setdefault((piece, mat), []).append(shape)


def box(sx, sy, sz, cx, cy, cz):
    """An axis box of size (sx, sy, sz) centred at (cx, cy, cz)."""
    return Part.makeBox(sx, sy, sz, Vector(cx - sx / 2, cy - sy / 2, cz - sz / 2))


def beam(a, b, w, h):
    """A rectangular timber from point a to point b (w across, h deep), for braces and battered posts."""
    a, b = Vector(*a), Vector(*b)
    d = b - a
    L = d.Length
    s = Part.makeBox(w, h, L, Vector(-w / 2, -h / 2, 0))
    z = Vector(0, 0, 1)
    ax = z.cross(d)
    if ax.Length > 1e-6:
        s.rotate(Vector(0, 0, 0), ax, math.degrees(z.getAngle(d)))
    elif d.z < 0:
        s.rotate(Vector(0, 0, 0), Vector(1, 0, 0), 180)
    s.translate(a)
    return s


def bolt(x, y, z, axis="z", r=0.03, L=0.06):
    """A through-bolt with square nuts (period practice, and 12 triangles instead of a round head's 40+): a square bar along `axis`."""
    size = {"x": (L, 2 * r, 2 * r), "y": (2 * r, L, 2 * r), "z": (2 * r, 2 * r, L)}[axis]
    return box(size[0], size[1], size[2], x, y, z)


def build_deck():
    for sx in (-1, 1):
        add("deck", "Trim", box(0.28, 0.42, BAY, sx * 1.3, -0.29, BAY / 2))                  # stringers
        add("deck", "Trim", box(0.24, 0.22, BAY, sx * (ROAD_W / 2 + 0.12), 0.11, BAY / 2))  # curb log
        for zp in (0.12, BAY / 2):                                                             # railing posts (two per bay)
            add("deck", "Trim", box(0.16, 1.05, 0.16, sx * RAIL_X, 0.52, zp))
            add("deck", "Iron", bolt(sx * RAIL_X, 0.2, zp, "x", 0.025, 0.2))
        add("deck", "Trim", box(0.1, 0.12, BAY + 0.02, sx * RAIL_X, 1.0, BAY / 2))            # top rail
        add("deck", "Trim", box(0.07, 0.09, BAY + 0.02, sx * RAIL_X, 0.55, BAY / 2))          # mid rail
    n = int(BAY / 0.3)
    for i in range(n):                                                                          # cross planks, small gaps
        add("deck", "Planks", box(DECK_W, 0.07, 0.28, 0.0, -0.035, 0.15 + i * (BAY / n)))


def build_bent(H):
    piece = "bent_%d" % H
    add(piece, "Trim", box(4.6, 0.34, 0.36, 0.0, CAP_TOP - 0.17, 0.0))                       # cap
    y_top, y_bot = CAP_TOP - 0.34, CAP_TOP - 0.34 - H
    add(piece, "Trim", box(4.6 + 0.12 * H, 0.3, 0.34, 0.0, y_bot + 0.15, 0.0))                 # sill
    for px in POSTS_X:
        lean = 0.06 * H * (1 if px > 0 else -1) if abs(px) > 1 else 0.0                       # the outer posts battered
        add(piece, "Trim", beam((px, y_top, 0.0), (px + lean, y_bot + 0.3, 0.0), 0.3, 0.3))
        add(piece, "Iron", bolt(px, y_top - 0.12, 0.0, "z", 0.035, 0.42))
    # X-bracing on both faces, one panel per 3 m of height
    panels = max(1, int(math.ceil(H / 3.0)))
    for k in range(panels):
        ya = y_top - 0.2 - k * (H - 0.4) / panels
        yb = ya - (H - 0.4) / panels
        for zf in (-0.22, 0.22):
            add(piece, "Trim", beam((-2.0, ya, zf), (2.0, yb, zf), 0.08, 0.22))
            add(piece, "Trim", beam((2.0, ya, zf), (-2.0, yb, zf), 0.08, 0.22))


def build_girder():
    L = 8.0
    for sx in (-1, 1):
        add("girder", "Trim", box(0.36, 1.1, L + 0.4, sx * 1.3, -0.05 - 0.55 - 0.42, L / 2))   # built-up girder under the stringer line
        for i in range(5):
            zr = 0.8 + i * (L - 1.6) / 4
            add("girder", "Iron", bolt(sx * 1.3, -1.0, zr, "x", 0.03, 0.5))
        add("girder", "Iron", beam((sx * 1.55, -1.55, 0.3), (sx * 1.55, -1.55, L - 0.3), 0.04, 0.04))     # tie rod
    for zp in (0.0, L):
        add("girder", "Trim", box(4.6, 0.34, 0.5, 0.0, -1.7, zp))                              # bearing caps


def build_abutment():
    add("abut", "Sandstone", box(5.6, 1.4, 2.4, 0.0, -0.75, -1.2))                             # the stone block under the ramp's foot
    for sx in (-1, 1):
        add("abut", "Sandstone", box(0.7, 1.8, 3.0, sx * 2.6, -0.55, -1.0))                    # wing walls


build_deck()
for H in (2, 4, 7):
    build_bent(H)
build_girder()
build_abutment()

report = {"groups": {}, "tris": 0}
for (piece, mat), shapes in sorted(GROUPS.items()):
    mesh = Mesh.Mesh()
    for shp in shapes:
        mesh.addMesh(MeshPart.meshFromShape(Shape=shp, LinearDeflection=0.01, AngularDeflection=0.6, Relative=False))
    path = os.path.join(OUT, "%s__%s.obj" % (piece, mat))
    mesh.write(path)
    report["groups"]["%s/%s" % (piece, mat)] = mesh.CountFacets
    report["tris"] += mesh.CountFacets
json.dump(report, open(os.path.join(OUT, "bridge_cad.json"), "w"), indent=1)
print("@@" + json.dumps({"ok": True, "tris": report["tris"], "groups": len(report["groups"])}))
