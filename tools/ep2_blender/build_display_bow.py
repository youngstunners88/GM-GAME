"""The Bear Bow for the Armory's showroom: the founder bow's own limbs and GM medallion on a leather-wrapped riser, strung, with no hands.

blender -b --factory-startup -P tools/ep2_blender/build_display_bow.py
Out: src/episode2/extras/bow/display_bow.glb (bow upright along game y, its medallion side facing +z, centred).
"""
import math
import bpy
from mathutils import Matrix, Vector

SRC, OUT = "src/episode2/extras/bow/founder_bow.glb", "src/episode2/extras/bow/display_bow.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
keep = {}
for o in list(bpy.context.scene.objects):
    if o.name in ("Limb_Up", "Limb_Low", "Emblem"):
        o.data.transform(o.matrix_world)
        o.parent = None
        o.matrix_world = Matrix.Identity(4)
        keep[o.name] = o
tips = [bpy.data.objects[n].matrix_world.translation.copy() for n in ("Tip_Low", "Tip_Up")]
for o in list(bpy.context.scene.objects):
    if o.name not in keep:
        bpy.data.objects.remove(o)


def mat(name, rgb, rough):
    m = bpy.data.materials.new(name)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Roughness"].default_value = rough
    return m


def tube(name, points, radii, m, seg=14):
    """A closed tube through `points`; radii are (across x, along y) half widths."""
    verts, faces = [], []
    for p, (rx, ry) in zip(points, radii):
        for k in range(seg):
            a = math.tau * k / seg
            verts.append((p[0] + rx * math.cos(a), p[1] + ry * math.sin(a), p[2]))
    for i in range(len(points) - 1):
        for k in range(seg):
            a, b = i * seg + k, i * seg + (k + 1) % seg
            faces.append((a, b, b + seg, a + seg))
    faces += [tuple(reversed(range(seg))), tuple(range(len(verts) - seg, len(verts)))]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    for f in me.polygons:
        f.use_smooth = len(f.vertices) == 4
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def root(o, top):
    zs = [v.co.z for v in o.data.vertices]
    edge = max(zs) if top else min(zs)
    vs = [v.co for v in o.data.vertices if abs(v.co.z - edge) < 0.004]
    return sum(vs, Vector()) / len(vs)


lo, hi = root(keep["Limb_Low"], True), root(keep["Limb_Up"], False)
em = sum((v.co for v in keep["Emblem"].data.vertices), Vector()) / len(keep["Emblem"].data.vertices)
print("@@ roots", lo, hi, "emblem", em, [tuple(round(c, 3) for c in t) for t in tips])
wood, wrap, cord = mat("RiserWood", (0.16, 0.075, 0.035), 0.45), mat("GripLeather", (0.10, 0.055, 0.03), 0.8), mat("BowString", (0.72, 0.66, 0.52), 0.9)
pts, rad = [], []
for i in range(33):
    t = i / 32
    p = lo.lerp(hi, t)
    p.z = lo.z - 0.03 + (hi.z - lo.z + 0.06) * t
    near = math.exp(-((p.z - em.z) / 0.055) ** 2)                      # swells into a boss behind the medallion
    grip = math.exp(-((p.z + 0.02) / 0.075) ** 2)                      # and narrows where the hand goes
    p.y += (em.y - p.y) * near
    p.x += (em.x - 0.014 - p.x) * near
    pts.append(p)
    rad.append((0.016 + 0.002 * near, 0.021 + 0.026 * near - 0.003 * grip))
tube("Riser", pts, rad, wood)
gp = [(p, r) for p, r in zip(pts, rad) if -0.10 < p.z < 0.065]
wrapped = []
for i in range(len(gp) * 4 - 3):
    a, b, f = gp[i // 4], gp[min(i // 4 + 1, len(gp) - 1)], (i % 4) / 4
    bump = 0.0035 + 0.0015 * (i % 2)
    wrapped.append((a[0].lerp(b[0], f), (a[1][0] * (1 - f) + b[1][0] * f + bump, a[1][1] * (1 - f) + b[1][1] * f + bump)))
tube("GripWrap", [w[0] for w in wrapped], [w[1] for w in wrapped], wrap)
tube("String", [tips[0], tips[0].lerp(tips[1], 0.5), tips[1]], [(0.0022, 0.0022)] * 3, cord, 6)
# medallion side (+x here) toward the viewer: game +z is Blender -y
turn = Matrix.Rotation(-math.pi / 2, 4, "Z")
box = [v.co for o in bpy.context.scene.objects for v in o.data.vertices]
mid = Vector([(min(c[i] for c in box) + max(c[i] for c in box)) / 2 for i in range(3)])
for o in bpy.context.scene.objects:
    o.data.transform(turn @ Matrix.Translation(-mid))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True)
