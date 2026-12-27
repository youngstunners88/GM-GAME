#!/usr/bin/env python3
"""Stop a character GLB from glowing with its own skin picture.

  python3 tools/ep2_forge/glb_no_skin_glow.py src/episode2/extras/people/<name>.glb [...]

Removes the emission from every material whose emission picture is also its base colour picture. Only the JSON chunk changes, padded
to its old length: the binary chunk (shape, weights, clips, mouth, pictures) stays byte for byte the same.
"""
import json
import struct
import sys


def picture(doc, ref):
    return None if ref is None else doc["textures"][ref["index"]].get("source")


def fix(path):
    with open(path, "rb") as f:
        data = f.read()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    fixed = []
    for mat in doc.get("materials", []):
        glow = picture(doc, mat.get("emissiveTexture"))
        if glow is not None and glow == picture(doc, mat.get("pbrMetallicRoughness", {}).get("baseColorTexture")):
            del mat["emissiveTexture"]
            mat.pop("emissiveFactor", None)
            fixed.append(mat.get("name"))
    if fixed:
        text = json.dumps(doc, separators=(",", ":"), ensure_ascii=False).encode()
        if len(text) > size:
            sys.exit(f"{path}: the JSON chunk grew, nothing written")
        with open(path, "wb") as f:
            f.write(data[:20] + text.ljust(size) + data[20 + size:])
    print(f"{path}: {'no longer glows: ' + ', '.join(map(str, fixed)) if fixed else 'nothing to fix'}")


if __name__ == "__main__":
    for p in sys.argv[1:] or sys.exit(__doc__):
        fix(p)
