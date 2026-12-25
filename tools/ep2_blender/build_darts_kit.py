"""The saloon's BONDS dart board kit: Darts_Board (lathed relief face + wooden rim), Darts_Dart, Darts_Box, Darts_Slate, Darts_Oche.

    blender -b --factory-startup -P tools/ep2_blender/build_darts_kit.py -- [--out src/episode2/extras/town/darts/darts_kit.glb]

Frame of every piece (Godot axes): +z out of the wall toward the thrower, +y up. The board face's UVs are a planar projection of
bonds_dart_board.jpg, whose half-width is HALF_PX of the founder's artwork; FaceArt gets that picture in the engine (Ep2SaloonDarts).
"""
import math
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[argv.index("--out") + 1] if "--out" in argv else "src/episode2/extras/town/darts/darts_kit.glb"
PX = 0.55 / 619.0          # metres per artwork pixel: the board's outer edge (619 px) is 0.55 m from its centre
HALF_PX = 632.0            # half-width of bonds_dart_board.jpg in artwork pixels
SEG = 72

bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb, rough, metal=0.0, two_sided=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    m.use_backface_culling = not two_sided
    return m


FACE = mat("FaceArt", (0.5, 0.4, 0.3), 0.7)
WOOD = mat("DartWood", (0.10, 0.045, 0.02), 0.6)
PALE = mat("DartShaft", (0.42, 0.24, 0.10), 0.5)
BRASS = mat("DartBrass", (0.80, 0.52, 0.18), 0.32, 0.9)
STEEL = mat("DartSteel", (0.55, 0.55, 0.57), 0.3, 1.0)
SLATE = mat("DartSlate", (0.035, 0.042, 0.045), 0.9)
BLUE = mat("DartFeatherBlue", (0.02, 0.30, 0.90), 0.85, 0.0, True)
WHITE = mat("DartFeatherWhite", (0.92, 0.92, 0.88), 0.85, 0.0, True)


class Piece:
    """Collects faces in Godot axes, writes one object."""

    def __init__(self, name):
        self.name, self.v, self.f, self.uv, self.m, self.mats = name, [], [], [], [], []

    def mi(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def face(self, pts, m, uvs=None, smooth=True):
        i = len(self.v)
        self.v += pts
        self.f.append((list(range(i, i + len(pts))), self.mi(m), smooth))
        self.uv.append(uvs or [(0.0, 0.0)] * len(pts))

    def box(self, m, size, at):
        sx, sy, sz = (s / 2 for s in size)
        x, y, z = at
        c = lambda a, b, d: (x + a * sx, y + b * sy, z + d * sz)
        for q in ([(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)], [(1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)],
                  [(1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)], [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)],
                  [(-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)], [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]):
            self.face([c(*p) for p in q], m, smooth=False)

    def lathe(self, rings, seg, uv=False):
        """rings: [(r, z, material of the band that STARTS here)], about the z axis, listed centre-front first."""
        for (r0, z0, m), (r1, z1, _) in zip(rings, rings[1:]):
            for k in range(seg):
                a, b = 2 * math.pi * k / seg, 2 * math.pi * (k + 1) / seg
                p = lambda r, z, t: (r * math.cos(t), r * math.sin(t), z)
                pts = [p(r0, z0, a), p(r1, z1, a), p(r1, z1, b), p(r0, z0, b)]
                if r0 < 1e-6:
                    pts = pts[1:] if False else [pts[0], pts[1], pts[2]]
                elif r1 < 1e-6:
                    pts = [pts[0], pts[1], pts[3]]
                uvs = [(0.5 + q[0] / (2 * HALF_PX * PX), 0.5 + q[1] / (2 * HALF_PX * PX)) for q in pts] if uv else None
                self.face(pts, m, uvs)

    def write(self):
        me = bpy.data.meshes.new(self.name)
        me.from_pydata([(x, -z, y) for x, y, z in self.v], [], [f[0] for f in self.f])       # Godot -> Blender axes
        layer = me.uv_layers.new(name="UVMap")
        for m in self.mats:
            me.materials.append(m)
        for poly, (idx, mi, smooth), uvs in zip(me.polygons, self.f, self.uv):
            poly.material_index = mi
            poly.use_smooth = smooth
            for li, uv in zip(poly.loop_indices, uvs):
                layer.data[li].uv = uv
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=0.00001)
        bpy.ops.object.mode_set(mode="OBJECT")
        ob.select_set(False)
        me.validate()
        print(self.name, len(me.polygons), "faces")


# the board: back at z = 0 (the wall), playing face at z = 0.050, the BONDS boss and the carved frame standing proud of it
b = Piece("Darts_Board")
F = 0.050
b.lathe([(0.0, F + 0.014, FACE), (150 * PX, F + 0.013, FACE), (184 * PX, F + 0.010, FACE), (194 * PX, F, FACE), (522 * PX, F, FACE),
         (528 * PX, F + 0.014, FACE), (548 * PX, F + 0.020, FACE), (585 * PX, F + 0.024, FACE), (610 * PX, F + 0.014, FACE),
         (619 * PX, F - 0.006, WOOD), (619 * PX, 0.0, WOOD)], SEG, uv=True)
b.write()

# a dart 0.165 m long, tip at the origin, tail toward +z: steel point, brass barrel with grip rings, wooden shaft, four feathers
d = Piece("Darts_Dart")
d.lathe([(0.0, 0.0, STEEL), (0.0012, 0.006, STEEL), (0.0014, 0.030, BRASS), (0.0042, 0.034, BRASS), (0.0056, 0.044, BRASS), (0.0046, 0.047, BRASS),
         (0.0058, 0.050, BRASS), (0.0046, 0.053, BRASS), (0.0058, 0.056, BRASS), (0.0046, 0.059, BRASS), (0.0058, 0.062, BRASS), (0.0050, 0.076, BRASS),
         (0.0036, 0.080, PALE), (0.0030, 0.110, PALE), (0.0034, 0.160, PALE), (0.0, 0.165, PALE)][::1], 10)
for k in range(4):
    t = math.pi / 4 + k * math.pi / 2
    e = lambda r, z: (r * math.cos(t), r * math.sin(t), z)
    # a cut feather: low at the front, a long curved back; its picture is dart_feather.png (upper half natural, lower half blue)
    vane = [(0.0028, 0.104), (0.0100, 0.110), (0.0170, 0.119), (0.0205, 0.130), (0.0215, 0.142), (0.0205, 0.153), (0.0170, 0.160), (0.0028, 0.1625)]
    half = 0.0 if k % 2 else 0.5
    d.face([e(r, z) for r, z in vane], BLUE if k % 2 else WHITE, [((z - 0.104) / 0.0585, half + 0.5 * min(r / 0.0222, 0.995)) for r, z in vane], smooth=False)
d.write()

# the barman's dart box, as tall as a whiskey glass (0.11 m) so his bar slide holds it by the top; base centre at the origin
x = Piece("Darts_Box")
x.box(PALE, (0.170, 0.074, 0.070), (0.0, 0.037, 0.0))
x.box(WOOD, (0.176, 0.034, 0.076), (0.0, 0.093, 0.0))
x.box(BRASS, (0.022, 0.026, 0.006), (0.0, 0.074, 0.039))
for sx in (-0.081, 0.081):
    for y in (0.012, 0.064):
        x.box(BRASS, (0.012, 0.018, 0.074), (sx, y, 0.0))
x.write()

# the score slate, hung beside the board: back at z = 0
s = Piece("Darts_Slate")
s.box(SLATE, (0.40, 0.56, 0.012), (0.0, 0.0, 0.010))
for sx in (-0.215, 0.215):
    s.box(WOOD, (0.036, 0.632, 0.028), (sx, 0.0, 0.014))
for sy in (-0.298, 0.298):
    s.box(WOOD, (0.394, 0.036, 0.028), (0.0, sy, 0.014))
s.box(WOOD, (0.40, 0.012, 0.050), (0.0, -0.322, 0.025))         # the chalk ledge
s.write()

# the throwing line: a brass-shod batten on the boards
o = Piece("Darts_Oche")
o.box(WOOD, (0.90, 0.016, 0.050), (0.0, 0.008, 0.0))
o.box(BRASS, (0.90, 0.004, 0.012), (0.0, 0.017, 0.0))
for sx in (-0.42, 0.42):
    o.box(BRASS, (0.030, 0.005, 0.052), (sx, 0.0165, 0.0))
o.write()

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=True)
print("WROTE", OUT)
