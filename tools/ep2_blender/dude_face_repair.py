# Dude's face (founder FIX THE SHIT 3 H1, 2026-12-12: "Dude's face is scared fucked up", image h1_dude_face.png).
#
# Measured carrier (2026-12-13): the founder's Tripo bake itself. Front renders of the ORIGINAL GLB (before any of our texture edits)
# show the same two marks: a black streak from under his right lens down the cheek to the mouth corner, and a black slash at his
# left mouth corner, both painted into the base-colour atlas. They read as scars / cuts. Geometry, rig and clips are left alone
# (normals are smooth: median 5.7 deg between coincident corners).
#
# Repair: texture only, like dude_black_sunglasses.py. Rays over the face (from the front and turned +-35 deg either way, so the
# side-facing folds at the mouth corners are reached) find the atlas texel behind each pixel. A pixel is a "mark" when its hit point
# (front-view x, z) lies inside one of the two mark outlines below AND it is far darker than the skin around it. Marked pixels get
# the skin colour diffused in from the unmarked pixels around them, and the colour is written to every texel the rays hit.
#
#   blender -b --factory-startup -P tools/ep2_blender/dude_face_repair.py -- <dude.glb> <base_colour_in.png> <base_colour_out.png> [debug_prefix]
#
# Then: python3 tools/ep2_blender/glb_swap_image.py <dude.glb> tripo_rgb <base_colour_out.png> <dude.glb>
# (it also overwrites the extracted PNG the engine actually renders).
import bpy, sys, math, mathutils
import numpy as np
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
glb, tex_in, tex_out = argv[0], argv[1], argv[2]
dbg = argv[3] if len(argv) > 3 else ""

# Front ortho window over the face (model 1 m tall, faces -Y; same frame as dude_black_sunglasses.py).
CX, CZ, SPAN, N = -0.025, 0.79, 0.16, 800
PIVOT = mathutils.Vector((CX, 0.0, CZ))


def d(px_, py_):
    """A point drawn on the 600 px unlit front render of the window -> front-view metres (x, z)."""
    return (CX - SPAN / 2 + px_ * SPAN / 600.0, CZ + SPAN / 2 - py_ * SPAN / 600.0)


MARKS = [
    [d(188, 372), d(268, 368), d(262, 398), d(252, 442), d(226, 448), d(218, 402)],   # his right cheek: lens bottom to mouth corner
    [d(326, 388), d(380, 388), d(380, 500), d(322, 500)],                              # his left mouth corner: the slash
]


def inside(poly, x, z):
    hit_ = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, zi = poly[i]; xj, zj = poly[j]
        if (zi > z) != (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi:
            hit_ = not hit_
        j = i
    return hit_


def box(a, k):
    """Mean over a (2k+1)^2 window via an integral image."""
    p = np.pad(a, k + 1, mode="edge").cumsum(0).cumsum(1)
    s = 2 * k + 1
    return (p[s:, s:] - p[:-s, s:] - p[s:, :-s] + p[:-s, :-s])[:a.shape[0], :a.shape[1]] / (s * s)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
ob = max((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
mesh = ev.to_mesh()
mesh.calc_loop_triangles()
verts = [ev.matrix_world @ v.co for v in mesh.vertices]
bvh = BVHTree.FromPolygons(verts, [tuple(t.vertices) for t in mesh.loop_triangles])
uv = mesh.uv_layers.active.data

img = bpy.data.images.load(tex_in)
w, h = img.size
px = np.empty(w * h * 4, dtype=np.float32)
img.pixels.foreach_get(px)
flat = px.reshape(-1, 4)
orig = flat.copy()
acc = np.zeros((w * h, 3), dtype=np.float64)
cnt = np.zeros(w * h)
total_marked = 0
debug = {}

for yaw_deg in (0.0, 35.0, -35.0):
    rot = mathutils.Matrix.Rotation(math.radians(yaw_deg), 3, "Z")
    direction = rot @ mathutils.Vector((0.0, 1.0, 0.0))
    tex_i = np.full((N, N), -1, dtype=np.int64)
    in_mark = np.zeros((N, N), dtype=bool)
    for r in range(N):
        z = CZ + (0.5 - (r + 0.5) / N) * SPAN
        for c in range(N):
            x = CX + ((c + 0.5) / N - 0.5) * SPAN
            origin = PIVOT + rot @ mathutils.Vector((x - CX, -2.0, z - CZ))
            loc, nor, idx, dist = bvh.ray_cast(origin, direction)
            if loc is None:
                continue
            lt = mesh.loop_triangles[idx]
            a, b, cc = (verts[i] for i in lt.vertices)
            ua, ub, uc = (uv[l].uv for l in lt.loops)
            p = mathutils.geometry.barycentric_transform(loc, a, b, cc, mathutils.Vector((ua.x, ua.y, 0)),
                                                         mathutils.Vector((ub.x, ub.y, 0)), mathutils.Vector((uc.x, uc.y, 0)))
            tx = min(w - 1, max(0, int((p.x % 1.0) * w))); ty = min(h - 1, max(0, int((p.y % 1.0) * h)))
            tex_i[r, c] = ty * w + tx
            in_mark[r, c] = any(inside(P, loc.x, loc.z) for P in MARKS)
    hit = tex_i >= 0
    albedo = np.zeros((N, N, 3), dtype=np.float32)
    albedo[hit] = orig[tex_i[hit], :3]
    lum = albedo @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    rr, gg, bb = albedo[..., 0], albedo[..., 1], albedo[..., 2]
    skin = hit & (rr > gg * 1.12) & (rr > bb * 1.2) & (lum > 0.10)       # reddish, not dark, not grey (the beard)
    skin_f = skin.astype(np.float32)
    skin_mean = box(lum * skin_f, 22) / np.maximum(box(skin_f, 22), 1e-4)
    mark = hit & in_mark & (lum < 0.62 * skin_mean)
    for _ in range(2):                                                  # the soft edge of each mark goes too
        g = mark.copy(); g[1:] |= mark[:-1]; g[:-1] |= mark[1:]; g[:, 1:] |= mark[:, :-1]; g[:, :-1] |= mark[:, 1:]
        mark = g & hit & in_mark
    # diffuse the skin in from the unmarked neighbours (screen space)
    fill = albedo.copy()
    kn = (hit & ~mark).astype(np.float32)
    fill[kn == 0] = 0.0
    for _ in range(400):
        s = sum(np.roll(np.roll(fill * kn[..., None], dy, 0), dx, 1) for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        n = sum(np.roll(np.roll(kn, dy, 0), dx, 1) for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        upd = mark & (kn == 0) & (n > 0)
        if not upd.any():
            break
        fill[upd] = s[upd] / n[upd][:, None]
        kn = np.where(upd, 1.0, kn).astype(np.float32)
    np.add.at(acc, tex_i[mark], fill[mark])
    np.add.at(cnt, tex_i[mark], 1)
    total_marked += int(mark.sum())
    debug["albedo_%d" % yaw_deg] = albedo
    debug["mark_%d" % yaw_deg] = mark
    debug["fill_%d" % yaw_deg] = np.where(mark[..., None], fill, albedo)

done = cnt > 0
flat[done, :3] = (acc[done] / cnt[done][:, None]).astype(np.float32)
# one texel of bleed round each repaired texel, so bilinear filtering and the mips do not pull the mark back in
grown = done.reshape(h, w)
ring = None
src = flat.reshape(h, w, 4).copy()
g2 = grown.copy(); g2[1:] |= grown[:-1]; g2[:-1] |= grown[1:]; g2[:, 1:] |= grown[:, :-1]; g2[:, :-1] |= grown[:, 1:]
ring = (g2 & ~grown).reshape(-1)
for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
    nb = np.roll(np.roll(grown, dy, 0), dx, 1).reshape(-1)
    sh = np.roll(np.roll(src, dy, 0), dx, 1).reshape(-1, 4)
    dark_ring = ring & nb & (flat[:, :3].mean(1) < sh[:, :3].mean(1) * 0.62)   # only where the ring texel is itself mark-dark
    flat[dark_ring, :3] = sh[dark_ring, :3]
    ring &= ~(ring & nb)
img.pixels.foreach_set(flat.reshape(-1))
img.filepath_raw = tex_out
img.file_format = "PNG"
img.save()
print("DUDE_FACE marked_px=%d texels=%d (%.3f%% of the atlas) -> %s" % (total_marked, int(done.sum()), 100.0 * done.sum() / (w * h), tex_out))
if dbg:
    np.savez_compressed(dbg + "_face.npz", **debug)
