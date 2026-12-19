"""Local wardrobe for the five depot hands. Coordinates are in MPFB's rest
frame (+X left, -Y forward, +Z up); fitted cloth inherits garment skinning.
No external models, textures or services are used for the new pieces.
"""
import math

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
from mathutils.noise import noise_vector

# shirt, trousers, leather, neckerchief, felt, hat profile, chest piece
WARDROBE = {
    "sp_shovel_a": ("9b5235", "4d493d", "442b21", "553b30", "7c6040", "slouch", "braces"),
    "sp_barrow_a": ("c0a681", "4c5961", "57432d", "7e3533", "977655", "boss", "braces"),
    "sp_barrow_b": ("6e7b72", "625543", "3d2d26", "b28a5b", "655341", "cap", "braces"),
    "sp_weigher": ("ae9f85", "544439", "3c3730", "625449", "473b31", "boss", "vest"),
    "sp_fire": ("7f6859", "4d4941", "5a3a29", "8a4933", "80715a", "slouch", "apron"),
}


def tinted(hex_code):
    return tuple((int(hex_code[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))


def material(name, hex_code, roughness=0.86):
    m = bpy.data.materials.new(name)
    rgb = tinted(hex_code)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*rgb, 1)
    bs.inputs["Roughness"].default_value = roughness
    return m


def dust_color(mesh, base, colors):
    """Bake worn canvas colors per corner, preserving the base rig/UVs."""
    mesh.materials.clear()
    m = material("Dyed_and_Dusty_Canvas", "ffffff")
    node = m.node_tree.nodes.new("ShaderNodeVertexColor")
    node.layer_name = "Wear"
    m.node_tree.links.new(node.outputs["Color"], m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"])
    mesh.materials.append(m)
    layer = mesh.color_attributes.new(name="Wear", type="BYTE_COLOR", domain="CORNER")
    mesh.color_attributes.active_color = layer
    for p in mesh.polygons:
        p.material_index = 0
        rgb = tinted(colors(base(p.center)))
        for i in p.loop_indices:
            v = mesh.vertices[mesh.loops[i].vertex_index].co
            n = noise_vector(v * 55.0)[0]
            dust = max(0.0, 1.0 - v.z / 1.1) * (0.10 + n * 0.09)
            layer.data[i].color = (*(max(0, min(1, c * (1 + n * 0.19) + dust * (d - c)))
                                    for c, d in zip(rgb, (0.50, 0.34, 0.19))), 1)


def dress(fid, rig, meshes):
    shirt, trousers, leather, scarf, felt, profile, cut = WARDROBE[fid]
    suit = next(m for m in meshes if "worksuit" in m.name)
    shoes = next(m for m in meshes if "shoes" in m.name)
    body = next(m for m in meshes if "proxy741" in m.name)
    names = {b.name.split(":")[-1]: b for b in rig.data.bones}
    neck = names["Neck"].head_local
    pelvis = names["Hips"].head_local.z
    waist = pelvis + 0.085
    # Split the fitted suit top and trousers visually along the real belt line.
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(suit.data)
    bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces),
                          dist=0.0001, plane_co=(0, 0, waist), plane_no=(0, 0, 1))
    bmesh.ops.dissolve_degenerate(bm, dist=0.000005, edges=list(bm.edges))
    bm.to_mesh(suit.data)
    bm.free()
    suit.data.update()
    dust_color(suit.data, lambda p: "shirt" if p.z > waist else "trousers",
               {"shirt": shirt, "trousers": trousers}.__getitem__)
    dust_color(shoes.data, lambda p: "sole" if p.z < 0.027 else "boot",
               {"sole": "35291f", "boot": leather}.__getitem__)
    suit.name = "Canvas_shirt_and_work_trousers"
    shoes.name = "Dusty_leather_work_boots"

    points = [v.co.copy() for v in suit.data.vertices]
    tree = BVHTree.FromPolygons(points, [tuple(p.vertices) for p in suit.data.polygons])
    kd = KDTree(len(points))
    for i, v in enumerate(points):
        kd.insert(v, i)
    kd.balance()

    def mesh(name, verts, faces, mats, indexes=None, anchor=None):
        data = bpy.data.meshes.new(name)
        data.from_pydata(verts, [], faces)
        data.update()
        uv = data.uv_layers.new(name="UVMap")
        for poly in data.polygons:
            axes = sorted(range(3), key=lambda axis: abs(poly.normal[axis]))[:2]
            for i in poly.loop_indices:
                point = data.vertices[data.loops[i].vertex_index].co
                uv.data[i].uv = (point[axes[0]], point[axes[1]])
        obj = bpy.data.objects.new(name, data)
        bpy.context.collection.objects.link(obj)
        obj.parent = rig
        for m in mats:
            data.materials.append(m)
        bm = bmesh.new()
        bm.from_mesh(data)
        if indexes:
            for f, index in zip(bm.faces, indexes):
                f.material_index = index
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(data)
        bm.free()
        groups = {}
        for i, p in enumerate(verts):
            if anchor:
                weights = {names[anchor].name: 1.0}
            else:
                weights = {}
                for _, j, d in kd.find_n(p, 4):
                    for w in suit.data.vertices[j].groups:
                        key = suit.vertex_groups[w.group].name
                        weights[key] = weights.get(key, 0) + w.weight / max(0.005, d) ** 2
            best = sorted(weights, key=weights.get, reverse=True)[:4]
            total = sum(weights[k] for k in best)
            for k in best:
                if k not in groups:
                    groups[k] = obj.vertex_groups.new(name=k)
                groups[k].add([i], weights[k] / total, "REPLACE")
        mod = obj.modifiers.new("Wardrobe skinning", "ARMATURE")
        mod.object = rig
        return obj

    def front(x, z, back=False, clearance=0.010):
        sign = 1 if back else -1
        pt, _, _, _ = tree.ray_cast(Vector((x, sign, z)), Vector((0, -sign, 0)), 1.1)
        return (x, (pt.y if pt is not None else sign * 0.11) + clearance * sign, z)

    def panel(name, rows, m, back=False, detail=8, clearance=0.010):
        verts = [front(lo + (hi - lo) * i / detail, z, back, clearance) for z, lo, hi in rows for i in range(detail + 1)]
        faces = [(i, i + 1, i + detail + 2, i + detail + 1)
                 for i in range((len(rows) - 1) * (detail + 1)) if i % (detail + 1) != detail]
        if not back:
            faces = [tuple(reversed(f)) for f in faces]
        material_obj = mesh(name, verts, faces, [m])
        mod = material_obj.modifiers.new("Turned cloth edge", "SOLIDIFY")
        mod.thickness = 0.002
        bpy.context.view_layer.objects.active = material_obj
        bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)
        bpy.ops.object.modifier_apply(modifier=mod.name)

    # Tuck the original short sleeve under a rolled canvas sleeve that
    # reaches nearly to the elbow. Follow the fitted flesh cross-section,
    # rather than using a standard tube on differently built people.
    skin_points = [v.co.copy() for v in body.data.vertices]
    skin_tree = BVHTree.FromPolygons(skin_points, [tuple(p.vertices) for p in body.data.polygons])
    sleeve_cloth = material("Dyed_workshirt_sleeve", shirt)
    cuff = material("Rolled_canvas_cuff", "".join(f"{min(255, int(shirt[i:i+2], 16) + 19):02x}" for i in (0, 2, 4)))
    for side in ("Left", "Right"):
        arm = names[side + "Arm"].head_local
        elbow = names[side + "ForeArm"].head_local
        direction = (elbow - arm).normalized()
        u = direction.cross(Vector((0, 1, 0))).normalized()
        v = direction.cross(u)
        verts, faces, ids = [], [], []
        for p, edge in ((.20, .012), (.34, .012), (.51, .009), (.72, .010), (.84, .013), (.94, .011), (.95, .001)):
            center = arm.lerp(elbow, p)
            for j in range(14):
                t = math.tau * j / 14
                n = u * math.cos(t) + v * math.sin(t)
                hit, _, _, _ = skin_tree.ray_cast(center + n * .115, -n, .14)
                verts.append((hit if hit is not None else center + n * .046) + n * edge)
        for row in range(6):
            for j in range(14):
                a, b = row*14 + j, row*14 + (j+1)%14
                faces.append((a, b, b+14, a+14))
                ids.append(int(row >= 4))
        sleeve = mesh("Rolled_" + side + "_sleeve", verts, faces, [sleeve_cloth, cuff], ids, side + "Arm")
        for p in sleeve.data.polygons:
            p.use_smooth = True

    belting = material("Worn_oiled_leather", leather)
    brass = material("Tarnished_brass", "9b7545", 0.58)
    cloth = material("Indigo_or_leather_work_layer", leather)
    neckerchief = material("Faded_neckerchief", scarf)
    for back in (False, True):
        panel("Work_belt", [(waist + j * 0.015, -0.127, 0.127) for j in (-1, 0, 1)], belting, back)
        if cut == "braces":
            for side in (-1, 1):
                tight = [(z, side * x - 0.018, side * x + 0.018) for z, x in
                         [(waist + 0.005, 0.085), (waist + 0.09, 0.092),
                          (waist + 0.18, 0.102), (neck.z - 0.10, 0.107), (neck.z - 0.044, 0.106)]]
                panel("Buttoned_suspenders", tight, belting, back, 3)
        elif cut == "vest":
            for side in (-1, 1):
                rows = [(waist - 0.027, .012, .129), (waist + .08, .012, .135),
                        (waist + .17, .015, .142), (neck.z - .115, .040, .140), (neck.z - .037, .069, .11)]
                panel("Collarless_waistcoat", [(z, min(side*a, side*b), max(side*a, side*b)) for z, a, b in rows], cloth, back)
    if cut == "apron":
        panel("Split_work_apron", [(pelvis - .25, -.145, .145), (pelvis - .12, -.142, .142),
              (waist, -.14, .14), (waist + .10, -.125, .125), (neck.z - .14, -.095, .095)], cloth, clearance=.016)
    panel("Belt_clasp", [(waist + j * .012, -.023, .023) for j in (-1, 1)], brass, detail=3, clearance=.015)
    if cut == "vest":
        for j in range(4):
            h = waist + .025 + j * .048
            panel("Waistcoat_button", [(h - .006, -.019, -.008), (h + .006, -.019, -.008)], brass, detail=2, clearance=.016)
    # Bandana has a front drop, back knot and a rolled wrap at the collar.
    panel("Neckerchief_fold", [(neck.z - .108, -.018, .005), (neck.z - .083, -.045, .041),
          (neck.z - .056, -.082, .079), (neck.z - .023, -.087, .085)], neckerchief, detail=7, clearance=.017)
    verts, faces = [], []
    for row in range(3):
        for i in range(24):
            t = i * math.tau / 24
            verts.append((.077 * math.cos(t), neck.y + .066 * math.sin(t),
                          neck.z - .036 + row * .017 + .015 * math.sin(t)))
    for row in range(2):
        faces.extend((row*24+i, row*24+(i+1)%24, (row+1)*24+(i+1)%24, (row+1)*24+i) for i in range(24))
    mesh("Neckerchief_wrap", verts, faces, [neckerchief], anchor="Neck")

    # Low, broad Western silhouettes: flat Boss of the Plains, turned slouch,
    # and a closed wool work cap. Brims have actual thickness and bound seams.
    head = names["Head"].head_local
    skull = max(v.co.z for v in body.data.vertices)
    hm, band = material("Weathered_felt", felt), material("Sweat_darkened_hat_band", leather)
    if profile == "cap":
        layers = [(.094,.110,-.039), (.118,.137,-.031), (.108,.112,-.017), (.104,.106,.032), (.071,.078,.054), (0.002,.002,.058)]
    else:
        brim = .192 if profile == "boss" else .167
        layers = [(.092,.101,-.052), (brim,.177,-.062), (brim,.177,-.055), (.099,.107,-.047),
                  (.097,.105,-.022), (.086,.095,.058), (.062,.068,.084), (.002,.002,.087)]
    verts, faces, mix = [], [], []
    for j, (rx, ry, z) in enumerate(layers):
        for i in range(32):
            t = i * math.tau / 32
            x, y = math.cos(t), math.sin(t)
            curl = 0.027*x*x + 0.010*x if profile == "slouch" and j in (1,2) else 0
            if profile == "cap" and j == 1:
                y *= (1 + .35 * max(-y, 0))
            verts.append((head.x + rx*x, head.y + .003 + ry*y, skull + z + curl + .014*y))
    for j in range(len(layers)-1):
        for i in range(32):
            faces.append((j*32+i, j*32+(i+1)%32, (j+1)*32+(i+1)%32, (j+1)*32+i))
            mix.append(int(j == (1 if profile == "cap" else 3)))
    faces.append(tuple(range(len(verts)-32, len(verts))))
    mix.append(0)
    hat = mesh("Frontier_" + profile + "_hat", verts, faces, [hm, band], mix, "Head")
    for p in hat.data.polygons:
        p.use_smooth = True
