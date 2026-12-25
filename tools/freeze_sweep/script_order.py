#!/usr/bin/env python3
"""Split the scripts behind Episode 2's entry into load steps, so no single load compiles all of them.

  python3 tools/freeze_sweep/script_order.py           # rewrite src/episode2/ep2_load_steps.gd
  python3 tools/freeze_sweep/script_order.py --check   # fail if a step is missing or one step is too big
  python3 tools/freeze_sweep/script_order.py --tangle  # the largest group of scripts that all need each other

Each step loads a script with everything it uses that is not loaded yet. A larger STEP_LINES gives fewer, longer steps.
"""
import os
import re
import subprocess
import sys

ENTRY = "src/episode2/ep2_entry.gd"
OUT = "src/episode2/ep2_load_steps.gd"
STEP_LINES = int(os.environ.get("STEP_LINES", "3000"))
MAX_STEP_LINES = 16000


def read_scripts():
    names = subprocess.run(["git", "ls-files", "-c", "-o", "--exclude-standard", "src/*.gd"],
                           capture_output=True, text=True, check=True).stdout.split()
    return {f: re.sub(r"#.*", "", open(f, encoding="utf-8").read()) for f in names if os.path.exists(f)}


def read_uses(text):
    owner = {m[1]: f for f, t in text.items() if (m := re.search(r"^class_name (\w+)", t, re.M))}
    uses = {}
    for f, t in text.items():
        out = []
        for p in re.findall(r'(?:preload\(|extends )"res://([^"]+)"', t):
            if p.endswith(".gd"):
                out.append(p)
            elif p.endswith(".tscn") and os.path.exists(p):
                out += re.findall(r'path="res://([^"]+\.gd)"', open(p, encoding="utf-8").read())
        out += [owner[w] for w in re.findall(r"\b[A-Z]\w+\b", t) if w in owner]
        uses[f] = [x for x in dict.fromkeys(out) if x in text and x != f]
    return uses


def closure(f, uses):
    seen, stack = set(), [f]
    while stack:
        x = stack.pop()
        if x not in seen:
            seen.add(x)
            stack += uses[x]
    return seen


def order(uses):
    """Every script behind the entry, each after the ones it uses (as far as loops allow)."""
    done, result, stack = {ENTRY}, [], [(ENTRY, iter(uses[ENTRY]))]
    while stack:
        f, it = stack[-1]
        nxt = next((x for x in it if x not in done), None)
        if nxt is None:
            result.append(f)
            stack.pop()
        else:
            done.add(nxt)
            stack.append((nxt, iter(uses[nxt])))
    return result


def steps(text, uses):
    done, out = set(), []
    for f in order(uses):
        if f in done or f == ENTRY:
            continue
        new = closure(f, uses) - done
        lines = sum(text[x].count("\n") for x in new)
        if lines >= STEP_LINES:
            out.append((f, lines))
            done |= new
    return out, sum(text[x].count("\n") for x in closure(ENTRY, uses) - done)


def tangle(text, uses):
    reach = {f: closure(f, uses) for f in closure(ENTRY, uses)}
    groups = {frozenset(x for x in reach[f] if f in reach[x]) for f in reach}
    return max(groups, key=lambda g: sum(text[f].count("\n") for f in g))


def main():
    text = read_scripts()
    uses = read_uses(text)
    if "--tangle" in sys.argv:
        g = tangle(text, uses)
        print(len(g), "scripts,", sum(text[f].count("\n") for f in g), "lines")
        print(*sorted(g), sep="\n")
        return 0
    if "--check" in sys.argv:
        listed = re.findall(r'"res://([^"]+)"', open(OUT, encoding="utf-8").read())
        done, bad = set(), 0
        for f in listed + [ENTRY]:
            if f not in text:
                print("missing script:", f)
                bad = 1
                continue
            new = closure(f, uses) - done
            done |= new
            lines = sum(text[x].count("\n") for x in new)
            if lines > MAX_STEP_LINES:
                print(f"{f}: one step of {lines} lines (limit {MAX_STEP_LINES}). Rerun this script; if it stays too big, run --tangle.")
                bad = 1
        print("load steps:", "FAIL" if bad else f"ok, {len(listed) + 1} steps")
        return bad
    found, last = steps(text, uses)
    with open(OUT, "w", encoding="utf-8") as fh:
        fh.write("extends RefCounted\n## Episode 2's scripts in load order: each step compiles only what the steps before it did not.\n"
                 "## Written by tools/freeze_sweep/script_order.py.\n\nconst STEPS: Array[String] = [\n")
        fh.writelines(f'\t"res://{f}",\n' for f, _ in found)
        fh.write("]\n")
    for f, n in found + [(ENTRY, last)]:
        print(n, f)
    return 0


if __name__ == "__main__":
    sys.exit(main())
