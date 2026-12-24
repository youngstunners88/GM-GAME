"""Minimal GLB reader/writer: edits vertex data and joints without touching clips, textures or anything else in the file."""
import io
import json
import struct

import numpy as np

TYPES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
DTYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
CODES = {np.dtype(v): k for k, v in DTYPES.items()}


class Glb:
    def __init__(self, path):
        raw = open(path, "rb").read()
        assert raw[:4] == b"glTF", path
        size = struct.unpack("<I", raw[12:16])[0]
        self.j = json.loads(raw[20:20 + size])
        rest = raw[20 + size:]
        self.bin = bytearray(rest[8:8 + struct.unpack("<I", rest[:4])[0]])

    def read(self, index):
        a = self.j["accessors"][index]
        assert "sparse" not in a, "sparse accessor"
        view = self.j["bufferViews"][a["bufferView"]]
        dt = np.dtype(DTYPES[a["componentType"]])
        n = TYPES[a["type"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = view.get("byteStride", 0) or dt.itemsize * n
        if stride == dt.itemsize * n:
            out = np.frombuffer(self.bin, dt, a["count"] * n, start).reshape(a["count"], n)
        else:
            rows = np.lib.stride_tricks.as_strided(np.frombuffer(self.bin, np.uint8, offset=start), (a["count"], dt.itemsize * n), (stride, 1))
            out = np.ascontiguousarray(rows).view(dt).reshape(a["count"], n)
        return out.copy()

    def read_float(self, index):
        a = self.j["accessors"][index]
        v = self.read(index)
        if a.get("normalized"):
            v = v.astype(np.float32) / np.iinfo(v.dtype).max
        return v.astype(np.float32)

    def _view(self, array, target):
        """Append raw data. A vertex attribute's rows start on 4-byte marks (byte normals are padded), as the format asks."""
        size = array.dtype.itemsize * array.shape[1]
        view = {"buffer": 0}
        if target == 34962 and size % 4:
            rows = array.view(np.uint8).reshape(len(array), size)
            array = np.concatenate([rows, np.zeros((len(array), 4 - size % 4), np.uint8)], 1)
            view["byteStride"] = array.shape[1]
        while len(self.bin) % 4:
            self.bin.append(0)
        view.update(byteOffset=len(self.bin), byteLength=array.nbytes)
        if target:
            view["target"] = target
        self.bin += array.tobytes()
        self.j["bufferViews"].append(view)
        return len(self.j["bufferViews"]) - 1

    def add(self, array, kind, target=None, normalized=False, bounds=False):
        array = np.ascontiguousarray(array)
        acc = {"bufferView": self._view(array, target), "componentType": CODES[array.dtype], "count": len(array), "type": kind}
        if normalized:
            acc["normalized"] = True
        if bounds:
            acc["min"] = array.min(0).astype(float).tolist()
            acc["max"] = array.max(0).astype(float).tolist()
        self.j["accessors"].append(acc)
        return len(self.j["accessors"]) - 1

    def image(self, index):
        from PIL import Image
        im = self.j["images"][index]
        v = self.j["bufferViews"][im["bufferView"]]
        o = v.get("byteOffset", 0)
        return Image.open(io.BytesIO(bytes(self.bin[o:o + v["byteLength"]]))).convert("RGB")

    def base_texture(self, material):
        if material is None:
            return None
        m = self.j["materials"][material]
        pbr = m.get("pbrMetallicRoughness", {})
        tex = pbr.get("baseColorTexture") or m.get("extensions", {}).get("KHR_materials_pbrSpecularGlossiness", {}).get("diffuseTexture")
        if tex is None:
            return None
        return self.image(self.j["textures"][tex["index"]]["source"])

    def compact(self):
        """Drop buffer views nothing refers to, so replaced vertex data does not stay in the file."""
        live = set()
        for m in self.j.get("meshes", []):
            for p in m["primitives"]:
                live |= set(p["attributes"].values()) | ({p["indices"]} if "indices" in p else set())
                for t in p.get("targets", []):
                    live |= set(t.values())
        for s in self.j.get("skins", []):
            if "inverseBindMatrices" in s:
                live.add(s["inverseBindMatrices"])
        for an in self.j.get("animations", []):
            for s in an["samplers"]:
                live |= {s["input"], s["output"]}
        acc_map = {old: new for new, old in enumerate(sorted(live))}
        accessors = [self.j["accessors"][i] for i in sorted(live)]
        need = {}
        for a in accessors:
            if "bufferView" in a:
                size = np.dtype(DTYPES[a["componentType"]]).itemsize * TYPES[a["type"]] * a["count"]
                need[a["bufferView"]] = need.get(a["bufferView"], 0) + size
        for i, a in zip(sorted(live), accessors):                      # a view half full of replaced data: keep only what is still used
            v = self.j["bufferViews"][a["bufferView"]] if "bufferView" in a else None
            if v is not None and need[a["bufferView"]] < v["byteLength"] * .6:
                a["bufferView"] = self._view(np.ascontiguousarray(self.read(i)), v.get("target"))
                a.pop("byteOffset", None)
        used = {a["bufferView"] for a in accessors if "bufferView" in a}
        used |= {im["bufferView"] for im in self.j.get("images", []) if "bufferView" in im}
        view_map, views, out = {}, [], bytearray()
        for i in sorted(used):
            v = dict(self.j["bufferViews"][i])
            o = v.get("byteOffset", 0)
            while len(out) % 4:
                out.append(0)
            data = self.bin[o:o + v["byteLength"]]
            v["byteOffset"] = len(out)
            out += data
            view_map[i] = len(views)
            views.append(v)
        for a in accessors:
            if "bufferView" in a:
                a["bufferView"] = view_map[a["bufferView"]]
        for im in self.j.get("images", []):
            if "bufferView" in im:
                im["bufferView"] = view_map[im["bufferView"]]
        for m in self.j.get("meshes", []):
            for p in m["primitives"]:
                p["attributes"] = {k: acc_map[v] for k, v in p["attributes"].items()}
                if "indices" in p:
                    p["indices"] = acc_map[p["indices"]]
                for t in p.get("targets", []):
                    for k in t:
                        t[k] = acc_map[t[k]]
        for s in self.j.get("skins", []):
            if "inverseBindMatrices" in s:
                s["inverseBindMatrices"] = acc_map[s["inverseBindMatrices"]]
        for an in self.j.get("animations", []):
            for s in an["samplers"]:
                s["input"], s["output"] = acc_map[s["input"]], acc_map[s["output"]]
        self.j["accessors"], self.j["bufferViews"], self.bin = accessors, views, out

    def save(self, path):
        self.compact()
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        text = json.dumps(self.j, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as f:
            f.write(b"glTF" + struct.pack("<II", 2, 12 + 8 + len(text) + 8 + len(self.bin)))
            f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
            f.write(struct.pack("<II", len(self.bin), 0x004E4942) + bytes(self.bin))
