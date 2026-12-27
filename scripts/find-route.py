#!/usr/bin/env python3
"""Print the few skills and ROUTING.md rows that match the given words, clipped short."""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def score(words, key, rest):
    key, rest = key.lower(), rest.lower()
    hits = [w for w in words if w in key or w in rest]
    return len(hits) * 10 + sum(w in key for w in hits) * 3


def best(words, items, count):
    ranked = sorted(((score(words, k, r), k, r) for k, r in items), key=lambda x: -x[0])
    return [(k, r) for s, k, r in ranked[:count] if s]


def clip(text, limit):
    return text if len(text) <= limit else text[:limit] + " ..."


def main():
    words = [w.lower() for w in sys.argv[1:] if len(w) > 2]
    if not words:
        sys.exit("usage: find-route.py <words from the task>")
    skills = []
    for index in sorted((ROOT / ".claude/routes").glob("route-*.md")):
        skills += re.findall(r"^- `([^`]+)`: (.*)$", index.read_text(), re.M)
    for name, desc in best(words, skills, 6):
        print(f".claude/skills/{name}/SKILL.md  {clip(desc, 100)}")
    rows = []
    for number, line in enumerate((ROOT / ".claude/ROUTING.md").read_text().splitlines(), 1):
        cells = line.split(" | ")
        if line.startswith("|") and len(cells) > 1:
            rows.append((cells[0].strip("| *"), f"{number}\x00{' | '.join(cells[1:])}"))
    for task, packed in best(words, rows, 3):
        number, rest = packed.split("\x00", 1)
        print(f"\nROUTING.md:{number}  {clip(task, 120)}\n  {clip(rest.rstrip(' |'), 400)}")


if __name__ == "__main__":
    main()
