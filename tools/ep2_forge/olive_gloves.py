#!/usr/bin/env python3
"""Give the gloves scanned into a weapon the leather of Lil Blunt's own glove (lil_blunt_gun_hand.glb).

Some weapons are one scan of gun, gloves, bracer and arm. This finds the glove triangles (a graph cut over colour, facing and the boxes
in GUNS), gives them their own surface "LilBluntGlove" with his glove's roughness and metal, and recolours only their texels: brightness
follows his leather's own spread, tint is his leather's tint at that brightness. Shape, creases, gun, bracer and arm keep every value.
Run it again after replacing one of the models; a model that already has the surface keeps its triangles.

  python3 tools/ep2_forge/olive_gloves.py [name ...] [--check]        # numpy scipy pillow opencv-python-headless
--check prints each glove's colour distance from his leather and changes nothing.
"""
import io
import json
import os
import struct
import sys

import cv2
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import breadth_first_order, connected_components, maximum_flow
from scipy.spatial import cKDTree

EP2 = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "src/episode2/")
HIS = EP2 + "extras/armory/lil_blunt_gun_hand.glb"
SURFACE = "LilBluntGlove"
HIS_HAND_X = 0.06          # his glove's model: everything this side of it is hand, the bracer starts further back


def B(*a):
    """A box: x0, x1, y0, y1, z0, z1 in the model's metres."""
    return np.array(a, float).reshape(3, 2)


# hands: where a glove can be, with the plane through the gap between glove and bracer (`side` is a point of the hand).
# one_surface: recoloured in place, his roughness and metal written into the model's own map. yes / no: sure samples the colours are learned from. force / never: always / never glove. drop: loose pieces of gun and bracer, by triangle count. skin: how near the plane is bare wrist.
GUNS = {
    "winchester_1886": {
        "path": EP2 + "assets/weapons/winchester_1886_founder.glb",
        "hands": [{"box": B(-.12, .07, .03, .24, -.54, -.285)},
                  {"box": B(-.12, .24, .05, .32, -.12, .23), "side": (.05, .17, .08),
                   "plane": [(0.083, 0.16, -0.123), (0.123, 0.06, -0.023), (0.193, 0.185, -0.033), (0.198, 0.08, 0.037)]}],
        "yes": [B(.02, .07, .14, .22, -.53, -.48), B(-.11, -.03, .06, .16, -.50, -.34), B(.06, .15, .15, .24, .05, .12),
                B(-.1, -.045, .12, .2, .03, .16), B(.03, .1, .24, .31, .15, .215)],
        "no": [B(-.05, .03, .17, .35, -.44, -.36), B(-.06, .04, .2, .34, -.3, -.03), B(-.06, .028, .24, .34, -.02, .7),
               B(.1, .4, -.05, .06, -.2, .1), B(-.1, .07, .21, .35, -.54, -.28)],
        "force": [B(.047, .24, .05, .32, -.12, .23), B(-.12, .24, .05, .186, -.12, .23), B(-.12, .24, .05, .192, -.03, .23), B(.043, .24, .05, .315, -.03, .23),
                  B(-.12, .24, .05, .204, .06, .23),
                  B(-.12, -.060, .05, .32, -.12, .23), B(-.12, .07, .03, .145, -.54, -.40), B(-.12, -.05, .03, .21, -.54, -.482), B(-.12, .07, .03, .24, -.54, -.504),
                  B(-.12, -.034, .03, .152, -.42, -.285), B(-.12, .07, .105, .16, -.345, -.285), B(.036, .07, .03, .22, -.54, -.46)],
        "never": [B(-.075, .03, .165, .26, -.475, -.36), B(-.045, .028, .15, .3, -.496, -.36)],
        "drop": [578, 632, 672, 2797, 270, 246, 234, 228], "skin": .026, "flecks": 120},
    "winchester_1887": {
        "path": EP2 + "extras/armory/meshy/lever_shotgun.glb",
        "hands": [{"box": B(-.09, .07, -.18, -.035, -.43, -.145)},
                  {"box": B(-.12, .12, -.18, .016, .03, .246), "side": (0, -.08, .13),
                   "plane": [(.09, -.115, .06), (.09, -.155, .17), (-.06, -.165, .10)]}],
        "yes": [B(.045, .07, -.11, -.05, -.33, -.28), B(-.09, -.045, -.12, -.05, -.36, -.2), B(-.11, -.055, -.14, -.03, .07, .2),
                B(.045, .09, -.09, -.03, .1, .19)],
        "no": [B(-.05, .05, -.03, .05, -.4, -.0), B(-.05, .04, -.02, .05, 0, .5), B(-.02, .045, -.08, -.03, -.27, -.23),
               B(-.1, .18, -.4, -.2, -.1, .3)],
        "force": [B(-.1, .07, -.18, -.035, -.43, -.365), B(-.09, .06, -.18, -.13, -.43, -.285), B(.054, .12, -.18, .013, .03, .236),
                  B(-.12, -.056, -.18, .013, .03, .236), B(-.12, .12, -.18, -.085, .03, .236), B(-.12, -.045, -.125, -.045, -.43, -.2),
                  B(.008, .12, -.05, .016, .2, .246)],
        "skin": .020, "flecks": 120},
    "mp18": {
        "path": EP2 + "extras/armory/meshy/mp18_drum.glb",
        "hands": [{"box": B(-.09, .06, -.09, .035, -.37, -.195)},
                  {"box": B(-.11, .09, -.14, .06, -.05, .165), "side": (0, -.05, .08),
                   "plane": [(.08, -.083, -.015), (.08, -.125, .068), (-.05, -.10, -.045), (-.05, -.135, .045)]}],
        "yes": [B(.03, .06, -.02, .03, -.36, -.31), B(-.08, -.03, -.06, .03, -.34, -.22), B(-.1, -.05, -.07, -.01, .0, .13),
                B(.05, .08, -.05, .0, .03, .12)],
        "no": [B(-.04, .05, -.015, .09, -.3, -.02), B(-.05, .05, .03, .09, -.4, .02), B(-.05, .05, .03, .09, .1, .5),
               B(-.1, .2, -.35, -.17, -.2, .1), B(-.12, .02, .09, .2, -.2, 0)],
        "force": [B(-.11, .09, -.14, -.036, -.05, .165), B(-.11, -.056, -.14, .06, -.05, .165), B(.057, .09, -.14, .06, -.05, .165)],
        "skin": .022},
    "thompson": {
        "path": EP2 + "extras/armory/meshy/thompson_gold.glb",
        "hands": [{"box": B(-.12, .04, -.16, -.04, -.26, -.08)}, {"box": B(-.05, .04, -.075, -.03, -.085, -.035)},
                  {"box": B(-.11, .08, -.16, .012, .02, .195), "side": (-.02, -.06, .12),
                   "plane": [(.075, -.085, .04), (.075, -.112, .13), (-.02, -.138, .03), (-.02, -.162, .12)]}],
        "yes": [B(-.12, -.055, -.13, -.06, -.21, -.1), B(-.02, -.0, -.063, -.046, -.064, -.044), B(-.11, -.055, -.1, -.01, .08, .18),
                B(.02, .06, -.07, -.03, .08, .14)],
        "no": [B(-.07, .04, -.02, .05, -.3, .05), B(-.06, .02, -.0, .03, .05, .5), B(-.12, .0, -.17, -.05, -.4, -.27),
               B(-.05, .03, -.1, -.05, -.35, -.25), B(-.05, .3, -.35, -.21, -.1, .2), B(-.02, .0, -.13, -.08, -.165, -.15)],
        "force": [B(-.11, .08, -.16, -.06, .02, .195), B(-.11, -.056, -.16, .012, .02, .195)]},
    "pickaxe": {
        "path": EP2 + "extras/armory/showcase/war_pick_held.glb",
        "hands": [{"box": B(.07, .29, .11, .30, -.10, .11), "side": (.15, .2, 0),
                   "plane": [(.285, .245, .0), (.262, .165, .03), (.232, .12, .02), (.248, .15, -.085)]}],
        "yes": [B(.085, .11, .17, .22, 0, .1), B(.14, .24, .2, .29, -.06, .03), B(.12, .2, .13, .18, .06, .1), B(.15, .23, .13, .2, -.06, -.02)],
        "no": [B(-.6, .08, .25, .9, -.2, .2), B(.2, .262, .13, .19, .03, .075), B(.28, .36, .1, .24, -.11, .03), B(.38, .6, 0, .2, -.2, .1)],
        "one_surface": True},          # Ep2Viewmodel takes this model apart as a single surface
}


class Glb:
    def __init__(self, path):
        raw = open(path, "rb").read()
        n = struct.unpack("<I", raw[12:16])[0]
        self.beside = {}
        self.path, self.j, self.bin = path, json.loads(raw[20:20 + n]), bytearray(raw[28 + n:])
        prims = self.j["meshes"][0]["primitives"]
        self.pos, self.uv = (self.read(prims[0]["attributes"][k]) for k in ("POSITION", "TEXCOORD_0"))
        self.tris = [self.read(p["indices"]).reshape(-1, 3).astype(int) for p in prims]
        mats = self.j["materials"]
        self.glove_prim = next((i for i, p in enumerate(prims) if mats[p["material"]]["name"] == SURFACE), None)
        self.mat = mats[prims[0]["material"]]
        self.pbr = self.mat["pbrMetallicRoughness"]
        self.atlas = self.picture("baseColorTexture")

    def image(self, slot):
        return self.j["images"][self.j["textures"][self.pbr.get(slot, self.mat.get(slot))["index"]]["source"]]

    def picture(self, slot):
        v = self.j["bufferViews"][self.image(slot)["bufferView"]]
        at = v.get("byteOffset", 0)
        return np.array(Image.open(io.BytesIO(bytes(self.bin[at:at + v["byteLength"]]))).convert("RGB"))

    def set_picture(self, slot, pixels):
        im, buf = self.image(slot), io.BytesIO()
        kind = im["mimeType"].split("/")[1]
        Image.fromarray(pixels).save(buf, kind.upper(), **({"quality": 92, "subsampling": 0} if kind == "jpeg" else {"optimize": True}))
        im["bufferView"] = self.add_view(buf.getvalue())
        # Godot loads the copy it extracted beside the model, and does not renew it by itself
        beside = "%s_%s.%s" % (self.path[:-4], im["name"], "jpg" if kind == "jpeg" else kind)
        if os.path.exists(beside):
            self.beside[beside] = buf.getvalue()

    def read(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        t = {5126: "f4", 5123: "u2", 5125: "u4"}[a["componentType"]]
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(bytes(self.bin), "<" + t, a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)

    def add_view(self, data):
        self.bin += b"\0" * (-len(self.bin) % 4)
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)})
        self.bin += data
        return len(self.j["bufferViews"]) - 1

    def save(self):
        """Repack so that replaced data leaves no dead bytes in the file."""
        for path, data in self.beside.items():
            open(path, "wb").write(data)
        used = {a["bufferView"] for a in self.j["accessors"]} | {i["bufferView"] for i in self.j["images"]}
        out, views, moved = bytearray(), [], {}
        for i, v in enumerate(self.j["bufferViews"]):
            if i not in used:
                continue
            out += b"\0" * (-len(out) % 4)
            at = v.get("byteOffset", 0)
            moved[i] = len(views)
            views.append({**v, "byteOffset": len(out)})
            out += self.bin[at:at + v["byteLength"]]
        for x in self.j["accessors"] + self.j["images"]:
            x["bufferView"] = moved[x["bufferView"]]
        out += b"\0" * (-len(out) % 4)
        self.j["bufferViews"], self.j["buffers"] = views, [{"byteLength": len(out)}]
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        with open(self.path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(out)))
            f.write(struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(out), b"BIN\0") + out)


def lab(rgb):
    return cv2.cvtColor(np.asarray(rgb, "f4").reshape(1, -1, 3) / 255, cv2.COLOR_RGB2LAB)[0]


def rgb8(l):
    return np.clip(np.round(cv2.cvtColor(np.asarray(l, "f4").reshape(1, -1, 3), cv2.COLOR_LAB2RGB)[0] * 255), 0, 255).astype(np.uint8)


def texels(g, tri, n=16):
    """n colours from inside every triangle."""
    b = np.random.default_rng(0).dirichlet([1, 1, 1], n)
    at = np.einsum("sk,tkc->tsc", b, g.uv[tri])
    h, w, _ = g.atlas.shape
    return g.atlas[(at[..., 1] * h).astype(int) % h, (at[..., 0] * w).astype(int) % w].astype(float)


def area(g, tri):
    return np.linalg.norm(np.cross(g.pos[tri[:, 1]] - g.pos[tri[:, 0]], g.pos[tri[:, 2]] - g.pos[tri[:, 0]]), axis=1) / 2


def by_surface(g, tri, n=60000):
    """Lab colours of a surface as the eye meets them: every square centimetre counts the same."""
    a = area(g, tri)
    pick = np.random.default_rng(1).choice(len(tri), n, p=a / a.sum())
    return lab(texels(g, tri, 1 if n > 4 * len(tri) else 4)[pick, 0])


def his_leather():
    g = Glb(HIS)
    tri = np.concatenate(g.tris)
    c = by_surface(g, tri[g.pos[tri].mean(1)[:, 0] < HIS_HAND_X])
    # his hand's scan has flecks of the gold gun and the brass studs in it
    return c[(c[:, 1] < 3) & (c[:, 2] > 3) & (np.arctan2(c[:, 2], c[:, 1]) > np.radians(80))]


def pieces(t, m):
    g = coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (m, m))
    lab_ = connected_components(g, directed=False)[1][t[:, 0]]
    return lab_, np.bincount(lab_)[lab_]


def find_glove(g, spec):
    tri = g.tris[0]
    n = len(tri)
    mid = g.pos[tri].mean(1)
    size = area(g, tri)
    face = np.cross(g.pos[tri[:, 1]] - g.pos[tri[:, 0]], g.pos[tri[:, 2]] - g.pos[tri[:, 0]]) / (2 * size[:, None] + 1e-15)
    _, weld = np.unique(np.round(g.pos, 5), axis=0, return_inverse=True)
    weld = weld.reshape(-1)[tri]
    points = weld.max() + 1
    piece_size = pieces(weld, points)[1]
    own = lab(np.median(texels(g, tri), 1))
    far, near = cKDTree(mid).query(mid, 24)
    alike = (np.einsum("fkc,fc->fk", face[near], face) > .4) & (far < .008)
    wt = alike * (size[near] + 1e-9)
    smooth = (own[near] * wt[..., None]).sum(1) / wt.sum(1)[:, None]

    def inside(boxes):
        return np.any([((mid >= b[:, 0]) & (mid <= b[:, 1])).all(1) for b in boxes], axis=0) if boxes else np.zeros(n, bool)
    can, depth = np.zeros(n, bool), np.full(n, 1.)
    for h in spec["hands"]:
        a = inside([h["box"]])
        if "plane" in h:
            p = np.array(h["plane"])
            out = np.linalg.svd(p - p.mean(0))[2][2]
            out *= np.sign((np.array(h["side"]) - p.mean(0)) @ out)
            d = (mid - p.mean(0)) @ out
            a &= d > 0
            depth[a] = d[a]
        can |= a
    feat = np.c_[own * .5, smooth * [.6, 1.5, 1.5]]
    yes = inside(spec["yes"]) & can
    no = inside(spec["no"]) & ~yes
    to_yes, to_no = (cKDTree(feat[k]).query(feat, 15)[0].mean(1) for k in (yes, no))
    vote = np.clip((to_no - to_yes) / (to_no + to_yes + 1e-6) * 6, -5, 5)
    arm = (smooth[:, 1] < -9) & (smooth[:, 2] > 9)
    vote[arm] = -5
    vote[inside(spec.get("force")) & can & (~arm | (depth < .9) & (depth > spec.get("skin", .014)))] = 300
    dropped = np.isin(piece_size, spec.get("drop", []))
    never = inside(spec.get("never"))
    vote[never] = -300
    vote[dropped] = -300
    can &= ~dropped & ~never
    for_, against = np.where(vote > 0, vote, 0), np.where(vote < 0, -vote, 0)
    for_[~can], against[~can] = 0, 1000
    i, j = np.repeat(np.arange(n), 23), near[:, 1:].reshape(-1)
    keep = alike[:, 1:].reshape(-1)
    i, j = i[keep], j[keep]
    pull = .4 * np.exp(-np.linalg.norm(smooth[i] - smooth[j], axis=1) / 8)
    s, t = n, n + 1
    m = coo_matrix((np.r_[pull, pull, for_, against] * 1000, (np.r_[i, j, np.full(n, s), np.arange(n)], np.r_[j, i, np.arange(n), np.full(n, t)])),
                   (n + 2, n + 2)).tocsr().astype(np.int32)
    left = m - maximum_flow(m, s, t).flow
    left.data[left.data < 0] = 0
    left.eliminate_zeros()
    glove = np.zeros(n + 2, bool)
    glove[breadth_first_order(left, s, return_predecessors=False)] = True
    glove = glove[:n]
    if "flecks" in spec:      # loose spots of leather on the gun
        ix = np.flatnonzero(glove)
        glove[ix[pieces(weld[ix], points)[1] < spec["flecks"]]] = False
    for _ in range(3):        # pinholes in the glove
        glove |= can & ~arm & (glove[near[:, :13]].mean(1) > .7)
    return glove


def glove_texels(g, glove_tri, others, h, w, fine=4):
    """Texels that show the glove: most of what covers one is glove, or it lies in empty atlas within two texels of the glove."""
    cover = []
    for tris in (glove_tri, others):
        img = np.zeros((h * fine, w * fine), np.uint8)
        for t in tris:
            cv2.fillConvexPoly(img, np.round((g.uv[t] % 1.0) * [w, h] * fine * 16 - 8).astype(np.int32), 1, shift=4)
        cover.append(img.reshape(h, fine, w, fine).sum((1, 3)))
    mine = (cover[0] > 0) & (cover[0] >= cover[1])
    return mine | ((cv2.dilate(mine.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0) & (cover[1] == 0))


def recolour(g, glove_tri, mine, his):
    """The glove's texels in his leather: brightness by rank, tint by brightness."""
    have = lab(g.atlas[mine])
    ranks = np.linspace(0, .98, 257)          # the last two in a hundred are glints off studs, not leather
    bright = np.interp(have[:, 0], np.quantile(by_surface(g, glove_tri)[:, 0], ranks) + np.arange(257) * 1e-6, np.quantile(his[:, 0], ranks))
    edges = np.quantile(his[:, 0], np.linspace(0, 1, 25))
    bins = np.clip(np.searchsorted(edges, his[:, 0]) - 1, 0, 23)
    at = [np.median(his[bins == b, 0]) for b in range(24)]
    tint = [np.interp(bright, at, [np.median(his[bins == b, c]) for b in range(24)]) for c in (1, 2)]
    atlas = g.atlas.copy()
    atlas[mine] = rgb8(np.c_[bright, tint[0], tint[1]])
    return atlas


def apart(g, tri, his):
    """Colour distance (Lab) between the middle of two leathers."""
    return float(np.linalg.norm(np.median(by_surface(g, tri), 0) - np.median(his, 0)))


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(GUNS)
    his = his_leather()
    print("his leather: Lab %s  rgb %s" % (np.median(his, 0).round(1), rgb8(np.median(his, 0))[0]))
    his_mat = Glb(HIS).j["materials"][0]["pbrMetallicRoughness"]
    for name in names:
        spec = GUNS[name]
        g = Glb(spec["path"])
        first = g.glove_prim is None
        if first:
            found = find_glove(g, spec)
            tri, others = g.tris[0][found], g.tris[0][~found]
        else:
            tri, others = g.tris[g.glove_prim], np.concatenate([t for i, t in enumerate(g.tris) if i != g.glove_prim])
        before = apart(g, tri, his)
        if "--check" in sys.argv:
            print("%s: %d glove triangles, %.1f from his leather%s" % (name, len(tri), before, "" if not first else " (one surface)"))
            continue
        g.atlas = recolour(g, tri, glove_texels(g, tri, others, *g.atlas.shape[:2]), his)
        g.set_picture("baseColorTexture", g.atlas)
        if spec.get("one_surface"):
            shine = g.picture("metallicRoughnessTexture")
            shine[glove_texels(g, tri, others, *shine.shape[:2])] = [255, round(his_mat["roughnessFactor"] * 255), round(his_mat["metallicFactor"] * 255)]
            g.set_picture("metallicRoughnessTexture", shine)
        elif first:
            prims, mats, acc = g.j["meshes"][0]["primitives"], g.j["materials"], g.j["accessors"]
            leather = json.loads(json.dumps(mats[prims[0]["material"]]))
            leather["name"] = SURFACE
            leather.pop("emissiveTexture", None)
            leather.pop("emissiveFactor", None)
            leather["pbrMetallicRoughness"] = {"baseColorTexture": g.pbr["baseColorTexture"],
                                               "metallicFactor": his_mat["metallicFactor"], "roughnessFactor": his_mat["roughnessFactor"]}
            mats.append(leather)
            prims.append({**prims[0], "material": len(mats) - 1})
            for p, t in zip(prims, (others, tri)):
                acc.append({"bufferView": g.add_view(t.astype("<u4").tobytes()), "componentType": 5125, "count": t.size, "type": "SCALAR"})
                p["indices"] = len(acc) - 1
            _drop_unused_accessors(g.j)
        g.save()
        print("%s: %d glove triangles, %.1f -> %.1f from his leather, %d bytes" % (name, len(tri), before, apart(Glb(spec["path"]), tri, his), os.path.getsize(spec["path"])))


def _drop_unused_accessors(j):
    prims = [p for m in j["meshes"] for p in m["primitives"]]
    used = sorted({p["indices"] for p in prims} | {a for p in prims for a in p["attributes"].values()})
    to = {a: i for i, a in enumerate(used)}
    j["accessors"] = [j["accessors"][a] for a in used]
    for p in prims:
        p["indices"] = to[p["indices"]]
        p["attributes"] = {k: to[v] for k, v in p["attributes"].items()}


if __name__ == "__main__":
    main()
