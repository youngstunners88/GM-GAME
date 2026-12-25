#!/usr/bin/env python3
"""The looks the founder has fixed, and the questions a picture must answer before one counts as met.

  touched [--since REF]          which fixed looks do the changes since REF (default origin/master) put at risk?
  board PLAN [--dir DIR]         his picture beside the plan's, one board per moment: DIR/out/PLAN/board_N.jpg
  said PLAN "WORDS" --ask "Q"    the founder disagrees with a verdict: keep his words, and ask Q in every later pass

Looks: ops/playtest/STANDARDS.json. His corrections: ops/playtest/FOUNDER.json. Skill: founder-eye.
"""
import argparse
import fnmatch
import glob
import json
import os
import subprocess
import sys
import tempfile
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOOKS = "ops/playtest/STANDARDS.json"
FOUNDER = "ops/playtest/FOUNDER.json"
PLANS = "tools/live_playtest/plans"
MIN_SEEN = 25  # characters: long enough to say what is in the picture


def load(path, default=None):
    full = os.path.join(ROOT, path)
    if not os.path.exists(full):
        return default
    with open(full) as f:
        return json.load(f)


def looks():
    return load(LOOKS, {})


def plan_look(plan):
    return (load(f"{PLANS}/{plan}.json", {}) or {}).get("standard")


def touched(paths, table=None):
    """{look: [changed files it watches]}"""
    table = looks() if table is None else table
    hits = {n: [p for p in paths if any(fnmatch.fnmatchcase(p, w) for w in look["watch"])] for n, look in table.items()}
    return {n: h for n, h in hits.items() if h}


def questions(plan, look=None, table=None, said=None):
    """{id: question} for one plan: its look's, then the ones the founder's corrections added."""
    table = looks() if table is None else table
    look = plan_look(plan) if look is None else look
    said = load(FOUNDER, []) if said is None else said
    out = dict(table[look]["questions"]) if look in table else {}
    for i, s in enumerate(said):
        if s["plan"] == plan or (look and s.get("look") == look):
            out[f"founder_{i + 1}"] = s["ask"]
    return out


def refusals(verdicts, must, ask=questions):
    """Why this pass may not be recorded. must: plans whose look this train could have changed."""
    bad = [f"{p}: this train touched its look, so it needs a verdict" for p in must if p not in verdicts]
    for plan, v in verdicts.items():
        if v[0] not in ("pass", "fail", "unclear"):
            bad.append(f"{plan}: the verdict is pass, fail or unclear")
        if v[0] != "pass":
            continue
        answers = v[2] if len(v) > 2 else {}
        for q, text in ask(plan).items():
            a = answers.get(q)
            if not a:
                bad.append(f"{plan}: no answer to {q}: {text}")
            elif a[0] != "yes":
                bad.append(f"{plan}: {q} is '{a[0]}', so this is a fail (no) or unclear (cannot see it), not a pass")
            elif len(a) < 2 or len(a[1].strip()) < MIN_SEEN:
                bad.append(f"{plan}: {q}: say which picture and what is in it")
    return bad


def show(names, table, files=None):
    for n in names:
        look = table[n]
        print(f"\nFIXED LOOK {n}: {look['rule']}")
        if files:
            print("  changed: " + ", ".join(files[n][:4]) + (f" and {len(files[n]) - 4} more" if len(files[n]) > 4 else ""))
        print("  founder's pictures: " + ", ".join(look["pictures"]) + f"\n  skills: founder-eye, then {look['skill']}")
        for plan in look["plans"]:
            print(f"  {plan} has to answer yes to:")
            print("\n".join(f"    {k}: {q}" for k, q in questions(plan, n, table).items()))


def board(plan, folder):
    try:
        from PIL import Image, ImageDraw, ImageOps
    except ImportError:
        sys.exit("pip install pillow")
    look = plan_look(plan)
    if look not in looks():
        sys.exit(f"{plan} names no fixed look; add \"standard\" to the plan")
    out = os.path.join(folder, "out", plan)
    shots = sorted(p for p in glob.glob(out + "/*.jpg") if not os.path.basename(p).startswith("board"))
    if not shots:
        sys.exit(f"no pictures in {out}; play the plan first")
    for old in glob.glob(out + "/board_*.jpg"):
        os.remove(old)
    refs = [os.path.join(ROOT, p) for p in looks()[look]["pictures"]]
    w, h = 960, 540
    for page, group in enumerate(moments(shots)):
        cells = [("FOUNDER'S PICTURE", refs[page % len(refs)])] + [(os.path.basename(p)[:-4], p) for p in group]
        sheet = Image.new("RGB", (w * 2, (h + 24) * ((len(cells) + 1) // 2)), "white")
        for k, (label, path) in enumerate(cells):
            x, y = (k % 2) * w, (k // 2) * (h + 24)
            ImageDraw.Draw(sheet).text((x + 6, y + 6), label, fill="black")
            with Image.open(path) as im:
                sheet.paste(ImageOps.pad(im.convert("RGB"), (w, h), color="white"), (x, y + 24))
        sheet.save(f"{out}/board_{page + 1}.jpg", quality=88)
        print(f"{out}/board_{page + 1}.jpg")


def moments(shots, most=7):
    """Pictures named thing_moment go on one board per moment, so the same moment of every thing sits together; others follow in order."""
    groups = {}
    for p in shots:
        groups.setdefault(os.path.basename(p)[:-4].partition("_")[2], []).append(p)
    if len(groups) == len(shots):
        groups = {0: shots}
    return [g[i:i + most] for g in groups.values() for i in range(0, len(g), most)]


def say(plan, words, ask):
    if not os.path.exists(os.path.join(ROOT, PLANS, plan + ".json")):
        sys.exit(f"no plan {plan} in {PLANS}")
    if not ask.strip().endswith("?"):
        sys.exit("--ask is a yes/no question about a picture, where yes means he would be happy")
    said = load(FOUNDER, [])
    said.append({"plan": plan, "look": plan_look(plan), "said": words, "ask": ask, "date": time.strftime("%Y-%m-%d", time.gmtime())})
    with open(os.path.join(ROOT, FOUNDER), "w") as f:
        json.dump(said, f, indent=1)
        f.write("\n")
    print(f"kept. No pass of {plan} counts until its pictures answer: {ask}")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("touched").add_argument("--since", default="origin/master")
    b = sub.add_parser("board")
    b.add_argument("plan")
    b.add_argument("--dir", default=os.path.join(tempfile.gettempdir(), "gm-live"))
    s = sub.add_parser("said")
    s.add_argument("plan")
    s.add_argument("words")
    s.add_argument("--ask", required=True)
    a = p.parse_args()
    if a.cmd == "board":
        board(a.plan, a.dir)
    elif a.cmd == "said":
        say(a.plan, a.words, a.ask)
    else:
        r = subprocess.run(["git", "diff", "--name-only", f"{a.since}..."], cwd=ROOT, capture_output=True, text=True)
        if r.returncode:
            sys.exit(r.stderr.strip()[:200])
        hits = touched(r.stdout.splitlines())
        show(hits, looks(), hits) if hits else print("no fixed look is touched")


if __name__ == "__main__":
    main()
