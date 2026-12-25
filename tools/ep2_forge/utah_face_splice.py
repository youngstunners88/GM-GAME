#!/usr/bin/env python3
"""Put the rebuilt Utah mesh (from tools/ep2_blender/rebuild_utah_face.py) into the game GLB.

The game GLB keeps its nodes, skeleton, inverse binds, clips and body textures. Its mesh is replaced by the rebuilt one:
the body primitive uses the game's body material, the face primitive gets a material of its own with the baked maps.
Joint indices are remapped by bone name, so the skin and the clips stay as they are.

    python3 tools/ep2_forge/utah_face_splice.py game.glb new_mesh.glb face_dir out.glb
    python3 tools/ep2_forge/utah_face_splice.py --check out.glb
    python3 tools/ep2_forge/utah_face_splice.py --unleak out.glb      (takes stray head weight off the hands and body, in place)

Needs numpy and pillow.
"""
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

FACE_ALBEDO_PX = 1024
FACE_NORMAL_PX = 512
JPEG_Q = 86
HEAD_BONE = "mixamorig:Head"
NECK_BLEND = (1.55, 1.65)   # behind the face, skin turns from the neck to the head over this height (m)
FRONT_Z = 0.02              # in front of this the face (jaw, beard, nose) is rigid to the head
MAX_FACE_STRETCH = 0.01    # no face edge may stretch or shrink more than this (m) in any clip
CORE_Z, CORE_HALF_X = 0.05, 0.09   # the jaw and beard in front of the throat: face whatever their colour
SMOOTH_BAND = (1.45, 1.66)   # head weight is faded over this height (m) ...
SMOOTH_ROUNDS = 25
OFF_NECK_X = 0.25            # further out than this is shoulder, arm or hand
PIN_Z, PIN_HALF_X, PIN_Y = 0.08, 0.07, 1.55   # ... except the front of the jaw, which stays on the head
SKIN_LUM = 0.35             # baked face colour at least this bright is skin, beard or glasses; darker is the collar
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
CT_OF = {np.dtype(v): k for k, v in CT.items()}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
TYPE_OF = {v: k for k, v in NC.items()}


def load(path):
    d = Path(path).read_bytes()
    n = struct.unpack_from("<I", d, 12)[0]
    return json.loads(d[20:20 + n]), d[28 + n:]


def read(doc, blob, i):
    a = doc["accessors"][i]
    bv = doc["bufferViews"][a["bufferView"]]
    dt = np.dtype(CT[a["componentType"]])
    c = NC[a["type"]]
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", 0)
    if stride and stride != dt.itemsize * c:
        raw = np.frombuffer(blob, np.uint8, stride * a["count"], off).reshape(a["count"], stride)[:, :dt.itemsize * c]
        x = raw.copy().view(dt).reshape(a["count"], c)
    else:
        x = np.frombuffer(blob, dt, a["count"] * c, off).reshape(a["count"], c).copy()
    if a.get("normalized"):
        x = x.astype(np.float32) / np.iinfo(dt).max
    return x


def image_bytes(doc, blob, i):
    bv = doc["bufferViews"][doc["images"][i]["bufferView"]]
    o = bv.get("byteOffset", 0)
    return blob[o:o + bv["byteLength"]]


class Packer:
    def __init__(self):
        self.blob = bytearray()
        self.views = []
        self.accessors = []

    def _view(self, data, target=None):
        while len(self.blob) % 4:
            self.blob.append(0)
        v = {"buffer": 0, "byteOffset": len(self.blob), "byteLength": len(data)}
        if target:
            v["target"] = target
        self.blob += data
        self.views.append(v)
        return len(self.views) - 1

    def array(self, x, target=None, minmax=False, normalized=False):
        x = np.ascontiguousarray(x)
        a = {"bufferView": self._view(x.tobytes(), target), "componentType": CT_OF[x.dtype], "count": int(x.shape[0]),
             "type": "SCALAR" if x.ndim == 1 else TYPE_OF[x.shape[1]]}
        if normalized:
            a["normalized"] = True
        if minmax:
            a["min"] = [float(v) for v in x.min(0)]
            a["max"] = [float(v) for v in x.max(0)]
        self.accessors.append(a)
        return len(self.accessors) - 1

    def copy_accessor(self, doc, blob, i):
        """Copy an accessor's bytes unchanged (quantized and normalized data stay exact)."""
        a = dict(doc["accessors"][i])
        bv = doc["bufferViews"][a["bufferView"]]
        size = np.dtype(CT[a["componentType"]]).itemsize * NC[a["type"]]
        stride = bv.get("byteStride", 0) or size
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        rows = np.frombuffer(blob, np.uint8, stride * (a["count"] - 1) + size, off)
        data = b"".join(bytes(rows[k * stride:k * stride + size]) for k in range(a["count"])) if stride != size else bytes(rows)
        a["bufferView"] = self._view(data)
        a.pop("byteOffset", None)
        self.accessors.append(a)
        return len(self.accessors) - 1

    def image(self, data):
        return self._view(bytes(data))


def jpeg(img, px):
    out = io.BytesIO()
    img.convert("RGB").resize((px, px), Image.LANCZOS).save(out, "JPEG", quality=JPEG_Q, optimize=True)
    return out.getvalue()


def smooth_head_weight(prims, shared, rounds=SMOOTH_ROUNDS):
    """Fade the head weight over the jaw line and neck so a turned head bends the skin instead of tearing it.

    The front of the face stays pinned to the head; points above the band keep their weight.
    """
    key = lambda p: tuple(np.round(p, 5))
    keys = list(shared.keys() | {key(p) for pr in prims for p in pr["pos"]})
    at = {k: i for i, k in enumerate(keys)}
    pos = np.array(keys, np.float32)
    h = np.array([shared.get(k, 0.0) for k in keys], np.float32)
    nbr = [set() for _ in keys]
    for pr in prims:
        ids = np.array([at[key(p)] for p in pr["pos"]])
        for a, b, c in ids[pr["idx"].reshape(-1, 3)]:
            nbr[a].update((b, c))
            nbr[b].update((a, c))
            nbr[c].update((a, b))
    y, z, x = pos[:, 1], pos[:, 2], pos[:, 0]
    free = (y > SMOOTH_BAND[0]) & (y < SMOOTH_BAND[1]) & ~((z > PIN_Z) & (np.abs(x) < PIN_HALF_X) & (y > PIN_Y))
    idx = np.flatnonzero(free)
    for _ in range(rounds):
        h[idx] = np.array([np.mean(h[list(nbr[i])]) if nbr[i] else h[i] for i in idx], np.float32)
    for k, i in at.items():
        shared[k] = float(h[i])


def face_to_head(prims, head, face_albedo):
    """Make the face rigid to the head bone: jaw, beard and nose in front, a neck blend behind, the collar untouched.

    prims: list of dicts with pos, uv, jo, we and is_face. Points shared by the face and the body get the same weights.
    """
    img = np.asarray(face_albedo.convert("RGB"), dtype=np.float32) / 255.0
    key = lambda p: tuple(np.round(p, 5))
    shared = {}
    for pr in prims:
        if not pr["is_face"]:
            continue
        px = np.clip((pr["uv"] * [img.shape[1] - 1, img.shape[0] - 1]).astype(int), 0, img.shape[0] - 1)
        lum = img[px[:, 1], px[:, 0]] @ np.array([0.299, 0.587, 0.114], np.float32)
        y, z = pr["pos"][:, 1], pr["pos"][:, 2]
        blend = np.clip((y - NECK_BLEND[0]) / (NECK_BLEND[1] - NECK_BLEND[0]), 0.0, 1.0)
        h = np.where(z > FRONT_Z, 1.0, blend)
        core = (z > CORE_Z) & (np.abs(pr["pos"][:, 0]) < CORE_HALF_X)
        h = np.where(core | (lum >= SKIN_LUM) | (y >= NECK_BLEND[0] + 0.05), h, 0.0)
        pr["h"] = h.astype(np.float32)
    for pr in prims:
        if pr["is_face"]:
            for p, v in zip(pr["pos"], pr["h"]):
                shared[key(p)] = max(shared.get(key(p), 0.0), float(v))
    smooth_head_weight(prims, shared)
    for pr in prims:
        h = np.array([shared.get(key(p), 0.0) for p in pr["pos"]], np.float32)
        jo, we = pr["jo"].astype(np.int64), pr["we"] * (1.0 - h)[:, None]
        has = (jo == head)
        slot = np.where(has.any(1), has.argmax(1), we.argmin(1))
        rows = np.arange(len(jo))
        we[rows, slot] *= has.any(1)          # a slot taken over gives up its old bone's weight, never hands it to the head
        jo[rows, slot] = head
        we[rows, slot] += h
        we /= np.maximum(we.sum(1, keepdims=True), 1e-9)
        pr["jo"], pr["we"] = jo.astype(np.uint16), we.astype(np.float32)


def off_neck(pos):
    """Points the head must not move: everything but the head, the neck and the collar round it."""
    return (np.abs(pos[:, 0]) > OFF_NECK_X) | (pos[:, 1] < SMOOTH_BAND[0])


def head_leak(path, repair=False):
    """Most head weight on any point off the neck; with repair, that weight goes back to the point's own bones, in place."""
    doc, blob = load(path)
    raw = bytearray(Path(path).read_bytes())
    start = len(raw) - len(blob)
    head = [doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]].index(HEAD_BONE)
    worst = 0.0
    for p in doc["meshes"][0]["primitives"]:
        jo, we = (read(doc, blob, p["attributes"][k]) for k in ("JOINTS_0", "WEIGHTS_0"))
        leak = (jo == head) & (we > 0) & off_neck(read(doc, blob, p["attributes"]["POSITION"]))[:, None]
        worst = max(worst, float(we[leak].max(initial=0.0)))
        if repair:
            assert we.dtype == np.float32
            we[leak] = 0.0
            we /= np.maximum(we.sum(1, keepdims=True), 1e-9)
            a = doc["accessors"][p["attributes"]["WEIGHTS_0"]]
            v = doc["bufferViews"][a["bufferView"]]
            assert v.get("byteStride", 16) == 16
            o = start + v.get("byteOffset", 0) + a.get("byteOffset", 0)
            raw[o:o + we.nbytes] = we.tobytes()
    if repair:
        Path(path).write_bytes(raw)
    return worst


def splice(game_path, new_path, face_dir, out_path):
    gd, gb = load(game_path)
    nd, nb = load(new_path)
    gskin = gd["skins"][0]
    gnames = [gd["nodes"][j]["name"] for j in gskin["joints"]]
    nskin = nd["skins"][0]
    nnames = [nd["nodes"][j]["name"] for j in nskin["joints"]]
    missing = set(nnames) - set(gnames)
    if missing:
        raise SystemExit(f"bones in the new mesh but not the game skin: {sorted(missing)}")
    remap = np.array([gnames.index(n) for n in nnames], dtype=np.uint16)

    pk = Packer()
    # keep the game's skin and clips byte for byte
    ibm = pk.copy_accessor(gd, gb, gskin["inverseBindMatrices"])
    gskin = dict(gskin, inverseBindMatrices=ibm)
    anims = []
    for a in gd["animations"]:
        samplers = [dict(s, input=pk.copy_accessor(gd, gb, s["input"]), output=pk.copy_accessor(gd, gb, s["output"]))
                    for s in a["samplers"]]
        anims.append(dict(a, samplers=samplers))

    body_mat = gd["materials"][0]
    images, textures = [], []
    for n, img in enumerate(gd["images"]):
        images.append(dict(img, bufferView=pk.image(image_bytes(gd, gb, n))))
    textures = list(gd["textures"])
    face_tex = {}
    for kind, px in (("albedo", FACE_ALBEDO_PX), ("normal", FACE_NORMAL_PX)):
        data = jpeg(Image.open(Path(face_dir) / f"utah_face_{kind}.png"), px)
        images.append({"name": f"utah_face_{kind}", "mimeType": "image/jpeg", "bufferView": pk.image(data)})
        textures.append({"source": len(images) - 1, **({"sampler": textures[0]["sampler"]} if "sampler" in textures[0] else {})})
        face_tex[kind] = len(textures) - 1
    face_mat = {"name": "utah_face", "doubleSided": True,
                "pbrMetallicRoughness": {"baseColorTexture": {"index": face_tex["albedo"]}, "metallicFactor": 0.0,
                                         "roughnessFactor": 0.62},
                "normalTexture": {"index": face_tex["normal"]}}
    materials = [body_mat, face_mat]

    nmesh = nd["meshes"][0]
    parts = []
    for p in nmesh["primitives"]:
        attrs = p["attributes"]
        we = read(nd, nb, attrs["WEIGHTS_0"]).astype(np.float32)
        parts.append({
            "is_face": nd["materials"][p["material"]]["name"] == "utah_face",
            "pos": read(nd, nb, attrs["POSITION"]).astype(np.float32),
            "nor": read(nd, nb, attrs["NORMAL"]).astype(np.float32),
            "uv": read(nd, nb, attrs["TEXCOORD_0"]).astype(np.float32),
            "jo": remap[read(nd, nb, attrs["JOINTS_0"]).astype(np.int64)].astype(np.uint16),
            "we": we / np.maximum(we.sum(1, keepdims=True), 1e-9),
            "idx": read(nd, nb, p["indices"]).ravel()})
    face_to_head(parts, gnames.index(HEAD_BONE), Image.open(Path(face_dir) / "utah_face_albedo.png"))
    prims = []
    for pr in parts:
        idx = pr["idx"].astype(np.uint16 if len(pr["pos"]) < 65536 else np.uint32)
        prims.append({
            "attributes": {"POSITION": pk.array(pr["pos"], 34962, minmax=True), "NORMAL": pk.array(pr["nor"], 34962),
                           "TEXCOORD_0": pk.array(pr["uv"], 34962), "JOINTS_0": pk.array(pr["jo"], 34962),
                           "WEIGHTS_0": pk.array(pr["we"], 34962)},
            "indices": pk.array(idx, 34963), "material": 1 if pr["is_face"] else 0, "mode": 4})

    doc = dict(gd)
    doc["meshes"] = [dict(gd["meshes"][0], primitives=prims)]
    doc["skins"] = [gskin]
    doc["animations"] = anims
    doc["materials"] = materials
    doc["images"] = images
    doc["textures"] = textures
    doc["accessors"] = pk.accessors
    doc["bufferViews"] = pk.views
    while len(pk.blob) % 4:
        pk.blob.append(0)
    doc["buffers"] = [{"byteLength": len(pk.blob)}]
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    total = 12 + 8 + len(js) + 8 + len(pk.blob)
    out = struct.pack("<III", 0x46546C67, 2, total) + struct.pack("<II", len(js), 0x4E4F534A) + js
    out += struct.pack("<II", len(pk.blob), 0x004E4942) + bytes(pk.blob)
    Path(out_path).write_bytes(out)
    print(f"wrote {out_path}: {len(out)} bytes, primitives {[(p['material'], doc['accessors'][p['indices']]['count'] // 3) for p in prims]}")


def _quat_mat(q):
    x, y, z, w = q / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def _sample(times, values, t):
    k = int(np.clip(np.searchsorted(times, t) - 1, 0, len(times) - 1))
    if k + 1 >= len(times) or times[k + 1] <= times[k]:
        return values[k]
    a = float(np.clip((t - times[k]) / (times[k + 1] - times[k]), 0, 1))
    v = values[k] * (1 - a) + values[k + 1] * a
    return v


def face_stretch(path, frames=24):
    """Worst change in length of any face edge (jaw, beard, nose, cheeks) over every clip, in metres."""
    doc, blob = load(path)
    nodes = doc["nodes"]
    parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
    skin = doc["skins"][0]
    joints = skin["joints"]
    ibm = read(doc, blob, skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    verts, edges = [], []
    base = 0
    for p in doc["meshes"][0]["primitives"]:
        pos = read(doc, blob, p["attributes"]["POSITION"])
        tri = read(doc, blob, p["indices"]).reshape(-1, 3) + base
        verts.append((pos, read(doc, blob, p["attributes"]["JOINTS_0"]).astype(int), read(doc, blob, p["attributes"]["WEIGHTS_0"])))
        edges.append(tri)
        base += len(pos)
    pos = np.vstack([v[0] for v in verts])
    jo = np.vstack([v[1] for v in verts])
    we = np.vstack([v[2] for v in verts])
    tri = np.vstack(edges)
    cen = pos[tri].mean(1)
    face = (cen[:, 1] > 1.57) & (cen[:, 1] < 1.72) & (cen[:, 2] > 0.04) & (np.abs(cen[:, 0]) < 0.08)
    e = np.vstack([tri[face][:, [0, 1]], tri[face][:, [1, 2]], tri[face][:, [2, 0]]])
    rest = np.linalg.norm(pos[e[:, 0]] - pos[e[:, 1]], axis=1)
    keep = rest > 1e-4
    e, rest = e[keep], rest[keep]
    worst, where = 0.0, ""
    for anim in doc["animations"]:
        tracks = {}
        for ch in anim["channels"]:
            sm = anim["samplers"][ch["sampler"]]
            tracks[(ch["target"]["node"], ch["target"]["path"])] = (read(doc, blob, sm["input"]).ravel(), read(doc, blob, sm["output"]))
        end = max(t[0][-1] for t in tracks.values())
        for t in np.linspace(0, end, frames):
            local = []
            for i, n in enumerate(nodes):
                tr = np.array(n.get("translation", [0, 0, 0]), float)
                ro = np.array(n.get("rotation", [0, 0, 0, 1]), float)
                sc = np.array(n.get("scale", [1, 1, 1]), float)
                if (i, "translation") in tracks:
                    tr = _sample(*tracks[(i, "translation")], t)
                if (i, "rotation") in tracks:
                    ro = _sample(*tracks[(i, "rotation")], t)
                if (i, "scale") in tracks:
                    sc = _sample(*tracks[(i, "scale")], t)
                m = np.eye(4)
                m[:3, :3] = _quat_mat(ro) * sc
                m[:3, 3] = tr
                local.append(m)
            world = [None] * len(nodes)

            def get(i):
                if world[i] is None:
                    world[i] = (get(parent[i]) @ local[i]) if i in parent else local[i]
                return world[i]
            jm = np.stack([get(j) for j in joints]) @ ibm
            hom = np.c_[pos, np.ones(len(pos))]
            sk = np.zeros((len(pos), 3))
            for k in range(4):
                sk += we[:, k:k + 1] * np.einsum("nij,nj->ni", jm[jo[:, k]], hom)[:, :3]
            ln = np.linalg.norm(sk[e[:, 0]] - sk[e[:, 1]], axis=1)
            r = float(np.abs(ln - rest).max())
            if r > worst:
                worst, where = r, f"{anim.get('name')} t={t:.2f}"
    return worst, where


def check(path):
    doc, blob = load(path)
    m = doc["meshes"][0]
    tris = sum(doc["accessors"][p["indices"]]["count"] // 3 for p in m["primitives"])
    faces = [p for p in m["primitives"] if doc["materials"][p["material"]]["name"] == "utah_face"]
    njoints = len(doc["skins"][0]["joints"])
    bad = []
    for p in m["primitives"]:
        j = read(doc, blob, p["attributes"]["JOINTS_0"])
        w = read(doc, blob, p["attributes"]["WEIGHTS_0"])
        if j.max() >= njoints:
            bad.append("joint index out of range")
        if np.abs(w.sum(1) - 1).max() > 1e-3:
            bad.append("weights do not sum to 1")
    stretch, where = face_stretch(path)
    if stretch > MAX_FACE_STRETCH:
        bad.append(f"face tears: an edge changes {stretch * 100:.1f} cm ({where})")
    leak = head_leak(path)
    if leak > 0.0:
        bad.append(f"the head pulls points off the neck (up to {leak:.2f} of their weight): run --unleak")
    print(f"{path}: {tris} triangles, face primitive {'yes' if faces else 'NO'}, {len(doc['animations'])} clips, "
          f"{njoints} joints, worst face edge change {stretch * 100:.2f} cm ({where}){', ' + ', '.join(bad) if bad else ''}")
    return 0 if faces and not bad else 1


if __name__ == "__main__":
    if sys.argv[1] == "--check":
        sys.exit(check(sys.argv[2]))
    if sys.argv[1] == "--unleak":
        print(f"most stray head weight before: {head_leak(sys.argv[2], repair=True):.2f}")
        sys.exit(check(sys.argv[2]))
    splice(*sys.argv[1:5])
