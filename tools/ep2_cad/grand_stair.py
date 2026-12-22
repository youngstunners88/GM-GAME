"""FreeCAD turned walnut and brass newel, in mm. Called by the hotel kit builder."""
import json
import sys
import FreeCAD as App
import Part
import MeshPart

# Radii and elevations from the square plinth to the finial.
profiles = {
    "DarkWood": [(78,0),(78,160),(88,172),(88,198),(62,212),(48,280),
                 (39,710),(55,807),(71,850),(71,889),(51,919),(51,1020),
                 (82,1040),(82,1080)],
    "Brass": [(40,1080),(40,1100),(27,1111),(53,1130),(65,1160),
              (60,1195),(40,1220),(17,1232),(14,1242)]
}
parts = []
for material, profile in profiles.items():
    section = [(0,profile[0][1]), *profile, (0,profile[-1][1]), (0,profile[0][1])]
    wire = Part.makePolygon([App.Vector(r,0,z) for r,z in section])
    solid = Part.Face(wire).revolve(App.Vector(),App.Vector(0,0,1),360)
    assert solid.isValid() and solid.Volume > 0
    mesh = MeshPart.meshFromShape(Shape=solid, LinearDeflection=3, AngularDeflection=0.95, Relative=False)
    points, triangles = mesh.Topology
    parts.append([material, [[c/1000 for c in v] for v in points], triangles])
with open(sys.argv[1], "w") as out:
    json.dump(parts,out)
