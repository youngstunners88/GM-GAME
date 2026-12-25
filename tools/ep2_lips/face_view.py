"""Front close-ups of a rigged head in its bind pose, drawn straight from the GLB with a tenths grid (no engine, no Blender, seconds).

Usage: face_view.py OUT.png a.glb b.glb ...                    whole faces, the framing cast.py's gx, gy are read from
       face_view.py --zoom gx,gy[,span[,turn]] OUT.png a.glb   the mouth alone, the framing cast.py's `lip` points are read from
       face_view.py --shape open,wide,round ...                the lips posed as the game poses them (0-1 each)"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import Glb  # noqa: E402


def key(name):
    return (name or "").lower().replace(":", "_").replace(".", "_").replace("mixamorig_", "")


def bind_worlds(g, skin):
    """Joint name -> its bind transform in mesh space."""
    s = g.j["skins"][skin]
    ibm = g.read(s["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    return {key(g.j["nodes"][n].get("name")): (i, np.linalg.inv(ibm[i].astype(np.float64))) for i, n in enumerate(s["joints"])}


def head_frame(g, turn=0.0):
    """(head origin, right, up, forward) in mesh space; forward = away from the skull towards the face."""
    b = bind_worlds(g, 0)
    head = b["head"][1][:3, 3]
    feet = [b[k][1][:3, 3] for k in b if k.endswith("foot") or k.startswith("foot")]
    low = np.mean(feet, 0) if feet else b.get("hips", b["head"])[1][:3, 3]
    up = head - low
    axis = np.argmax(np.abs(up))
    u = np.zeros(3)
    u[axis] = np.sign(up[axis])
    left = next((b[k][1][:3, 3] for k in ("leftarm", "leftupleg", "l_arm", "arm_l", "upperarm_l") if k in b), None)
    right = next((b[k][1][:3, 3] for k in ("rightarm", "rightupleg", "r_arm", "arm_r", "upperarm_r") if k in b), None)
    side = left - right
    side = side - u * side.dot(u)
    side /= np.linalg.norm(side)
    f = np.cross(side, u)
    if turn:
        c, s = np.cos(turn), np.sin(turn)
        side, f = side * c + f * s, f * c - side * s
    return head, side, u, f / np.linalg.norm(f)


def surfaces(g):
    for m in g.j["meshes"]:
        for p in m["primitives"]:
            if "JOINTS_0" not in p["attributes"]:
                continue
            yield p


def posed(g, p, pos, shape):
    """`pos` with the lip bones at shape = (open, wide, round), the way Ep2Mouth sets them in the game."""
    b = bind_worlds(g, 0)
    if shape is None or "lipjaw" not in b:
        return pos
    j, w = g.read(p["attributes"]["JOINTS_0"]).astype(int), g.read_float(p["attributes"]["WEIGHTS_0"])
    hw = np.linalg.norm(b["lipjaw"][1][:3, 3] - b["liptop"][1][:3, 3]) / 3.06
    o, wide, rnd = shape
    a = o * JAW_ANGLE
    moves = {"lipjaw": (a, (0, 0, 0)), "liptop": (0, (0, o * .07 * hw, rnd * .10 * hw)),
             "lipleft": (0, ((wide * .12 - rnd * .5) * hw, wide * .05 * hw, rnd * .16 * hw)),
             "lipright": (0, (-(wide * .12 - rnd * .5) * hw, wide * .05 * hw, rnd * .16 * hw))}
    out = pos.astype(np.float64).copy()
    for name, (ang, off) in moves.items():
        i, d = b[name]
        r = np.eye(4)
        r[1:3, 1:3] = [[np.cos(ang), -np.sin(ang)], [np.sin(ang), np.cos(ang)]]
        r[:3, 3] = off
        m = d @ r @ np.linalg.inv(d)
        out += (pos @ m[:3, :3].T + m[:3, 3] - pos) * np.where(j == i, w, 0).sum(1)[:, None]
    return out


JAW_ANGLE = 0.2


def draw(path, size=420, span=None, centre=None, side=False, turn=0.0, g=None, shape=None, skin=None, frame=None):
    """Orthographic textured render. Returns (image, mapping) - mapping turns a pixel into (x, y) in head units (metres of the mesh)."""
    g = g or Glb(path)
    head, sx, su, sf = head_frame(g, turn)
    tall = np.ptp(np.concatenate([g.read(p["attributes"]["POSITION"]) for p in surfaces(g)]) @ su)
    if frame is not None:                              # (gx, gy, span, turn) as cast.py writes them
        if frame[3] and not turn:
            return draw(path, size, None, None, side, frame[3], g, shape, skin, frame)
        span, centre = frame[2] * tall, ((frame[0] - .5) * .15 * tall, (.045 + (.5 - frame[1]) * .15) * tall)
    span = span or tall * 0.15
    cx, cy = centre or (0.0, tall * 0.045)
    ax, dep = (sf, -sx) if side else (sx, sf)
    img = np.full((size, size, 3), 70, np.float32)
    zb = np.full((size, size), -1e9)
    for p in surfaces(g):
        pos = posed(g, p, g.read(p["attributes"]["POSITION"]), shape) - head
        idx = g.read(p["indices"]).reshape(-1, 3).astype(np.int64)
        px = ((pos @ ax - cx) / span + 0.5) * size
        py = (0.5 - (pos @ su - cy) / span) * size
        pz = pos @ dep
        tex = g.base_texture(p.get("material")) or (skin if "COLOR_0" not in p["attributes"] else None)
        col = uv = None
        if tex is None:
            fac = np.array(g.j["materials"][p["material"]].get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1, 1])[:3]) if "material" in p else np.ones(3)
            col = np.tile(fac, (len(pos), 1))
            if "COLOR_0" in p["attributes"]:
                col = col * g.read_float(p["attributes"]["COLOR_0"])[:, :3]
            col = np.power(np.clip(col, 0, 1), 1 / 2.2) * 255
        else:
            t = np.asarray(tex, np.float32)
            uv = g.read_float(p["attributes"]["TEXCOORD_0"])
        tri_x, tri_y = px[idx], py[idx]
        keep = (tri_x.max(1) > 0) & (tri_x.min(1) < size) & (tri_y.max(1) > 0) & (tri_y.min(1) < size)
        for k in np.nonzero(keep)[0]:
            a, b, c = idx[k]
            x0, x1 = int(max(0, min(px[a], px[b], px[c]))), int(min(size - 1, max(px[a], px[b], px[c]) + 1))
            y0, y1 = int(max(0, min(py[a], py[b], py[c]))), int(min(size - 1, max(py[a], py[b], py[c]) + 1))
            d = (py[b] - py[c]) * (px[a] - px[c]) + (px[c] - px[b]) * (py[a] - py[c])
            if abs(d) < 1e-9 or x1 < x0 or y1 < y0:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
            l0 = ((py[b] - py[c]) * (gx - px[c]) + (px[c] - px[b]) * (gy - py[c])) / d
            l1 = ((py[c] - py[a]) * (gx - px[c]) + (px[a] - px[c]) * (gy - py[c])) / d
            l2 = 1 - l0 - l1
            z = l0 * pz[a] + l1 * pz[b] + l2 * pz[c]
            win = zb[y0:y1 + 1, x0:x1 + 1]
            ok = (l0 >= -1e-6) & (l1 >= -1e-6) & (l2 >= -1e-6) & (z > win)
            if not ok.any():
                continue
            win[ok] = z[ok]
            if col is not None:
                rgb = l0[ok, None] * col[a] + l1[ok, None] * col[b] + l2[ok, None] * col[c]
            else:
                q = l0[ok, None] * uv[a] + l1[ok, None] * uv[b] + l2[ok, None] * uv[c]
                tx = (np.mod(q[:, 0], 1) * (t.shape[1] - 1)).astype(int)
                ty = (np.mod(q[:, 1], 1) * (t.shape[0] - 1)).astype(int)
                rgb = t[ty, tx]
            img[y0:y1 + 1, x0:x1 + 1][ok] = rgb
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)), {"span": span, "cx": cx, "cy": cy, "size": size, "tall": tall}


def grid(im, m, step=0.1):
    """Fractions of the picture (0..1) along both edges, so a mouth can be read off by eye."""
    d = ImageDraw.Draw(im)
    for i in range(1, 10):
        p = i * m["size"] // 10
        d.line([(p, 0), (p, m["size"])], fill=(0, 255, 255) if i == 5 else (0, 110, 130))
        d.line([(0, p), (m["size"], p)], fill=(0, 255, 255) if i == 5 else (0, 110, 130))
        d.text((p + 1, 1), str(i), fill=(255, 255, 0))
        d.text((1, p + 1), str(i), fill=(255, 255, 0))
    return im


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    from functools import partial
    args = sys.argv[1:]
    how = {}
    while args[0].startswith("--"):
        flag, val, args = args[0], [float(v) for v in args[1].split(",")], args[2:]
        if flag == "--shape":
            how["shape"] = tuple(val)
        elif flag == "--zoom":
            how["frame"] = (val + [.05, 0.0][len(val) - 2:])[:4]
    files = args[1:]
    size = 420
    with ProcessPoolExecutor(4) as ex:
        shots = list(ex.map(partial(draw, **how), files))
    cols = min(5, len(files))
    rows = (len(files) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * size, rows * (size + 16)))
    dr = ImageDraw.Draw(sheet)
    for i, (f, (im, m)) in enumerate(zip(files, shots)):
        x, y = i % cols * size, i // cols * (size + 16)
        sheet.paste(grid(im, m), (x, y + 16))
        dr.text((x + 3, y + 2), os.path.basename(f), fill=(255, 255, 255))
    sheet.save(args[0])
