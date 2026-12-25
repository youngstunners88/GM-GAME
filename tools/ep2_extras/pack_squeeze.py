#!/usr/bin/env python3
"""Store a Godot 4.3 pack tighter without changing one byte the game reads.

    python3 tools/ep2_extras/pack_squeeze.py web/game/index.pck web/game/ep2_extras.pck

Godot writes each imported scene (.scn, .res) as zstd in 4096-byte blocks, and exported scripts (.gdc) without compression. The engine
reads the block size and the script's packed length from the file's own header, so both can be stored as one strong zstd block.
Identical files share one copy. Textures, sound and video are copied as they are.

A pack is replaced only after every file in the new one unpacks to the same bytes as in the old one. The pack size that index.html
carries for the loading bar is corrected. Needs the `zstd` command or the Python module `zstandard`.
"""
import hashlib
import os
import re
import shutil
import struct
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

try:
    import zstandard
except ImportError:
    zstandard = None

ALIGN = 32
ZSTD_MODE = 2            # Godot's Compression::MODE_ZSTD


def pack_zstd(data):
    if zstandard:
        return zstandard.ZstdCompressor(level=19).compress(data)
    return subprocess.run(["zstd", "-q", "-c", "-19"], input=data, capture_output=True, check=True).stdout


def unpack_zstd(data):
    """Unpacks one zstd frame, or several that follow each other."""
    if zstandard:
        return zstandard.ZstdDecompressor().stream_reader(data, read_across_frames=True).read()
    return subprocess.run(["zstd", "-q", "-c", "-d"], input=data, capture_output=True, check=True).stdout


def read_pack(path):
    """(100-byte header, [(name, flags, bytes)])"""
    with open(path, "rb") as f:
        head = f.read(100)
        magic, version = struct.unpack_from("<4sI", head)
        pack_flags, base = struct.unpack_from("<IQ", head, 20)
        if magic != b"GDPC" or version != 2 or pack_flags != 0:
            raise SystemExit(f"{path}: not a plain Godot 4 pack (format 2)")
        index = []
        for _ in range(struct.unpack_from("<I", head, 96)[0]):
            name = f.read(struct.unpack("<I", f.read(4))[0])
            offset, size, md5, flags = struct.unpack("<QQ16sI", f.read(36))
            index.append((name, flags, base + offset, size, md5))
        out = []
        for name, flags, offset, size, md5 in index:
            f.seek(offset)
            data = f.read(size)
            if len(data) != size or hashlib.md5(data).digest() != md5:
                raise SystemExit(f"{path}: {name!r} is damaged")
            out.append((name, flags, data))
    return head, out


def plain(data):
    """What the engine gets from a stored file after its own decompression."""
    if data[:4] == b"RSCC":
        mode, block, total = struct.unpack_from("<III", data, 4)
        if mode != ZSTD_MODE or data[-4:] != b"RSCC":
            raise SystemExit("unknown compressed resource")
        raw = unpack_zstd(data[16 + 4 * (total // block + 1):-4])
        if len(raw) != total:
            raise SystemExit("compressed resource has the wrong length")
        return b"RSCC" + raw
    if data[:4] == b"GDSC":
        length = struct.unpack_from("<I", data, 8)[0]
        raw = unpack_zstd(data[12:]) if length else data[12:]
        if length and len(raw) != length:
            raise SystemExit("compressed script has the wrong length")
        return data[:8] + raw
    return data


def squeeze(data):
    if data[:4] == b"RSCC":
        raw = plain(data)[4:]
        packed = pack_zstd(raw)
        # One block needs a block size above the total length: the engine counts total // block + 1 blocks.
        block = max(4096, 1 << len(raw).bit_length())
        new = b"RSCC" + struct.pack("<IIII", ZSTD_MODE, block, len(raw), len(packed)) + packed + b"RSCC"
    elif data[:4] == b"GDSC" and struct.unpack_from("<I", data, 8)[0] == 0:
        new = data[:8] + struct.pack("<I", len(data) - 12) + pack_zstd(data[12:])
    else:
        return data
    return new if len(new) < len(data) else data


def write_pack(path, head, files):
    index_len = sum(4 + len(name) + 36 for name, _, _ in files)
    base = -(-(100 + index_len) // ALIGN) * ALIGN
    place, blobs, pos, index = {}, [], 0, b""
    for name, flags, data in files:
        key = (hashlib.sha256(data).digest(), len(data))
        if key not in place:
            place[key] = pos
            blobs.append(data)
            pos = -(-(pos + len(data)) // ALIGN) * ALIGN
        index += struct.pack("<I", len(name)) + name + struct.pack("<QQ16sI", place[key], len(data), hashlib.md5(data).digest(), flags)
    with open(path, "wb") as f:
        f.write(head[:24] + struct.pack("<Q", base) + head[32:] + index)
        f.write(b"\0" * (base - f.tell()))
        for data in blobs:
            f.write(data)
            f.write(b"\0" * (-len(data) % ALIGN))


def same(old, new):
    return old[:2] == new[:2] and (old[2] == new[2] or plain(old[2]) == plain(new[2]))


def run(path):
    head, old = read_pack(path)
    before, tmp = os.path.getsize(path), path + ".squeezed"
    try:
        with ThreadPoolExecutor(os.cpu_count()) as pool:
            small = list(pool.map(squeeze, (d for _, _, d in old)))
            write_pack(tmp, head, [(n, fl, d) for (n, fl, _), d in zip(old, small)])
            _, new = read_pack(tmp)
            wrong = [o[0] for o, ok in zip(old, pool.map(same, old, new)) if not ok]
        if wrong or len(old) != len(new):
            raise SystemExit(f"{path}: {len(wrong)} files changed, pack left as it was: {wrong[:5]}")
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)
    after = os.path.getsize(path)
    page = os.path.join(os.path.dirname(path), "index.html")
    if os.path.exists(page):
        with open(page, encoding="utf-8") as f:
            html = f.read()
        fixed = re.sub(r'("%s":)\d+' % re.escape(os.path.basename(path)), rf"\g<1>{after}", html)
        if fixed != html:
            with open(page, "w", encoding="utf-8") as f:
                f.write(fixed)
    print(f"PACK_SQUEEZE: {os.path.basename(path)} {before} -> {after} bytes, saved {before - after}; "
          f"all {len(new)} files unpack to the same bytes")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    if not zstandard and not shutil.which("zstd"):
        sys.exit("pack_squeeze: needs the zstd command or `pip install zstandard`")
    for pack in sys.argv[1:]:
        run(pack)
