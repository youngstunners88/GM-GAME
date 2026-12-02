"""Assemble the Stockpile's workings (New Fixes C4) from the FreeCAD tessellation plus graded piles into one streamed GLB.

    STOCKPILE_CAD_OUT=<dir> freecadcmd tools/ep2_cad/stockpile_works_cad.py                     # 1. -> <dir>/<piece>__<Material>.obj
    blender -b --factory-startup -P tools/ep2_blender/build_stockpile_works.py -- <dir>         # 2. -> src/episode2/extras/stockpile/stockpile_works.glb

Pieces (each in its own frame, see stockpile_works_cad.py): Works_Headframe, Works_OreBin, Works_Rails (10 m), Works_Cart, Works_Sluice,
Works_LeanTo, Works_Fence (one 3 m bay), and three graded piles made here: Works_Pile_Ore (dark broken rock), Works_Pile_Fines (crushed,
mid), Works_Pile_Tailings (washed, pale) - low irregular cones with a slumped toe, noise on the flanks, flat-shaded like the kit.
Materials: SP_Wood (the stockpile's own timber) and SW_Planks / SW_Iron / SW_Roof / SW_Dark / SW_Ore / SW_Fines / SW_Tailings;
stockpile_site.gd dresses them with textures already in the pack.
"""
import glob
import math
import os
import random
import sys

import bmesh
import bpy

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SRC = argv[0] if argv else "stockpile_cad_out"
OUT = argv[argv.index("--out") + 1] if "--out" in argv else "src/episode2/extras/stockpile/stockpile_works.glb"
NAMES = {"headframe": "Works_Headframe", "orebin": "Works_OreBin", "rails": "Works_Rails", "cart": "Works_Cart", "sluice": "Works_Sluice",
         "leanto": "Works_LeanTo", "fence": "Works_Fence", "post": "Works_FencePost"}
COLOURS = {"SP_Wood": (0.42, 0.30, 0.19), "Planks": (0.45, 0.35, 0.24), "Iron": (0.16, 0.15, 0.14), "Roof": (0.46, 0.45, 0.43),
           "Dark": (0.02, 0.02, 0.02), "Ore": (0.27, 0.22, 0.18), "Fines": (0.46, 0.38, 0.30), "Tailings": (0.74, 0.66, 0.54)}

bpy.ops.wm.read_factory_settings(use_empty=True)
mats = {}
for n, c in COLOURS.items():
    # SP_Wood is the stockpile's own timber; the rest are SW_ ("stockpile works") so their dressing can never touch a material of the
    # founder's Tripo stockpile model that happens to share a name (ship-visual-proof: no unrequested change).
    m = bpy.data.materials.new(n if n == "SP_Wood" else "SW_" + n)
    m.use_nodes = True
    bsdf = next(nd for nd in m.node_tree.nodes if nd.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*c, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.5 if n in ("Iron", "Roof") else 0.95
    bsdf.inputs["Metallic"].default_value = 0.6 if n in ("Iron", "Roof") else 0.0
    mats[n] = m

roots = {}
for path in sorted(glob.glob(os.path.join(SRC, "*__*.obj"))):
    piece, mat = os.path.basename(path)[:-4].split("__")
    if piece not in NAMES:
        continue
    if piece not in roots:
        r = bpy.data.objects.new(NAMES[piece], None)
        bpy.context.scene.collection.objects.link(r)
        roots[piece] = r
    before = set(bpy.context.scene.objects)
    bpy.ops.wm.obj_import(filepath=path, forward_axis="NEGATIVE_Z", up_axis="Y")      # FreeCAD wrote the game frame (y up)
    for ob in set(bpy.context.scene.objects) - before:
        ob.name = "%s_%s" % (NAMES[piece], mat)
        ob.data.materials.clear()
        ob.data.materials.append(mats[mat])
        ob.parent = roots[piece]
        for poly in ob.data.polygons:
            poly.use_smooth = False


def pile(name, mat, radius, height, seed, stretch=1.0):
    """A graded heap: a low cone whose flank falls at the material's angle of repose and slumps at the toe, noise on the surface so it
    reads as tipped rock, not a party hat. Blender Z up here; the glTF exporter writes it Y up like the rest."""
    random.seed(seed)
    bm = bmesh.new()
    rings, segs = 6, 20
    top = bm.verts.new((0.0, 0.0, height))
    prev = [top]
    for i in range(1, rings + 1):
        t = i / rings
        r = radius * t
        z = height * (1.0 - t) ** 1.35                    # concave flank: steep shoulder, slumped toe
        ring = []
        for j in range(segs):
            a = 2 * math.pi * j / segs
            jitter = 1.0 + random.uniform(-0.12, 0.12) * (0.4 + t)
            ring.append(bm.verts.new((math.cos(a) * r * jitter * stretch, math.sin(a) * r * jitter,
                                      max(0.0, z + random.uniform(-0.06, 0.06) * height * (1 - t)))))
        if i == 1:
            for j in range(segs):
                bm.faces.new((top, ring[j], ring[(j + 1) % segs]))
        else:
            for j in range(segs):
                bm.faces.new((prev[j], ring[j], ring[(j + 1) % segs], prev[(j + 1) % segs]))
        prev = ring
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    me.materials.append(mats[mat])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


pile("Works_Pile_Ore", "Ore", 2.4, 1.6, 7, 1.15)
pile("Works_Pile_Fines", "Fines", 1.9, 1.1, 11, 1.0)
pile("Works_Pile_Tailings", "Tailings", 2.8, 0.9, 13, 1.35)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True)
print("STOCKPILE_WORKS", OUT, sorted(list(NAMES[p] for p in roots)) + ["Works_Pile_Ore", "Works_Pile_Fines", "Works_Pile_Tailings"])
