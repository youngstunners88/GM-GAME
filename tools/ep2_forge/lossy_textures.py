#!/usr/bin/env python3
"""Keep big Episode 2 skins out of lossless storage: a 1024 px skin is ~1.4 MB lossless and ~0.28 MB as lossy WebP at the same size.

    python3 tools/ep2_forge/lossy_textures.py --check     # CI: fails on a large lossless texture (run after an import)
    python3 tools/ep2_forge/lossy_textures.py --apply     # sets them lossy; then re-import, compare, and `git add -f` the .import files

An image a GLB carries inside it is unpacked by the import only while it has no .import file. So when its .import is tracked, the
image itself must be tracked too (`git add -f`), or a clean checkout has neither and the model turns white. --check fails on that.

Weapons, signs, logos and icons are left as they are (KEEP).
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DIRS = ["src/episode2/extras", "src/episode2/assets"]
KEEP = re.compile(r"weapon|winchester|armory/|/bow/|sign|logo|icon|emblem|wordmark|poster|board|card_|license|/ui/|glove|cowhide|chill_bud", re.I)
BIG = 120_000            # bytes as imported


def rows():
    for d in DIRS:
        for f in sorted((ROOT / d).rglob("*.import")):
            rel = f.relative_to(ROOT).as_posix()
            t = f.read_text(errors="ignore")
            if 'importer="texture"' not in t or "compress/mode=0" not in t or KEEP.search(rel):
                continue
            made = [ROOT / p for p in set(re.findall(r'"res://(\.godot/imported/[^"]+\.ctex)"', t))]
            size = sum(p.stat().st_size for p in made if p.exists())
            if size > BIG:
                yield f, rel, size, t


def unpacked_missing():
    """Tracked .import files whose image is not tracked."""
    kept = set(subprocess.run(["git", "ls-files", "-z", *DIRS], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\0"))
    return [f for f in sorted(kept) if f.endswith(".import") and f[:-7] not in kept]


def main():
    found = list(rows())
    for f, rel, size, t in found:
        print(f"  {size / 1e6:5.2f} MB lossless  {rel[:-7]}")
        if "--apply" in sys.argv:
            q = 0.92 if re.search(r"normal", f.name, re.I) else 0.88
            t = t.replace("compress/mode=0", "compress/mode=1")
            f.write_text(re.sub(r"compress/lossy_quality=.*", f"compress/lossy_quality={q}", t))
    print(f"lossy_textures: {len(found)} large lossless textures, {sum(r[2] for r in found) / 1e6:.1f} MB")
    lost = unpacked_missing()
    for f in lost:
        print(f"  image not tracked: git add -f '{f[:-7]}'")
    return 1 if "--check" in sys.argv and (found or lost) else 0


if __name__ == "__main__":
    sys.exit(main())
