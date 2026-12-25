"""One-mesh GLB in and out for small repairs of a gun's skin: vertices, normals and embedded pictures change, faces never do."""
import io, json, struct
import numpy as np
from PIL import Image


def smooth(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


class Skin:
    def __init__(self, path):
        raw = open(path, "rb").read()
        n = struct.unpack("<I", raw[12:16])[0]
        self.doc = json.loads(raw[20:20 + n]); blob = raw[28 + n:]
        self.views = [bytearray(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]) for v in self.doc["bufferViews"]]
        self.prim = self.doc["meshes"][0]["primitives"][0]; self.mat = self.doc["materials"][self.prim["material"]]
        at = self.prim["attributes"]
        self.P, self.N, self.UV = (self._get(at[k]).astype(np.float64) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
        self.F = self._get(self.prim["indices"]).reshape(-1, 3).astype(int)
        self.centre = self.P[self.F].mean(1); self.facing = self.normals(self.P)[1]

    def _get(self, i):
        c = self.doc["accessors"][i]
        dt = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[c["componentType"]]
        n = {"VEC3": 3, "VEC2": 2, "SCALAR": 1}[c["type"]]
        return np.frombuffer(bytes(self.views[c["bufferView"]]), dt, c["count"] * n, c.get("byteOffset", 0)).reshape(-1, n).copy()

    def _put(self, i, arr):
        c = self.doc["accessors"][i]; o = c.get("byteOffset", 0); arr = arr.astype("<f4"); d = arr.tobytes()
        self.views[c["bufferView"]][o:o + len(d)] = d
        if "min" in c:
            c["min"] = arr.min(0).tolist(); c["max"] = arr.max(0).tolist()

    def normals(self, p):
        n = np.cross(p[self.F[:, 1]] - p[self.F[:, 0]], p[self.F[:, 2]] - p[self.F[:, 0]])
        return n, n / (np.linalg.norm(n, axis=1)[:, None] + 1e-15)

    def picture(self, tex):
        im = self.doc["images"][self.doc["textures"][tex["index"]]["source"]]
        return im, np.asarray(Image.open(io.BytesIO(bytes(self.views[im["bufferView"]]))).convert("RGB")).astype(np.float32)

    def texels(self, face, size, pad=0.0):
        """pixel columns, rows and barycentrics covered by one triangle"""
        t = self.UV[self.F[face]] % 1.0 * size - 0.5
        lo = np.floor(t.min(0) - pad).astype(int).clip(0, size - 1); hi = np.ceil(t.max(0) + pad).astype(int).clip(0, size - 1)
        d = (t[1, 1] - t[2, 1]) * (t[0, 0] - t[2, 0]) + (t[2, 0] - t[1, 0]) * (t[0, 1] - t[2, 1])
        if (hi - lo).max() > 400 or abs(d) < 1e-9:
            return None
        gx, gy = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        w0 = ((t[1, 1] - t[2, 1]) * (gx - t[2, 0]) + (t[2, 0] - t[1, 0]) * (gy - t[2, 1])) / d
        w1 = ((t[2, 1] - t[0, 1]) * (gx - t[2, 0]) + (t[0, 0] - t[2, 0]) * (gy - t[2, 1])) / d
        b = np.stack([w0, w1, 1 - w0 - w1], -1)
        ok = b.min(-1) > -(pad / max(1.0, np.ptp(t, 0).max()) + 1e-6)
        return gx[ok], gy[ok], b[ok]

    def move(self, Q, moved, slope):
        """new positions; the moved skin's normals are shared by the vertices on one point (`slope(v)` where no face gives one)"""
        area, un = self.normals(Q)
        key = {}

        def spot(v):
            return tuple(np.round(Q[v] * 2e4).astype(int))

        near = np.unique(self.F[moved[self.F].any(1)])
        for f in np.where(np.isin(self.F, near).any(1) & (un[:, 1] > 0.2))[0]:
            for v in self.F[f]:
                key[spot(v)] = key.get(spot(v), 0) + area[f]
        M = self.N.copy()
        for v in np.where(moved)[0]:
            s = key.get(spot(v)); s = slope(v) if s is None else s
            M[v] = s / np.linalg.norm(s)
        at = self.prim["attributes"]; self._put(at["POSITION"], Q); self._put(at["NORMAL"], M)

    def swatch(self, faces, picture, x0, x1, z0, z1, step=0.00025):
        """the paint of `faces` laid out flat over (x, z), gaps closed from their neighbours; returns a lookup (x, z) -> colour"""
        nx, nz = int((x1 - x0) / step) + 1, int(round((z1 - z0) / step))
        src = np.full((nx, nz, 3), np.nan)
        for f in np.where(faces)[0]:
            r = self.texels(f, picture.shape[0], 1.0)
            if r is None:
                continue
            p = r[2] @ self.P[self.F[f]]
            i = ((p[:, 0] - x0) / step).astype(int); j = ((p[:, 2] - z0) / step).astype(int)
            ok = (i >= 0) & (i < nx) & (j >= 0) & (j < nz)
            src[i[ok], j[ok]] = picture[r[1][ok], r[0][ok]]
        steel = np.nanmedian(src.reshape(-1, 3), 0)
        for _ in range(12):
            hole = np.isnan(src[..., 0])
            if not hole.any():
                break
            pad = np.pad(src, ((1, 1), (1, 1), (0, 0)), constant_values=np.nan)
            ring = np.stack([pad[2:, 1:-1], pad[:-2, 1:-1], pad[1:-1, 2:], pad[1:-1, :-2]])
            have = ~np.isnan(ring[..., 0]); s = np.nansum(ring, 0) / np.maximum(1, have.sum(0))[..., None]
            fill = hole & have.any(0); src[fill] = s[fill]
        src[np.isnan(src[..., 0])] = steel
        return lambda x, z: src[((x - x0) / step).astype(int).clip(0, nx - 1), ((z - z0) / step).astype(int).clip(0, nz - 1)]

    def repaint(self, faces, picture, weight, colour):
        """blends `colour(p)` over the texels of `faces` by `weight(p)`, p = the texel's point on the untouched skin"""
        new = picture.copy()
        for f in np.where(faces)[0]:
            r = self.texels(f, picture.shape[0], 1.5)
            if r is None:
                continue
            p = r[2] @ self.P[self.F[f]]; w = weight(p)[:, None]
            new[r[1], r[0]] = picture[r[1], r[0]] * (1 - w) + colour(p) * w
        return new

    def save(self, path, pictures, prefix=""):
        for im, arr in pictures:
            b = io.BytesIO(); jpg = im["mimeType"] == "image/jpeg"
            how = {"format": "JPEG", "quality": 93} if jpg else {"format": "PNG", "optimize": True}
            Image.fromarray(arr.round().clip(0, 255).astype(np.uint8)).save(b, **how)
            self.views[im["bufferView"]] = bytearray(b.getvalue())
            if prefix:
                open("%s_%s.%s" % (prefix, im["name"], "jpg" if jpg else "png"), "wb").write(b.getvalue())
        body = bytearray()
        for v, d in zip(self.doc["bufferViews"], self.views):
            body += b"\0" * (-len(body) % 4); v["byteOffset"] = len(body); v["byteLength"] = len(d); body += d
        body += b"\0" * (-len(body) % 4); self.doc["buffers"][0]["byteLength"] = len(body)
        js = json.dumps(self.doc, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(body)) + struct.pack("<II", len(js), 0x4E4F534A) + js)
            f.write(struct.pack("<II", len(body), 0x004E4942) + body)
