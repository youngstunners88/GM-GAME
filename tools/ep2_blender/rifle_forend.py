"""The Winchester's fore-end, barrel and magazine tube, closed (skill ep2-founder-weapon-glb).

The founder's scan is torn there: the wood is cracked open on the right side and the gap between barrel and magazine tube is a ragged
web. close(ob) adds, inside the SAME mesh and material, a wooden sleeve from the receiver to the barrel band and two tapered steel tubes
from the band to the muzzle, each a millimetre proud of the scan's own measured section, textured from the rifle's own clean wood and
barrel patches. No face is deleted; scan vertices that would poke out between the tubes are drawn inside them.
Frame: game (x right, y up, z to the muzzle), metres; Blender holds it as (x, -z, y).
"""
import math

import bmesh
import numpy as np
from mathutils import Vector

ATLAS = 2048.0
WOOD = (692, 779, 774, 819)       # clean fore-end grain in the albedo: x0, x1, y0, y1 (pixels, y down); grain runs along x
STEEL = (470, 630, 831, 846)      # clean barrel steel
PROUD = 0.0018
AROUND = 2.0                      # the steel patch runs highlight -> shade once from the top of a tube to its underside
# half section of the wood about its own centre line: (height, half width)
SECTION = [(0.3190, 0.0270), (0.3120, 0.0350), (0.3050, 0.0430), (0.2960, 0.0490), (0.2860, 0.0520), (0.2740, 0.0530), (0.2620, 0.0528), (0.2500, 0.0510),
           (0.2390, 0.0475), (0.2280, 0.0415), (0.2180, 0.0320), (0.2105, 0.0190), (0.2075, 0.0)]
SLEEVE_Z = (-0.018, 0.290)        # tucked into the receiver ring at one end and the barrel band at the other
# the underside of the barrel band: (height, half width)
BELLY = [(0.2620, 0.0405), (0.2500, 0.0410), (0.2400, 0.0375), (0.2325, 0.0280), (0.2285, 0.0150), (0.2275, 0.0)]
BELLY_Z = (0.288, 0.326)
# (z, centre x, centre y, radius)
BARREL = [(0.318, -0.0065, 0.2985, 0.0360), (0.40, -0.0040, 0.3020, 0.0320), (0.50, -0.0020, 0.3080, 0.0265), (0.60, 0.0, 0.3115, 0.0235), (0.645, 0.0, 0.3125, 0.0232)]
MAGAZINE = [(0.318, -0.0120, 0.2670, 0.0260), (0.40, -0.0110, 0.2670, 0.0250), (0.50, -0.0050, 0.2690, 0.0222), (0.60, 0.0, 0.2700, 0.0195), (0.650, 0.0, 0.2700, 0.0175)]


def _fold(t):
    t = t % 2.0
    return 2.0 - t if t > 1.0 else t


def _uv(patch, along, across):
    x0, x1, y0, y1 = patch
    return ((x0 + (x1 - x0) * _fold(along)) / ATLAS, 1.0 - (y0 + (y1 - y0) * _fold(across)) / ATLAS)


def _at(rows, z):
    r = np.array(rows)
    return [float(np.interp(z, r[:, 0], r[:, i])) for i in (1, 2, 3)]


def _skin(bm, uv, rings, patch, closed):
    """rings: [(along, [(across, (x, y, z)), ...])]. Quads between rings; both ends are closed with a fan."""
    vs = [[bm.verts.new((p[0], -p[2], p[1])) for _, p in ring] for _, ring in rings]
    n = len(vs[0])

    def put(face, coords):
        face.smooth = True
        for loop, c in zip(face.loops, coords):
            loop[uv].uv = _uv(patch, *c)
    for i in range(len(rings) - 1):
        for k in range(n if closed else n - 1):
            q = (k + 1) % n
            wrap = 1.0 if q == 0 else 0.0
            a0, a1 = rings[i][0], rings[i + 1][0]
            c0, c1 = rings[i][1][k][0], rings[i][1][q][0] + wrap * AROUND
            put(bm.faces.new((vs[i][k], vs[i][q], vs[i + 1][q], vs[i + 1][k])), ((a0, c0), (a0, c1), (a1, c1), (a1, c0)))
    for i, flip in ((0, True), (len(rings) - 1, False)):
        mid = sum((v.co for v in vs[i]), Vector()) / n
        c = bm.verts.new(mid)
        for k in range(n):
            q = (k + 1) % n
            tri = (vs[i][q], vs[i][k], c) if flip else (vs[i][k], vs[i][q], c)
            ang = [(0.1, 0.05 * k), (0.1, 0.05 * k + 0.05), (0.3, 0.05 * k)]
            put(bm.faces.new(tri), ang)


def _tube(bm, uv, rows, sides=28):
    rings = []
    for z in np.linspace(rows[0][0], rows[-1][0], 12):
        x, y, r = _at(rows, z)
        r += PROUD
        rings.append(((z - rows[0][0]) / 0.33, [(AROUND * k / sides, (x + r * math.sin(math.tau * k / sides), y + r * math.cos(math.tau * k / sides), float(z)))
                                                for k in range(sides)]))
    _skin(bm, uv, rings, STEEL, True)


def _centre(z):
    return float(np.interp(z, (0.03, 0.24), (-0.0105, -0.0058)))


def _half_width(z):
    return float(np.interp(z, (SLEEVE_Z[0], 0.004), (0.90, 1.0)))


def _trough(bm, uv, section, span, patch, tile, rings_n):
    """An open-topped shell of `section` mirrored about the centre line, running along `span`."""
    girth = [0.0]
    for (y0, w0), (y1, w1) in zip(section, section[1:]):
        girth.append(girth[-1] + math.hypot(y1 - y0, w1 - w0))
    half = [(g, y - (PROUD if w < 0.03 and y < 0.25 else 0.0), w) for g, (y, w) in zip(girth, section)]
    rings = []
    for z in np.linspace(span[0], span[1], rings_n):
        cx, s = _centre(z), _half_width(z)
        ring = [(g / tile[1], (cx - (w + PROUD) * s, y, float(z))) for g, y, w in half]
        ring += [((2.0 * girth[-1] - g) / tile[1], (cx + (w + PROUD) * s, y, float(z))) for g, y, w in half[:-1][::-1]]
        rings.append(((z - span[0]) / tile[0], ring))
    _skin(bm, uv, rings, patch, False)


def _albedo(ob):
    import bpy
    img = next(i for i in bpy.data.images if i.name.startswith("Image_0"))
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(h, w, 4)


def close(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    uv = bm.loops.layers.uv.active
    moved = 0
    for v in bm.verts:
        z = -v.co.y
        if not 0.352 < z < 0.642 or v.co.z < 0.225:
            continue
        best = None
        for rows in (BARREL, MAGAZINE):
            x, y, r = _at(rows, z)
            d = math.hypot(v.co.x - x, v.co.z - y)
            if best is None or d - r < best[0]:
                best = (d - r, x, y, r, d)
        out, x, y, r, d = best
        if 0.0 < out < 0.03:
            k = r * 0.97 / d
            v.co.x = x + (v.co.x - x) * k
            v.co.z = y + (v.co.z - y) * k
            moved += 1
    px = _albedo(ob)
    ys = [s[0] for s in SECTION][::-1]
    ws = [s[1] for s in SECTION][::-1]
    for v in bm.verts:
        z = -v.co.y
        if not 0.0 < z < 0.284 or not 0.2075 < v.co.z < 0.318 or not v.link_loops:
            continue
        side = v.co.x - _centre(z)
        out = abs(side) - float(np.interp(v.co.z, ys, ws))
        if not -0.002 < out < 0.007:
            continue
        t = v.link_loops[0][uv].uv
        c = px[int((t.y % 1.0) * px.shape[0]) % px.shape[0], int((t.x % 1.0) * px.shape[1]) % px.shape[1]]
        if c[0] > c[1] * 1.12:                      # wood, not the glove's olive
            v.co.x -= math.copysign(out + 0.004, side)
            moved += 1
    before = len(bm.faces)
    _tube(bm, uv, BARREL)
    _tube(bm, uv, MAGAZINE)
    _trough(bm, uv, SECTION, SLEEVE_Z, WOOD, (0.085, 0.040), 12)
    _trough(bm, uv, BELLY, BELLY_Z, STEEL, (0.33, 0.05), 3)
    print("fore-end closed: %d faces added, %d scan vertices drawn in" % (len(bm.faces) - before, moved))
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()
