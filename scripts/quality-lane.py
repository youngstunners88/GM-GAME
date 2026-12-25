#!/usr/bin/env python3
"""Who does what in the quality loop, and a check that each lane kept to its own files.

  route WORDS...              which lane handles this request
  check LANE [--since REF]    fail if the changes since REF (default HEAD) touch files outside the lane
  validate                    the lane table is sound: every skill exists, and no lane that builds can also judge

Lanes live in .claude/skills/quality-router/lanes.json.
"""
import argparse
import fnmatch
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKILLS = os.path.join(ROOT, ".claude/skills")
PLANS = "tools/live_playtest/plans/"
VERDICTS = "ops/playtest/LEDGER.json"


def table():
    with open(os.path.join(SKILLS, "quality-router/lanes.json")) as f:
        return json.load(f)


def allowed(path, patterns):
    return any(fnmatch.fnmatchcase(path, p) for p in patterns)


def route(text, lanes):
    """Lane names, best match first; a longer phrase counts for more than a short word."""
    text = text.lower()
    scores = {n: sum(len(w.split()) for w in lane["words"] if re.search(r"\b" + re.escape(w), text)) for n, lane in lanes.items()}
    return [n for n in sorted(scores, key=lambda n: -scores[n]) if scores[n]]


def git(*args):
    r = subprocess.run(("git",) + args, cwd=ROOT, capture_output=True, text=True)
    if r.returncode:
        sys.exit("git " + " ".join(args) + ": " + r.stderr.strip()[:200])
    return r.stdout


def goal_of(text):
    try:
        return json.loads(text).get("goal")
    except (ValueError, AttributeError):
        return None


def breaches(lane, changes, always):
    """changes: [(path, old text or None, new text or None)]"""
    bad = []
    for path, old, new in changes:
        if not allowed(path, lane["may_write"] + always):
            bad.append(f"{path}: not this lane's file")
        elif lane.get("keep_goal") and path.startswith(PLANS) and old is not None and goal_of(old) != goal_of(new or ""):
            bad.append(f"{path}: the goal was reworded or removed; the lane that judges may not move it")
    return bad


def changes_since(ref):
    base = git("merge-base", ref, "HEAD").strip()
    paths = git("diff", "--name-only", "-z", "--no-renames", base).split("\0") + git("ls-files", "-o", "--exclude-standard", "-z").split("\0")
    out = []
    for path in sorted({p for p in paths if p}):
        if not path.startswith(PLANS):
            out.append((path, None, None))
            continue
        old = subprocess.run(["git", "show", f"{base}:{path}"], cwd=ROOT, capture_output=True, text=True)
        full = os.path.join(ROOT, path)
        new = None
        if os.path.exists(full):
            with open(full) as f:
                new = f.read()
        out.append((path, old.stdout if old.returncode == 0 else None, new))
    return out


def problems(t):
    bad = []
    for name, lane in t["lanes"].items():
        skill = os.path.join(SKILLS, lane["skill"], "SKILL.md")
        if not os.path.exists(skill):
            bad.append(f"{name}: no skill {lane['skill']}")
        builds = allowed("src/x.gd", lane["may_write"])
        if builds and allowed(VERDICTS, lane["may_write"]):
            bad.append(f"{name}: may both change the game and write its verdicts")
        if builds and allowed(PLANS + "x.json", lane["may_write"]):
            bad.append(f"{name}: may both change the game and move its goals")
    return bad


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("route").add_argument("words", nargs="+")
    c = sub.add_parser("check")
    c.add_argument("lane")
    c.add_argument("--since", default="HEAD")
    sub.add_parser("validate")
    a = p.parse_args()
    t = table()
    lanes = t["lanes"]
    if a.cmd == "route":
        hits = route(" ".join(a.words), lanes)
        for n in hits or lanes:
            print(f"{n:9} {lanes[n]['skill']:17} {lanes[n]['job']}")
        if not hits:
            print("no clear match: pick by the job, or read .claude/skills/quality-router/SKILL.md")
        return 0
    if a.cmd == "check" and a.lane not in lanes:
        sys.exit("lanes: " + ", ".join(lanes))
    bad = problems(t) if a.cmd == "validate" else breaches(lanes[a.lane], changes_since(a.since), t["always_allowed"])
    print("\n".join(bad) if bad else "OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
