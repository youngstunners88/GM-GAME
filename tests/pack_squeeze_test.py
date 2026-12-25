#!/usr/bin/env python3
"""tools/ep2_extras/pack_squeeze.py: a squeezed pack holds the same files, and a pack that would differ is never replaced."""
import hashlib
import os
import struct
import sys
import tempfile

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools/ep2_extras"))
import pack_squeeze as ps

fails = 0


def check(label, ok):
    global fails
    fails += not ok
    print(("[PASS] " if ok else "[FAIL] ") + label)


def godot_scene(raw, block=4096):
    n = len(raw) // block + 1
    parts = [ps.pack_zstd(raw[i * block:(i + 1) * block]) for i in range(n)]
    return b"RSCC" + struct.pack("<III", 2, block, len(raw)) + struct.pack(f"<{n}I", *map(len, parts)) + b"".join(parts) + b"RSCC"


raws = {n: b"".join(struct.pack("<I", i * 7 % 9001) for i in range(n // 4)) for n in (400, 4096, 40000, 65536)}
script = b"GDSC" + struct.pack("<II", 100, 0) + b"func _ready() -> void: pass\n" * 200
files = [(b"scene%d.scn\0" % n, 0, godot_scene(r)) for n, r in raws.items()]
files += [(b"a.gdc\0\0\0", 0, script), (b"b.ctex\0\0", 0, b"GST2" + os.urandom(5000)), (b"song.mp3str\0", 0, b"RSRC" + b"s" * 9000)]
files += [(b"twin.ctex\0\0\0", 0, files[-2][2]), (b"empty\0\0\0", 0, b"")]
head = b"GDPC" + struct.pack("<IIIIIQ", 2, 4, 3, 0, 0, 0) + b"\0" * 64 + struct.pack("<I", len(files))

with tempfile.TemporaryDirectory() as d:
    pack, page = os.path.join(d, "index.pck"), os.path.join(d, "index.html")
    ps.write_pack(pack, head, files)
    size = os.path.getsize(pack)
    with open(page, "w") as f:
        f.write('{"fileSizes":{"index.pck":%d,"index.wasm":77}}' % size)
    ps.run(pack)
    _, new = ps.read_pack(pack)
    got = {n: b for n, _, b in new}
    check("the pack is smaller", os.path.getsize(pack) < size)
    check("same files in the same order", [f[0] for f in new] == [f[0] for f in files])
    check("every file unpacks to the same bytes", all(ps.plain(got[n]) == ps.plain(b) for n, _, b in files))
    check("scenes unpack to their source", all(ps.plain(got[b"scene%d.scn\0" % n])[4:] == r for n, r in raws.items()))
    check("textures and sound are stored as they were", all(got[n] == b for n, _, b in files if b"ctex" in n or b"mp3" in n))
    for n, r in raws.items():
        b = got[b"scene%d.scn\0" % n]
        _, block, total = struct.unpack_from("<III", b, 4)
        check(f"scene of {n} bytes is one block or untouched", total // block == 0 or b == dict((x[0], x[2]) for x in files)[b"scene%d.scn\0" % n])
    with open(page) as f:
        check("index.html carries the new size", f.read() == '{"fileSizes":{"index.pck":%d,"index.wasm":77}}' % os.path.getsize(pack))

    ps.write_pack(pack, head, files)
    whole = hashlib.md5(open(pack, "rb").read()).digest()
    real, ps.squeeze = ps.squeeze, lambda b: b[:-1] if b[:4] == b"GST2" else real(b)
    try:
        ps.run(pack)
        check("a changed file stops the run", False)
    except SystemExit:
        check("a changed file stops the run", True)
    check("and the pack is left as it was", hashlib.md5(open(pack, "rb").read()).digest() == whole and os.listdir(d).count("index.pck.squeezed") == 0)

print("PACK_SQUEEZE_TEST: " + ("ALL PASS" if not fails else f"{fails} FAILED"))
sys.exit(bool(fails))
