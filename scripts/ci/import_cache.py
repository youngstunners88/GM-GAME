#!/usr/bin/env python3
"""Carry Godot's finished import between machines without ever trusting a stale piece of it.

  key            name of the settings that shape every import (Godot version, project.godot, addons)
  save ARCHIVE   pack .godot and the generated .import files, with the content id of every source file
  load ARCHIVE   unpack, then remove the import of each source that changed or is gone; Godot imports those again
  digest FILE    write what the import holds: one line per imported source and its settings
  same A B       compare two digests; exit 1 and name the differences
"""
import hashlib, json, os, re, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MANIFEST = ".godot/import-sources.json"
# Rebuilt by the editor in seconds. Never carried over, so a removed script or scene cannot linger in them.
REBUILT = (".godot/global_script_class_cache.cfg", ".godot/uid_cache.bin", ".godot/scene_groups_cache.cfg", ".godot/shader_cache")


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout


def blobs():
    out = {}
    for entry in git("ls-files", "-s", "-z").split("\0"):
        if entry:
            meta, path = entry.split("\t", 1)
            out[path] = meta.split()[1]
    return out


def generated():
    """Ignored files the importer writes next to the sources."""
    names = git("ls-files", "-z", "--others", "--ignored", "--exclude-standard", "--", "*.import", "*.translation").split("\0")
    return [n for n in names if n and not n.startswith((".godot", "web/game/"))]


def rewritten():
    """Tracked .import files that Godot changed while importing."""
    return [n for n in git("ls-files", "-z", "--modified", "--", "*.import").split("\0") if n and os.path.exists(os.path.join(ROOT, n))]


def key():
    text = open(os.path.join(ROOT, "project.godot"), encoding="utf-8").read()
    parts = [os.environ.get("GODOT_VERSION", "4.3-stable")]
    for section in ("rendering", "importer_defaults", "editor_plugins", "filesystem"):
        m = re.search(rf"^\[{section}\]\n(.*?)(?=^\[|\Z)", text, re.S | re.M)
        parts.append(m.group(1).strip() if m else "")
    parts += [f"{p} {b}" for p, b in sorted(blobs().items()) if p.startswith("addons/")]
    return hashlib.sha256("\0".join(parts).encode()).hexdigest()[:16]


def mtime(path):
    full = os.path.join(ROOT, path)
    return int(os.stat(full).st_mtime) if os.path.exists(full) else 0


def restore_times(record, changed):
    """Godot 4.3 imports a file again when its time differs from the cache, even with equal checksums. Git already proved these equal."""
    for p, (_, _, source, settings) in record.items():
        for path, when in ((p, source), (p + ".import", settings)):
            full = os.path.join(ROOT, path)
            if when and p not in changed and os.path.exists(full):
                os.utime(full, (when, when))


def save(archive):
    now = blobs()
    sources = {p.removesuffix(".import"): None for p in [*generated(), *now] if p.endswith(".import")}
    record = {p: [now.get(p), now.get(p + ".import"), mtime(p), mtime(p + ".import")] for p in sources}
    with open(os.path.join(ROOT, MANIFEST), "w") as f:
        json.dump({"key": key(), "sources": record}, f)
    with tempfile.NamedTemporaryFile("w", suffix=".txt") as names:
        names.write("\n".join([".godot", *generated(), *rewritten()]))
        names.flush()
        subprocess.run(["tar", "--exclude=.godot/editor/*-folding-*", "--exclude=.godot/shader_cache", *(["-I", "zstd -T0 -3"] if shutil.which("zstd") else []), "-cf", archive, "-T", names.name], cwd=ROOT, check=True)
    print(f"saved {len(record)} imports, {os.path.getsize(archive) / 1e6:.0f} MB")


def with_family(changed, sources):
    """Importing a model also writes its pictures (model.glb -> model_*.jpg) and their settings, so they are redone together."""
    changed = set(changed)
    for model in (p for p in sources if p.endswith((".glb", ".gltf"))):
        stem = model.rsplit(".", 1)[0] + "_"
        family = [model, *(p for p in sources if p.startswith(stem) and p.endswith((".jpg", ".jpeg", ".png", ".webp")))]
        if changed.intersection(family):
            changed.update(family)
    return sorted(changed)


def imported_files(path):
    stem = f"{os.path.basename(path)}-{hashlib.md5(('res://' + path).encode()).hexdigest()}."
    return [os.path.join(".godot/imported", n) for n in FILES if n.startswith(stem)]


FILES = []


def load(archive, exact=False):
    """exact: the archive comes from this very commit, so a difference is an error instead of work to redo."""
    subprocess.run(["tar", "-xf", archive], cwd=ROOT, check=True)
    record = json.load(open(os.path.join(ROOT, MANIFEST)))
    now = blobs()
    old = [p for p, (blob, settings, *_) in record["sources"].items() if now.get(p) != blob or now.get(p + ".import") != settings]
    if exact:
        if old or record["key"] != key():
            sys.exit(f"this import belongs to other sources: {old[:5]}")
        restore_times(record["sources"], ())
        print(f"loaded {len(record['sources'])} imports of this commit")
        return
    if record["key"] != key():
        old = list(record["sources"])
    old = with_family(old, record["sources"])
    FILES[:] = os.listdir(os.path.join(ROOT, ".godot/imported"))
    for p in old:
        for f in [*imported_files(p), *([] if p + ".import" in now else [p + ".import"])]:
            if os.path.exists(os.path.join(ROOT, f)):
                os.remove(os.path.join(ROOT, f))
    settings = [p + ".import" for p in old if p + ".import" in now]
    for i in range(0, len(settings), 200):
        git("checkout", "--", *settings[i:i + 200])
    restore_times(record["sources"], set(old))
    for p in REBUILT:
        subprocess.run(["rm", "-rf", os.path.join(ROOT, p)], check=True)
    print(f"loaded {len(record['sources']) - len(old)} imports; {len(old)} sources changed and are imported again")


def digest(out):
    """What a scene can load: each source, its importer and settings, the bytes of every texture, and that each promised output exists.
    Sounds and scenes carry random ids from Godot, so their bytes differ between two clean imports too."""
    lines = []
    for f in sorted({*generated(), *(p for p in blobs() if p.endswith(".import"))}):
        full = os.path.join(ROOT, f)
        if f.startswith("web/game/") or not os.path.exists(full):
            continue
        if f.endswith(".translation"):
            lines.append(f)
            continue
        text = open(full, encoding="utf-8", errors="replace").read()  # Godot can leave raw bytes in the uid line
        dest = re.findall(r'"res://(\.godot/imported/[^"]+)"', text)
        missing = sorted({d for d in dest if not os.path.exists(os.path.join(ROOT, d))})
        settings = re.sub(r'^uid=.*\n', "", text, flags=re.M)
        for d in dest:
            if d.endswith(".ctex") and d not in missing:
                with open(os.path.join(ROOT, d), "rb") as fh:
                    settings += hashlib.md5(fh.read()).hexdigest()
        lines.append(f"{f} {hashlib.sha256(settings.encode()).hexdigest()[:16]}" + (f" MISSING {missing[0]}" if missing else ""))
    with open(out, "w") as fh:
        fh.write("\n".join(lines) + "\n")
    print(f"{len(lines)} imports, {sum(' MISSING ' in l for l in lines)} without their output")


def same(a, b):
    x, y = (set(open(p).read().splitlines()) for p in (a, b))
    for line in sorted(x ^ y)[:40]:
        print("only in", a if line in x else b, line)
    print("IMPORTS DIFFER" if x != y else f"SAME IMPORT: {len(x)} files")
    return 1 if x != y else 0


if __name__ == "__main__":
    cmd, args = sys.argv[1] if len(sys.argv) > 1 else "", sys.argv[2:]
    if cmd == "key":
        print(key())
    elif cmd == "save":
        save(os.path.abspath(args[0]))
    elif cmd == "load":
        load(os.path.abspath(args[0]), "--exact" in args)
    elif cmd == "digest":
        digest(args[0])
    elif cmd == "same":
        sys.exit(same(*args))
    else:
        sys.exit(__doc__)
