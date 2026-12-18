"""FIX THE SHIT 7 M5 (founder 2026-12-18: "all of the horses and to some extent the people have transparent spots in them. Fix it with the
same skill you used to fix the guns in Rich and Utah's"). The guns' fix had two legs: weld the seams before decimating (done for horse.glb
in L10), and draw both faces where a shell stays open (ep2_armory_racks.gd solid_material). These bodies are open at the SOURCE (the
Meshy/Tripo originals in design/ are torn too: welding at 0.1% of their size closes < 2% of the gaps), so the second leg applies: set the
glTF material flag `doubleSided` on every material of the listed GLBs. Godot's importer turns that into cull_mode = DISABLED, so every room
that loads the file draws it solid; a tear shows the body's own far side instead of the grass behind it. Geometry, UVs, skins, clips and
textures are untouched (only the JSON chunk changes; the byte size grows by a few bytes).

  python3 tools/ep2_forge/glb_double_sided.py [--check] file.glb ...      (--check: exit 1 if any listed material is not doubleSided)
"""
import json
import struct
import sys


def read(path):
    data = open(path, "rb").read()
    magic, version, length = struct.unpack_from("<III", data, 0)
    assert magic == 0x46546C67, path + ": not a GLB"
    clen, ctype = struct.unpack_from("<II", data, 12)
    assert ctype == 0x4E4F534A, path + ": first chunk is not JSON"
    doc = json.loads(data[20:20 + clen].decode("utf-8"))
    return data, doc, 20 + clen


def write(path, data, doc, rest_at):
    js = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    js += b" " * ((4 - len(js) % 4) % 4)
    rest = data[rest_at:]
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + len(rest)) + struct.pack("<II", len(js), 0x4E4F534A) + js + rest
    open(path, "wb").write(out)


def main():
    args = sys.argv[1:]
    check = "--check" in args
    files = [a for a in args if a != "--check"]
    bad = 0
    for path in files:
        data, doc, rest_at = read(path)
        mats = doc.get("materials", [])
        single = [m.get("name", "?") for m in mats if not m.get("doubleSided", False)]
        if check:
            if single:
                bad += 1
                print("SINGLE-SIDED %s: %s" % (path, single))
            continue
        for m in mats:
            m["doubleSided"] = True
        write(path, data, doc, rest_at)
        print("double-sided %-70s %d materials (%d were single)" % (path, len(mats), len(single)))
    if check:
        print("GLB_DOUBLE_SIDED: %d files, %d single-sided" % (len(files), bad))
        sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
