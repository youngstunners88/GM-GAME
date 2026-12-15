"""FreeCAD watertight audit of the Armory guns (founder 2026-12-14: "Rich and Utah's weapons in the armory are looking transparent").

An independent second opinion to Blender's: FreeCAD's Mesh module welds the STL's coincident points itself, then counts the facet edges
with no neighbour (an open edge is a crack the camera can look through when back faces are culled) and asks whether the shell is solid.

  freecadcmd tools/ep2_cad/gun_shell_audit.py        (env GUN_STL_DIR = the folder rack_guns_to_stl.py wrote; GUN_AUDIT_OUT = a JSON path)
freecadcmd swallows unknown --flags, so the paths come in as environment variables.
"""
import glob
import json
import os

import Mesh

src = os.environ["GUN_STL_DIR"]
rows = {}
for path in sorted(glob.glob(os.path.join(src, "*.stl"))):
    m = Mesh.Mesh(path)
    n = m.CountFacets
    open_edges = 0
    for f in m.Facets:
        for nb in f.NeighbourIndices:
            if nb < 0 or nb >= n:
                open_edges += 1
    rows[os.path.basename(path)[:-4]] = {"facets": n, "open_edges": open_edges, "solid": bool(m.isSolid()),
                                         "non_manifold": bool(m.hasNonManifolds())}
    print("@@FC %-16s facets=%5d open_edges=%5d solid=%s" % (os.path.basename(path)[:-4], n, open_edges, m.isSolid()))
out = os.environ.get("GUN_AUDIT_OUT", "")
if out:
    with open(out, "w") as fh:
        json.dump(rows, fh, indent=1, sort_keys=True)
