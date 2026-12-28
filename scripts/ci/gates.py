#!/usr/bin/env python3
"""Run the game's gates in parallel parts. The list of gates is the shell in export-game.yml; nothing is copied here.

  list                       every gate, its part and its measured seconds
  run --part I/N [--jobs J]  run one part; each gate's shell runs unchanged under `set -euo pipefail`
  verdict FOLDER             read the parts' results: every gate of the list ran once and passed, or exit 1
  audit                      prove that the parts together run every line of the gate steps, once
  compare OLD NEW            gates that run in workflow file OLD but not in NEW (exit 1 if any)

A gate is one test command plus the greps on its log. Parts are balanced with ops/shipping/gate-times.json.
"""
import argparse, concurrent.futures as futures, json, os, re, shutil, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WORKFLOW = os.path.join(ROOT, ".github/workflows/export-game.yml")
TIMES = os.path.join(ROOT, "ops/shipping/gate-times.json")
FIRST = "Script compile and excluded-texture checks"  # the gate section: from this step to the end of its job
AFTER = "Stamp the build tag"  # or up to here, in a workflow where one job does everything
# Machine set-up inside the gate steps. The part's job does these before any gate starts; `audit` counts them.
SETUP = (
    re.compile(r'^timeout \d+ "\$GODOT_BIN" --headless --import '),
    re.compile(r"^python3 -m pip install "),
    re.compile(r"^sudo apt-get "),
)
RUNS = re.compile(r"\$GODOT_BIN|python3 |node |bash ")
CHECKS = re.compile(r"\s*(grep|if|test|\{ grep|cat)\b")
CLOCK = re.compile(r"get_ticks_[mu]sec|get_frames_per_second|TIME_PROCESS")
DEFAULT_SECONDS = 20.0
EXPENSIVE_FIRST_FAILS = 3  # recent failures that move a gate to the front of its part


def step_scripts(path):
    """{step name: shell lines} for every `run` step of the gate section, whatever the steps are called."""
    out, name, body, inside = {}, None, None, False
    for line in open(path, encoding="utf-8").read().split("\n"):
        step = re.match(r"^      - (?:name|uses|run|id): ?(.*)$", line)
        if step:
            name, body = step.group(1).strip(), None
            inside = (inside or name == FIRST) and name != AFTER
        elif re.match(r"^ {0,4}\S", line) and not line.lstrip().startswith("#"):
            inside = False
        if not inside:
            continue
        run = re.match(r"^(?:      - |        )run: ?(.*)$", line)
        if run:
            if name in out:
                raise SystemExit(f"two gate steps are called {name!r}")
            body = out.setdefault(name, [])
            if run.group(1).strip() not in ("|", "|-", ">"):
                body.append(run.group(1))
        elif body is not None and (line.startswith("          ") or not line.strip()):
            body.append(line[10:])
        elif line.strip():
            body = None
    if FIRST not in out:
        raise SystemExit(f"{path}: the gate section must start with the step {FIRST!r}")
    return out


def complete(text):
    return subprocess.run(["bash", "-n"], input=text, text=True, capture_output=True).returncode == 0


def statements(body):
    """Split shell lines into complete top-level statements."""
    out, cur = [], []
    for line in body:
        if not cur and (not line.strip() or line.lstrip().startswith("#")):
            continue
        cur.append(line)
        opens = line.rstrip().endswith(("\\", "|", "||", "&&", "{", "(", "then", "do"))
        # One-line statements are the rule; bash itself judges anything that looks unfinished.
        simple = len(cur) == 1 and not opens and not re.search(r"<<|^\s*\($|\{\s*$", line)
        if simple or (not opens and complete("\n".join(cur))):
            out.append("\n".join(cur))
            cur = []
    if cur:
        raise SystemExit("unfinished shell in the workflow:\n" + "\n".join(cur)[:400])
    return out


def logs_of(text):
    return set(re.findall(r"(?<![\w)-])\w[\w-]*\.log", text)) | set(re.findall(r"[\w-]+-\*-tests\.log", text))


def name_of(text):
    m = re.search(r"(?:res://|--script )([\w/.-]+?)\.(?:tscn|gd)\b", text) or re.search(r"(?:python3|node|bash) ([\w/.-]+)", text)
    return os.path.basename(m.group(1)) if m else "shell"


def gates(path=WORKFLOW):
    """([{name, step, shell}], [set-up statements]) in file order."""
    out, setup, used = [], [], {}
    for step, body in step_scripts(path).items():
        fresh = True
        for text in statements(body):
            if text.strip() == "set -euo pipefail":
                continue
            if any(p.match(text) for p in SETUP):
                setup.append(text)
                continue
            logs = logs_of(text)
            owners = [g for g in out if g["logs"] & logs]
            if len(owners) > 1:
                raise SystemExit(f"one line reads the logs of {len(owners)} gates; split it:\n{text[:300]}")
            runner = bool(RUNS.search(re.split(r"\|\|", text)[0])) and not CHECKS.match(text)
            # A check goes to the gate that wrote its log. A line that only prepares belongs to the command after it.
            if owners:
                g = owners[0]
            elif fresh or not out[-1]["open"] and (runner or text.startswith("mkdir")):
                g = {"step": step, "shell": "", "logs": set()}
                out.append(g)
            else:
                g = out[-1]
            g["shell"] = f"{g['shell']}\n{text}".strip("\n")
            g["logs"] |= logs
            g["open"] = not RUNS.search(g["shell"])
            fresh = False
    for g in out:
        name = name_of(g["shell"])
        used[name] = used.get(name, 0) + 1
        g["name"] = name if used[name] == 1 else f"{name}#{used[name]}"
        g.pop("open")
        g["logs"] = sorted(g["logs"])
    return out, setup


def alone(g):
    """A test that reads the clock is measured on an otherwise idle machine. So is anything that starts its own parallel jobs."""
    if "xargs -P" in g["shell"]:
        return True
    for path in re.findall(r"res://([\w/.-]+?)\.(?:tscn|gd)\b", g["shell"]):
        try:
            with open(os.path.join(ROOT, path + ".gd"), encoding="utf-8", errors="replace") as f:
                if CLOCK.search(f.read()):
                    return True
        except OSError:
            pass
    return False


def times():
    try:
        return json.load(open(TIMES, encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def split(found, parts, jobs=1):
    """Longest gate first onto the part that would finish earliest. Inside a part, often-failing gates go first, then long ones."""
    data = times()
    secs, fails = data.get("seconds", {}), data.get("recent_failures", {})
    cost = lambda g: float(secs.get(g["name"], DEFAULT_SECONDS))
    for g in found:
        g["alone"] = alone(g)
    single, shared, longest, out = [0.0] * parts, [0.0] * parts, [0.0] * parts, [[] for _ in range(parts)]
    ends = lambda i, extra=0.0: single[i] + max((shared[i] + extra) / jobs, longest[i], extra)
    for g in sorted(found, key=lambda g: (-cost(g), g["name"])):
        c = cost(g)
        i = min(range(parts), key=lambda i: (ends(i) + c if g["alone"] else ends(i, c), i))
        out[i].append(g)
        if g["alone"]:
            single[i] += c
        else:
            shared[i] += c
            longest[i] = max(longest[i], c)
    for part in out:
        part.sort(key=lambda g: (g["alone"], fails.get(g["name"], 0) < EXPENSIVE_FIRST_FAILS, -cost(g), g["name"]))
    return out, [ends(i) for i in range(parts)]


def run_gate(g, base):
    """Run one gate's shell in the project with its own save folder. (exit code, seconds, output)."""
    home = tempfile.mkdtemp(prefix="gate-", dir=base)
    env = {**os.environ, "XDG_DATA_HOME": os.path.join(home, "data"), "XDG_CONFIG_HOME": os.path.join(home, "config")}
    start = time.time()
    r = subprocess.run(["bash", "-c", "set -euo pipefail\n" + g["shell"]], cwd=ROOT, env=env, stdin=subprocess.DEVNULL,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
    shutil.rmtree(home, ignore_errors=True)
    return r.returncode, time.time() - start, r.stdout


def run(part, parts, jobs, only, keep_going):
    found, _ = gates()
    for g in found:
        g["alone"] = jobs > 1 and alone(g)
    if only:
        chosen = [g for g in found if g["name"] in only]
        if len(chosen) != len(set(only)):
            sys.exit("no such gate: " + ", ".join(set(only) - {g["name"] for g in chosen}))
    else:
        chosen = split(found, parts, jobs)[0][part - 1]
    base = tempfile.mkdtemp(prefix="gates-")
    failed, seconds = [], {}

    def report(g, result):
        if result is None:
            print(f"GATE_NOT_RUN {g['name']}: an earlier gate failed", flush=True)
            return
        code, took, text = result
        seconds[g["name"]] = round(took, 1)
        print(f"GATE_{'OK  ' if code == 0 else 'FAIL'} {took:6.1f}s {g['name']}{' (alone)' if g['alone'] else ''}", flush=True)
        if code:
            failed.append(g["name"])
            print(f"::group::{g['name']} output\n{text[-12000:]}\n::endgroup::")
            print(f"::error title=Gate failed::{g['name']} (step: {g['step']}) exit {code}", flush=True)

    job = lambda g: (g, None if failed and not keep_going else run_gate(g, base))
    with futures.ThreadPoolExecutor(jobs) as pool:
        for done in futures.as_completed([pool.submit(job, g) for g in chosen if not g["alone"]]):
            report(*done.result())
    for g in chosen:
        if g["alone"]:
            report(*job(g))
    shutil.rmtree(base, ignore_errors=True)
    with open(os.path.join(os.environ.get("RUNNER_TEMP", tempfile.gettempdir()), f"gate-times-{part}.json"), "w") as f:
        json.dump({"seconds": seconds, "failed": failed}, f, indent=1)
    print(f"PART {part}/{parts}: {len(seconds)} of {len(chosen)} gates ran, {len(failed)} failed: {', '.join(failed) or '-'}")
    return 1 if failed or len(seconds) != len(chosen) else 0


def audit(parts, jobs):
    """Every shell line of the gate steps is in exactly one gate or in the set-up, and every gate is in one part."""
    found, setup = gates()
    want = []
    for body in step_scripts(WORKFLOW).values():
        want += [t for t in statements(body) if t.strip() != "set -euo pipefail"]
    have = "\n".join([g["shell"] for g in found] + setup).split("\n")
    lost = sorted("\n".join(want).split("\n")) != sorted(have)
    placed = [g["name"] for p in split(found, parts, jobs)[0] for g in p]
    twice = len(placed) != len(set(placed)) or sorted(placed) != sorted(g["name"] for g in found)
    logs = [l for g in found for l in g["logs"]]
    shared = {l for l in logs if logs.count(l) > 1}
    print(f"{len(found)} gates + {len(setup)} set-up lines from {len(want)} statements in {len(step_scripts(WORKFLOW))} steps; {parts} parts")
    for bad, why in ((lost, "a line of the gate steps is missing"), (twice, "a gate is missing from the parts or runs twice"),
                     (shared, f"gates share a log: {shared}")):
        if bad:
            print(f"AUDIT FAILED: {why}")
            return 1
    print("AUDIT OK: every line runs, once")
    unknown = [g["name"] for g in found if g["name"] not in times().get("seconds", {})]
    if unknown:
        print(f"::notice title=Gate times are old::{len(unknown)} gates have no measured time, so the machines finish unevenly. "
              "After a green full check: python3 scripts/ship-metrics.py gates <run id> --write")
    return 0


def verdict(folder):
    ran, failed = [], []
    for base, _, names in os.walk(folder):
        for n in names:
            if re.fullmatch(r"gate-times-\d+\.json", n):
                with open(os.path.join(base, n)) as f:
                    got = json.load(f)
                ran += got["seconds"]
                failed += got["failed"]
    want = [g["name"] for g in gates()[0]]
    missing, extra = sorted(set(want) - set(ran)), sorted(set(ran) - set(want))
    print(f"{len(want)} gates in the list, {len(ran)} ran, {len(failed)} failed")
    for title, names in (("FAILED", failed), ("DID NOT RUN", missing), ("NOT IN THE LIST", extra), ("RAN TWICE", [n for n in set(ran) if ran.count(n) > 1])):
        if names:
            print(f"{title}: {', '.join(names)}")
    return 1 if failed or sorted(ran) != sorted(want) else 0


def compare(old, new):
    key = lambda path: {g["shell"]: g["name"] for g in gates(path)[0]}
    a, b = key(old), key(new)
    gone = [n for s, n in a.items() if s not in b]
    print(f"old {len(a)} gates, new {len(b)} gates, {len(gone)} of the old ones not in the new file word for word")
    for n in gone:
        print("  ", n)
    return 1 if gone else 0


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("cmd", choices=("list", "run", "verdict", "audit", "compare"))
    p.add_argument("files", nargs="*")
    p.add_argument("--part", default="1/1")
    p.add_argument("--jobs", type=int, default=1)
    p.add_argument("--only", action="append")
    p.add_argument("--keep-going", action="store_true")
    a = p.parse_args()
    part, parts = (int(x) for x in a.part.split("/"))
    if a.cmd == "run":
        return run(part, parts, a.jobs, a.only, a.keep_going)
    if a.cmd == "verdict":
        return verdict(a.files[0])
    if a.cmd == "audit":
        return audit(parts, a.jobs)
    if a.cmd == "compare":
        return compare(*a.files)
    found, setup = gates()
    chosen, load = split(found, parts, a.jobs)
    secs = times().get("seconds", {})
    for i, gs in enumerate(chosen, 1):
        print(f"part {i}: {len(gs)} gates, about {load[i - 1]:.0f}s")
        for g in gs:
            print(f"  {secs.get(g['name'], '?'):>6} {g['name']}{' (alone)' if a.jobs > 1 and g['alone'] else ''}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
