"""Look up curated Episode 2 routes and current candidate filenames offline."""
import argparse
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
DOC = Path("docs/repository-intelligence/SYSTEM-MAP.md")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("topic", nargs="?", default="")
    parser.add_argument("--refresh", action="store_true", help="validate every indexed path")
    args = parser.parse_args()
    query = args.topic.lower().replace("_", "-").strip()
    inventory = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        cwd=ROOT, text=True).split("\0")
    paths = set(inventory)
    missing = set()
    sections = (ROOT / DOC).read_text().split("\n## ")[1:]
    for section in sections:
        title, _, body = section.partition("\n")
        if query and query not in title.lower() and not args.refresh:
            continue
        print(f"Indexed in {DOC} — {title}\n{body.strip()}")
        for name in re.findall(r"`([^\n`]+)`", body):
            if "/" in name and (name not in paths or not (ROOT / name).is_file()):
                missing.add(name)
    for name in sorted(missing):
        print("Missing locally —", name, "(sparse checkout)" if name in paths else "(check rename)")
    if args.refresh:
        print(f"Checked {len(sections)} sections against live Git inventory")
        return int(bool(missing))
    if query:
        print("Filename candidates only — verify callers before use")
        token = query.replace("-", "_")
        count = 0
        for path in sorted(paths):
            if not path.startswith(("src/", "tests/", "tools/", ".claude/skills/", ".agents/skills/", "docs/")):
                continue
            if token not in path.lower().replace("-", "_") or not path.endswith((".gd", ".md", ".tscn", ".glb", ".py")):
                continue
            if (ROOT / path).is_file():
                print(path)
                count += 1
                if count == 15:
                    break
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
