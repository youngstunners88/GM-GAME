#!/usr/bin/env python3
"""Measure before optimising, and prove the gain after (docs/performance/OPTIMIZATION.md).

  perf.py rank                                 the slowest gates of the full check
  perf.py profile NAME -- COMMAND...           where a python, bash or Godot command spends its time
  perf.py before NAME [-n 5] -- COMMAND...     the number before the change
  perf.py after NAME                           the same command again, and the verdict
  perf.py report [--check]                     rebuild shipped-optimizations.md

The verdict is WIN only when exit code and output are the same as before, every run after is
faster than every run before, and the typical run is at least 5 percent faster.
--ignore REGEX (before) leaves out output lines that always differ, such as a clock or a temp path.
"""
import argparse
import hashlib
import json
import os
import platform
import pstats
import re
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOME = Path(os.environ.get("PERF_DIR", ROOT / "docs/performance"))
MIN_GAIN = 0.05


def real_env():
    """The caller's environment. Python swaps an empty locale for UTF-8, which slows grep many times over."""
    env = dict(os.environ)
    try:
        if b"LC_CTYPE=" not in Path("/proc/self/environ").read_bytes():
            env.pop("LC_CTYPE", None)
    except OSError:
        pass
    return env


def machine():
    cpu = platform.processor() or platform.machine()
    try:
        cpu = re.search(r"model name\s*:\s*(.*)", Path("/proc/cpuinfo").read_text())[1]
    except (OSError, TypeError):
        pass
    return f"{cpu} x{os.cpu_count()}"


def commit():
    got = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, capture_output=True, text=True)
    return got.stdout.strip()


def measure(command, runs, ignore):
    seconds, seen = [], set()
    # The first run reads files from disk and is not counted: it would make any "after" look like a gain.
    subprocess.run(command, cwd=ROOT, env=real_env(), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(runs):
        start = time.perf_counter()
        done = subprocess.run(command, cwd=ROOT, env=real_env(), stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        seconds.append(round(time.perf_counter() - start, 4))
        lines = done.stdout.decode(errors="replace").splitlines()
        kept = "\n".join(line for line in lines if not (ignore and re.search(ignore, line)))
        seen.add((done.returncode, hashlib.sha256(kept.encode()).hexdigest()[:16]))
    if len(seen) > 1:
        sys.exit("The command does not give the same output twice, so a change could not be checked. "
                 "Leave the changing lines out with --ignore REGEX.")
    code, output = seen.pop()
    return {"seconds": seconds, "typical": round(statistics.median(seconds), 4),
            "exit": code, "output": output, "commit": commit()}


def verdict(old, new):
    if new["exit"] != old["exit"]:
        return "REJECTED", f"exit code was {old['exit']}, is now {new['exit']}"
    if new["output"] != old["output"]:
        return "REJECTED", "the output changed"
    gain = 1 - new["typical"] / old["typical"]
    if max(new["seconds"]) >= min(old["seconds"]) or gain < MIN_GAIN:
        return "NO GAIN", "the difference is not larger than the noise"
    return "WIN", f"{old['typical'] / new['typical']:.1f}x faster"


def bench_file(name):
    if not re.fullmatch(r"[a-z0-9][a-z0-9-]*", name):
        sys.exit("NAME is lower case letters, digits and dashes.")
    return HOME / "benchmarks" / f"{name}.json"


def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=1) + "\n")


def before(name, command, runs, ignore):
    path = bench_file(name)
    if path.exists():
        sys.exit(f"{path.name} exists. Finish it with 'after', or choose a new name.")
    if runs < 3:
        sys.exit("At least 3 runs, or noise cannot be told from a gain.")
    data = {"command": command, "ignore": ignore, "machine": machine(), "before": measure(command, runs, ignore)}
    save(path, data)
    print(f"before: {data['before']['typical']} s typical, exit {data['before']['exit']}")
    if data["before"]["exit"]:
        print("Warning: the command fails. Check that this is what you meant to measure.")


def after(name):
    path = bench_file(name)
    if not path.exists():
        sys.exit("No 'before' number, so no gain can be shown. Go back to the old code and run 'before' first.")
    data = json.loads(path.read_text())
    if data["machine"] != machine():
        sys.exit(f"'before' was measured on {data['machine']}. Measure both on one machine.")
    data["after"] = measure(data["command"], len(data["before"]["seconds"]), data["ignore"])
    data["verdict"], data["why"] = verdict(data["before"], data["after"])
    save(path, data)
    print(f"{data['before']['typical']} s -> {data['after']['typical']} s: {data['verdict']}, {data['why']}")
    report(False)
    return data["verdict"] != "WIN"


def report_text():
    rows = []
    for path in sorted((HOME / "benchmarks").glob("*.json")):
        d = json.loads(path.read_text())
        if d.get("verdict") == "WIN":
            rows.append(f"| {path.stem} | {d['before']['typical']} s | {d['after']['typical']} s | {d['why']} | `{' '.join(d['command'])}` |")
    return ("# Proven speedups\n\nWritten by `python3 scripts/perf.py report` from `benchmarks/`. Do not edit; on a merge conflict run it again.\n"
            "Seconds are from the machine named in each benchmark file, not from the player's browser.\n\n"
            "| Name | Before | After | Gain | Command |\n|---|---|---|---|---|\n" + "\n".join(rows) + "\n")


def report(check):
    path = HOME / "shipped-optimizations.md"
    text = report_text()
    if check:
        same = path.exists() and path.read_text() == text
        print("up to date" if same else "shipped-optimizations.md is out of date: run perf.py report")
        return not same
    path.write_text(text)
    return False


def bash_rows(command, log):
    # bash started by root ignores PS4 from the environment, so a start file sets it.
    start_file = Path(log).with_name("start.sh")
    start_file.write_text(f"""exec 9>>'{log}'
BASH_XTRACEFD=9
PS4='+PERF ${{EPOCHREALTIME}} ${{BASH_SOURCE##*/}}:${{LINENO}} '
unset BASH_ENV
set -x
""")
    code = subprocess.run(command, cwd=ROOT, env=dict(real_env(), BASH_ENV=str(start_file)),
                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode
    end = time.time()
    marks = [(float(m[1]), f"{m[2]} {m[3]}") for m in
             re.finditer(r"^\++PERF (\d+\.\d+) (\S+) (.*)$", Path(log).read_text(errors="replace"), re.M)]
    cost = defaultdict(float)
    for (start, what), following in zip(marks, [m[0] for m in marks[1:]] + [end]):
        cost[what] += following - start
    return code, cost


def python_rows(command, log):
    code = subprocess.run([command[0], "-m", "cProfile", "-o", log, *command[1:]], cwd=ROOT, env=real_env(),
                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode
    if not Path(log).stat().st_size:
        sys.exit("The profiler wrote nothing: the command was cut off.")
    stats = pstats.Stats(log).stats
    return code, {f"{Path(f).name}:{line} {name} (called {n} times)": own for (f, line, name), (_, n, own, _, _) in stats.items()}


def godot_rows(command, log):
    """Godot's own script profiler. It writes about one frame a second, so a long test that lives in few frames is covered whole
    and a test that plays frames is sampled. The first frame is the loading; it is left out when others follow."""
    with open(log, "w") as out:
        code = subprocess.run([command[0], "-d", "--profiling", *command[1:]], cwd=ROOT, env=real_env(),
                              stdin=subprocess.DEVNULL, stdout=out, stderr=subprocess.STDOUT).returncode
    frames = Path(log).read_text(errors="replace").split("FRAME: total: ")[1:]
    if len(frames) > 3:
        frames = frames[1:]
        print(f"{len(frames)} sampled frames")
    cost, calls = defaultdict(float), defaultdict(int)
    for frame in frames:
        for m in re.finditer(r"^\d+:(\S.*)\n\ttotal: \S+ % \tself: ([\d.e-]+)/\S+ % tcalls: (\d+)", frame, re.M):
            cost[m[1]] += float(m[2])
            calls[m[1]] += int(m[3])
    if not cost:
        sys.exit("No profile came back: the scene did not run, or it was cut off in its first frame.")
    return code, {f"{what.replace('res://', '')} (called {calls[what]} times)": sec for what, sec in cost.items()}


def profile(name, command):
    bench_file(name)
    tool = Path(command[0]).name
    kind = bash_rows if tool in ("bash", "sh") else python_rows if tool.startswith("python") else godot_rows if tool.lower().startswith("godot") else None
    if not kind:
        sys.exit("profile reads 'python3 file.py', 'bash file.sh' and a Godot program with a scene. See the table in OPTIMIZATION.md for other probes.")
    command = [shutil.which(command[0]) or command[0], *command[1:]]
    with tempfile.TemporaryDirectory() as tmp:
        code, cost = kind(command, str(Path(tmp) / "profile"))
    total = sum(cost.values()) or 1
    lines = [f"{sec:8.2f} s {sec / total:5.0%}  {what[:170]}" for what, sec in sorted(cost.items(), key=lambda i: -i[1])[:15]]
    text = f"{' '.join(command[1:])}\ntotal {total:.2f} s with the profiler on, exit {code}, commit {commit()}\n" + "\n".join(lines) + "\n"
    out = HOME / "profiles" / f"{name}.txt"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(text)
    print(text)


def rank():
    seconds = json.loads((ROOT / "ops/shipping/gate-times.json").read_text())["seconds"]
    total = sum(seconds.values())
    print(f"{len(seconds)} gates, {total / 60:.0f} machine minutes per full check")
    for gate, sec in sorted(seconds.items(), key=lambda i: -i[1])[:15]:
        print(f"{sec:7.0f} s {sec / total:5.1%}  {gate}")


def main():
    argv, command = sys.argv[1:], []
    if "--" in argv:
        cut = argv.index("--")
        argv, command = argv[:cut], argv[cut + 1:]
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("what", choices=["rank", "profile", "before", "after", "report"])
    p.add_argument("name", nargs="?")
    p.add_argument("-n", type=int, default=5)
    p.add_argument("--ignore", default="")
    p.add_argument("--check", action="store_true")
    a = p.parse_args(argv)
    if a.what == "rank":
        return rank()
    if a.what == "report":
        return report(a.check)
    if not a.name or (a.what != "after" and not command):
        p.error("NAME is needed, and for profile and before also -- COMMAND")
    if a.what == "after":
        return after(a.name)
    if a.what == "before":
        return before(a.name, command, a.n, a.ignore)
    return profile(a.name, command)


if __name__ == "__main__":
    sys.exit(main())
