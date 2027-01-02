"""The woods raven: a plan-view reference still turned into a light, skinned bird.

  python3 tools/ep2_wildlife/build_raven.py texture                       reference -> raven_plumage.png (alpha cut, 1024 x 512)
  blender -b --python tools/ep2_wildlife/build_raven.py -- model          raven_plumage.png -> src/episode2/extras/wildlife/raven.glb

Wings and tail are cambered sheets cut by the plumage's alpha, the body, head and bill are a closed volume. Bones: Body, Tail, Head,
ArmL/R (shoulder) and HandL/R (wrist). Godot frame: bill at -Z, span on X, 1.25 m tip to tip.
"""
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REF = ROOT / "design/ep2/wildlife/raven_refs/raven_plan.jpg"
TEX = ROOT / ".farm/raven/raven_plumage.png"
OUT = ROOT / "src/episode2/extras/wildlife/raven.glb"
BOX = (96, 200, 2476, 1390)          # crop of the 2560 x 1440 still, 2:1
W, H = BOX[2] - BOX[0], BOX[3] - BOX[1]
M = 1.25 / 2356.0                    # metres a pixel
CX, CY = 1286.0, 640.0               # the bird's centre line and the wing root, px
SHOULDER, WRIST = 0.055, 0.30        # m from the centre line


def texture():
    import numpy as np
    from PIL import Image, ImageFilter
    im = Image.open(REF).convert("RGB").crop(BOX)
    a = np.asarray(im).astype(float)
    lum = a.mean(axis=2)
    alpha = np.clip((176.0 - lum) / 50.0, 0, 1)
    rgb = np.clip((a / 255.0) ** 0.90, 0, 1)                    # the vanes stay readable against a bright sky
    dark = Image.fromarray((rgb * 255).astype("uint8"))
    solid = alpha > 0.9
    fill = np.asarray(dark).astype(float) * solid[..., None]
    for r in (4, 12, 40):                                              # plumage colour bled past the cut: no pale fringe in the mips
        b = np.asarray(Image.fromarray(fill.clip(0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r))).astype(float)
        w = np.asarray(Image.fromarray(((fill.sum(axis=2) > 0) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r))).astype(float) / 255.0
        hole = (fill.sum(axis=2) == 0) & (w > 0.02)
        fill[hole] = (b / np.maximum(w, 0.02)[..., None])[hole]
    fill[fill.sum(axis=2) == 0] = (34, 33, 40)
    out = np.dstack([fill.clip(0, 255), alpha * 255]).astype("uint8")
    Image.fromarray(out, "RGBA").resize((1024, 512), Image.LANCZOS).save(TEX, optimize=True)
    print("wrote", TEX)


def model():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    verts, faces, uvs, weights, mats = [], [], [], [], []

    def uv(x, back):                 # metres from the centre line / behind the wing root -> texture
        return ((CX + x / M - BOX[0]) / W, 1.0 - (CY + back / M - BOX[1]) / H)

    def add(x, back, up, tex, w):    # Blender: bill at +Y, so "back" is -Y
        verts.append((x, -back, up)); uvs.append(tex); weights.append(w)
        return len(verts) - 1

    def ramp(v, a, b):
        t = min(1.0, max(0.0, (v - a) / (b - a)))
        return t * t * (3 - 2 * t)

    # --- wings: one cambered sheet each, bent by two bones
    lead, trail = -0.137, 0.155
    for side, tag in ((-1, "L"), (1, "R")):
        xs = [0.028, 0.055, 0.09, 0.14, 0.19, 0.24, 0.28, 0.32, 0.37, 0.43, 0.50, 0.57, 0.632]
        rows = 7
        grid = []
        for x in xs:
            col = []
            for r in range(rows):
                c = r / (rows - 1)
                back = lead + (trail - lead) * c
                chord = (back + 0.075) / 0.21
                camber = 0.020 * math.sin(math.pi * min(1, max(0, chord))) * (1 - 0.6 * ramp(x, 0.3, 0.6))
                tip = 0.050 * ramp(x, 0.42, 0.64)                       # the primaries curl up under load
                hand = ramp(x, WRIST - 0.06, WRIST + 0.06)
                arm = ramp(x, 0.015, SHOULDER + 0.035)
                w = {"Body": 1 - arm, "Arm" + tag: arm * (1 - hand), "Hand" + tag: arm * hand}
                col.append(add(side * x, back, 0.018 + camber + tip, uv(side * x, back), w))
            grid.append(col)
        for i in range(len(xs) - 1):
            for r in range(rows - 1):
                q = (grid[i][r], grid[i + 1][r], grid[i + 1][r + 1], grid[i][r + 1])
                faces.append(q if side < 0 else q[::-1]); mats.append(0)
    # --- tail fan
    grid = []
    for back in (0.075, 0.13, 0.19, 0.26, 0.335):
        half = 0.030 + (back - 0.075) / 0.26 * 0.128
        row = []
        for k in range(7):
            x = half * (k / 3.0 - 1.0)
            t = ramp(back, 0.07, 0.13)
            row.append(add(x, back, 0.010 - 0.35 * (x * x) / 0.16, uv(x, back), {"Body": 1 - t, "Tail": t}))
        grid.append(row)
    for i in range(len(grid) - 1):
        for k in range(6):
            faces.append((grid[i][k], grid[i][k + 1], grid[i + 1][k + 1], grid[i + 1][k])); mats.append(0)
    # --- body, head and bill: rings along the spine [back, half width, half height, centre height]
    rings = [(-0.228, .0015, .002, -.010), (-0.214, .0050, .007, -.006), (-0.196, .0085, .0115, -.001), (-0.176, .0125, .0150, .004),
             (-0.168, .0205, .0205, .008), (-0.150, .0255, .0265, .010), (-0.128, .0275, .0285, .009), (-0.102, .0330, .0330, .004),
             (-0.070, .0440, .0430, -.004), (-0.030, .0530, .0530, -.010), (0.020, .0530, .0530, -.011), (0.070, .0430, .0410, -.006),
             (0.115, .0290, .0250, .000), (0.160, .0140, .0100, .004), (0.190, .0040, .0030, .005)]
    seg = 14
    prev = None
    for n, (back, hw, hh, cy) in enumerate(rings):
        ring = []
        for s in range(seg + 1):
            a = 2 * math.pi * s / seg
            x, up = math.sin(a) * hw, math.cos(a) * hh
            wrap = (1 - abs(1 - s / (seg / 2.0))) if s <= seg else 0     # 0 on the back .. 1 on the belly
            bill = back < -0.172
            lane = min(hw * 0.92, 0.046) * math.sin(math.pi * wrap) * (1 if s <= seg / 2 else -1)
            tb = back + 0.016 * wrap if not bill else back               # the flanks sample the plumage beside the spine, never a smear
            h = 1 - ramp(back, -0.15, -0.075)
            t = ramp(back, 0.10, 0.17)
            ring.append(add(x, back, up + cy, uv(lane, tb), {"Head": h, "Tail": t, "Body": max(0, 1 - h - t)}))
        if prev:
            for s in range(seg):
                faces.append((prev[s], ring[s], ring[s + 1], prev[s + 1])); mats.append(1)
        prev = ring
    # --- eyes
    for side in (-1, 1):
        c = (side * 0.0225, -0.153, 0.016)
        base = []
        for i in range(5):
            th = math.pi * i / 4
            base.append([])
            for j in range(8):
                ph = 2 * math.pi * j / 8
                r = 0.0052
                base[i].append(add(c[0] + r * math.sin(th) * math.cos(ph), c[1] + r * math.sin(th) * math.sin(ph), c[2] + r * math.cos(th), (0.5, 0.5), {"Head": 1}))
        for i in range(4):
            for j in range(8):
                faces.append((base[i][j], base[i + 1][j], base[i + 1][(j + 1) % 8], base[i][(j + 1) % 8])); mats.append(2)

    me = bpy.data.meshes.new("Raven")
    me.from_pydata(verts, [], faces)
    layer = me.uv_layers.new(name="UVMap")
    for loop in me.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    for p, m in zip(me.polygons, mats):
        p.material_index = m; p.use_smooth = True
    img = bpy.data.images.load(str(TEX))
    for name, cut in (("RavenFlight", True), ("RavenBody", False), ("RavenEye", None)):
        m = bpy.data.materials.new(name); m.use_nodes = True
        bs = m.node_tree.nodes["Principled BSDF"]
        bs.inputs["Roughness"].default_value = 0.12 if cut is None else 0.55
        bs.inputs["Metallic"].default_value = 0.0
        if cut is None:
            bs.inputs["Base Color"].default_value = (0.012, 0.008, 0.006, 1)
        else:
            t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img
            m.node_tree.links.new(t.outputs["Color"], bs.inputs["Base Color"])
        me.materials.append(m)
    ob = bpy.data.objects.new("Raven", me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    ob.active_material_index = 1
    bpy.ops.object.material_slot_select()
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    arm = bpy.data.armatures.new("RavenRig")
    rig = bpy.data.objects.new("RavenRig", arm)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, at, parent in (("Body", (0, 0, 0), None), ("Head", (0, 0.085, 0), "Body"), ("Tail", (0, -0.09, 0.005), "Body"),
                             ("ArmL", (-SHOULDER, 0.03, 0.02), "Body"), ("HandL", (-WRIST, 0.03, 0.03), "ArmL"),
                             ("ArmR", (SHOULDER, 0.03, 0.02), "Body"), ("HandR", (WRIST, 0.03, 0.03), "ArmR")):
        b = arm.edit_bones.new(name)
        b.head = at; b.tail = (at[0], at[1] + 0.05, at[2]); b.roll = 0      # every bone shares one frame: a turn reads the same on all
        if parent: b.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for name in arm.bones.keys():
        g = ob.vertex_groups.new(name=name)
        for i, w in enumerate(weights):
            if w.get(name, 0) > 0.001: g.add([i], w[name], "REPLACE")
    ob.modifiers.new("rig", "ARMATURE").object = rig
    ob.parent = rig
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_animations=False, export_skins=True)
    print("RAVEN verts", len(verts), "tris", sum(len(f) - 2 for f in faces), "bytes", OUT.stat().st_size)


if "texture" in sys.argv: texture()
if "model" in sys.argv: model()
