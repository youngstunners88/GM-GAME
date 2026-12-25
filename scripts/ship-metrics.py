#!/usr/bin/env python3
"""How fast and how reliably finished work reaches players, measured from GitHub's runs and git history.

  report [--days N] [--json FILE]   the numbers, for one window
  report --until ISO                the window that ends then; run it twice to compare before and after
  learn RUN_ID                      add one finished run to the shared state and name what is slowest and fails most
  gates RUN_ID [--write]            seconds per gate of one parallel check; --write updates ops/shipping/gate-times.json

Reads only GitHub's own API through `gh`. Finished runs never change, so they are kept in .git/ship-metrics/.
"""
import argparse, collections, concurrent.futures as futures, datetime, importlib.util, json, os, re, statistics, subprocess, sys, time

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))


def _load(name, file):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, file))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


train = _load("ship_train", "ship-train.py")
baton, git = train.baton, train.git
TIMES = os.path.join(os.path.dirname(HERE), "ops/shipping/gate-times.json")
KEEP_RUNS = 40
GATE_LINE = re.compile(r"GATE_(OK  |FAIL) +([\d.]+)s ([\w#.-]+)")
OLD_FAIL = re.compile(r"(?:GATE_MISSING|GODOT_EXIT \d+|GATE_FAIL(?:ED)?) ([\w.-]+)")


def api(path):
    r = subprocess.run(["gh", "api", f"repos/{train.repo()}/{path}"], capture_output=True, text=True, timeout=90)
    if r.returncode:
        raise RuntimeError(f"gh api {path}: {r.stderr.strip()[:200]}")
    return r.stdout


def cache(name, make, keep=lambda _: True):
    folder = os.path.join(git("rev-parse", "--absolute-git-dir"), "ship-metrics")
    path = os.path.join(folder, name)
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    value = make()
    if keep(value):
        os.makedirs(folder, exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            json.dump(value, f)
    return value


def stamp(text):
    return datetime.datetime.fromisoformat(text.replace("Z", "+00:00")).timestamp()


def runs_between(start, end, branch=""):
    """Every run of the full check created in the window, newest first."""
    day = lambda t: time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(t))
    out, page = [], 1
    while True:
        got = json.loads(api(f"actions/workflows/{train.WORKFLOW}/runs?per_page=100&page={page}&created={day(start)}..{day(end)}" + (f"&branch={branch}" if branch else "")))
        out += got["workflow_runs"]
        if len(got["workflow_runs"]) < 100 or page == 10:
            return out
        page += 1


def summary(run):
    """One finished run in a few fields. A rerun is a new attempt, so the attempt is part of the name."""
    def make():
        jobs, page = [], 1
        while True:
            got = json.loads(api(f"actions/runs/{run['id']}/attempts/{run['run_attempt']}/jobs?per_page=100&page={page}"))["jobs"]
            jobs += got
            if len(got) < 100:
                break
            page += 1
        begun = [stamp(j["started_at"]) for j in jobs if j.get("started_at") and j["conclusion"] != "skipped"]
        ended = [stamp(j["completed_at"]) for j in jobs if j.get("completed_at") and j["conclusion"] != "skipped"]
        steps, failed, first_fail, live, last = {}, [], None, None, None
        for j in jobs:
            for s in j.get("steps") or []:
                if not s.get("started_at") or not s.get("completed_at"):
                    continue
                name, done = s["name"], stamp(s["completed_at"])
                steps[name] = max(steps.get(name, 0), round(done - stamp(s["started_at"])))
                if s["conclusion"] == "failure":
                    failed.append([name, j["name"], j["id"]])
                    first_fail = min(first_fail or done, done)
                if s["conclusion"] == "cancelled":
                    last = name
                if name == train.DEPLOY_STEP and s["conclusion"] == "success":
                    live = done
        start = min(begun, default=stamp(run["run_started_at"]))
        longest = max((stamp(j["completed_at"]) - stamp(j["started_at"]) for j in jobs
                       if j.get("completed_at") and j.get("started_at")), default=0)
        return {"id": run["id"], "branch": run["head_branch"], "sha": run["head_sha"], "result": run["conclusion"],
                "queued": round(start - stamp(run["run_started_at"])), "start": start, "seconds": round(max(ended, default=start) - start),
                "job_seconds": round(sum(stamp(j["completed_at"]) - stamp(j["started_at"]) for j in jobs
                                         if j.get("completed_at") and j.get("started_at"))),
                "longest_job": round(longest), "steps": steps, "failed": failed, "live": live, "stopped_in": last,
                "first_failure": round(first_fail - start) if first_fail else None}
    return cache(f"run-{run['id']}-{run['run_attempt']}.json", make)


def failing_gates(s):
    """Names of the gates that failed, from the failed jobs' logs. Falls back to the step's name."""
    def make():
        names = []
        for step, _, job in s["failed"]:
            log = api(f"actions/jobs/{job}/logs")
            lines = [l for l in log.split("\n") if "GATE_FAIL" in l or "GATE_MISSING" in l or "GODOT_EXIT" in l]
            text = "\n".join(l for l in lines if 'echo "G' not in l)
            hit = [m[2] for m in GATE_LINE.findall(text)] or [re.sub(r"(-tests)?\.log$", "", n) for n in OLD_FAIL.findall(text)]
            names += hit or [step]
        return list(dict.fromkeys(names))
    return cache(f"gates-{s['id']}-{s['failed'][0][2]}.json", make) if s["failed"] else []


def kind(branch):
    return "master" if branch == "master" else "train" if branch.startswith("claude/train-") else "branch"


MARK_DAYS = 6  # a mark older than this is not looked for


def ready_to_live(done, start, end):
    """[(branch, minutes from the ready mark to the deploy that carried it)] for work that went live in the window.
    `done` has to reach back before the window: a mark belongs to the first deploy that contains it, not the first one measured."""
    deploys = sorted((s["live"], s["sha"]) for s in done if s["live"] and git("cat-file", "-t", s["sha"], check=False) == "commit")
    since = f"--since={int(start) - MARK_DAYS * 86400}"
    seen, live = set(), {}
    for when, sha in deploys:
        for line in git("log", sha, since, "--grep=^ship: ready ", "--format=%H %ct %s").splitlines():
            mark, marked, subject = line.split(" ", 2)
            if mark not in seen:
                seen.add(mark)
                branch = subject.removeprefix("ship: ready ")
                live[(branch, when)] = max(live.get((branch, when), 0), int(marked))
    out = [(b, (when - marked) / 60) for (b, when), marked in live.items() if start <= when <= end]
    return sorted(out, key=lambda x: x[1])


def middle(values):
    values = sorted(values)
    return {"n": len(values), "median": round(statistics.median(values), 1), "p90": round(values[min(len(values) - 1, int(len(values) * .9))], 1),
            "worst": round(values[-1], 1)} if values else {"n": 0}


def measure(start, end):
    train.fetch()
    runs = [r for r in runs_between(start, end) if r["status"] == "completed"]
    with futures.ThreadPoolExecutor(12) as pool:
        done = list(pool.map(summary, runs))
        gates = dict(zip((s["id"] for s in done), pool.map(failing_gates, done)))
    passed = [s for s in done if s["result"] == "success"]
    failed = [s for s in done if s["result"] == "failure"]
    limits = [s for s in done if s["result"] == "cancelled" and s["longest_job"] > 5400]
    seen, again = {}, []
    for s in sorted(passed, key=lambda s: s["start"]):
        key = train.tree_key(s["sha"])
        if key and key in seen:
            again.append(s)
        elif key:
            seen[key] = s["id"]
    known = {s["id"] for s in done}
    with futures.ThreadPoolExecutor(12) as pool:
        earlier = list(pool.map(summary, [r for r in runs_between(start - (MARK_DAYS + 1) * 86400, end, "master")
                                          if r["status"] == "completed" and r["id"] not in known]))
    live = ready_to_live(done + earlier, start, end)
    count = collections.Counter(g for s in failed for g in gates[s["id"]])
    steps = collections.defaultdict(list)
    for s in passed:
        for name, sec in s["steps"].items():
            steps[name].append(sec)
    return {
        "from": baton.clock(start), "to": baton.clock(end), "runs": len(done),
        "ready_to_live_min": middle([m for _, m in live]), "ready_to_live": [[b, round(m)] for b, m in live],
        "full_check_min": {k: middle([s["seconds"] / 60 for s in passed if kind(s["branch"]) == k]) for k in ("branch", "train", "master")},
        "first_failure_min": middle([s["first_failure"] / 60 for s in failed if s["first_failure"] is not None]),
        "wait_for_machine_min": middle([s["queued"] / 60 for s in done if s["queued"] >= 0]),
        "failed": {"runs": len(failed), "percent": round(100 * len(failed) / max(1, len(failed) + len(passed))),
                   "by_gate": count.most_common(12)},
        "wasted": {"stopped_by_time_limit": len(limits), "stopped_just_before": collections.Counter(s["stopped_in"] for s in limits).most_common(5),
                   "passed_again_on_same_content": len(again), "machine_hours": round(sum(s["job_seconds"] for s in limits + again + failed) / 3600, 1),
                   "of_machine_hours": round(sum(s["job_seconds"] for s in done) / 3600, 1)},
        "slowest_steps_sec": sorted(((n, round(statistics.median(v))) for n, v in steps.items()), key=lambda x: -x[1])[:8],
    }


def show(m):
    line = lambda d, unit="min": f"{d['median']} {unit} typical, {d['p90']} for the slowest tenth, {d['worst']} worst ({d['n']})" if d["n"] else "nothing measured"
    print(f"{m['from']} to {m['to']}: {m['runs']} finished runs\n")
    print(f"ready to live      {line(m['ready_to_live_min'])}")
    for k, d in m["full_check_min"].items():
        print(f"full check, {k:6} {line(d)}")
    print(f"first failure at   {line(m['first_failure_min'])}")
    print(f"wait for a machine {line(m['wait_for_machine_min'])}")
    f, w = m["failed"], m["wasted"]
    print(f"\nfailed runs: {f['runs']} ({f['percent']}%). Most often: " + (", ".join(f"{g} x{n}" for g, n in f["by_gate"][:8]) or "-"))
    print(f"wasted: {w['machine_hours']} of {w['of_machine_hours']} machine hours; {w['stopped_by_time_limit']} runs hit the time limit"
          f" ({', '.join(f'{n} in {s}' for s, n in w['stopped_just_before'])}); {w['passed_again_on_same_content']} repeated a check that had passed on the same content")
    print("slowest steps: " + ", ".join(f"{n} {s}s" for n, s in m["slowest_steps_sec"]))


def gate_seconds(run_id):
    """{gate: seconds} and [failed gates] from the logs of a parallel check."""
    jobs = json.loads(api(f"actions/runs/{run_id}/jobs?per_page=100"))["jobs"]
    seconds, failed = {}, []
    with futures.ThreadPoolExecutor(8) as pool:
        for log in pool.map(lambda j: api(f"actions/jobs/{j['id']}/logs"), [j for j in jobs if "part" in j["name"] and j["conclusion"] != "skipped"]):
            for state, sec, name in GATE_LINE.findall(log):
                seconds[name] = float(sec)
                if state == "FAIL":
                    failed.append(name)
    return seconds, failed


def learn(run_id):
    """Add a finished run to the shared state. Safe to call twice."""
    run = json.loads(api(f"actions/runs/{run_id}"))
    s = summary(run)
    seconds, _ = gate_seconds(run_id)
    slow = max(seconds.items(), key=lambda x: x[1], default=None) or max(s["steps"].items(), key=lambda x: x[1], default=("?", 0))
    entry = {"id": s["id"], "at": round(s["start"]), "branch": s["branch"], "result": s["result"], "min": round(s["seconds"] / 60, 1),
             "failed": failing_gates(s)[:5], "slow": [slow[0], round(slow[1])]}

    def change(rec):
        kept = [r for r in rec.get("runs") or [] if r["id"] != entry["id"]]
        rec["runs"] = sorted(kept + [entry], key=lambda r: r["at"])[-KEEP_RUNS:]

    baton.update(change, f"measured run {run_id}: {entry['result']} in {entry['min']} min")
    print(baton.health({"runs": [entry]}))


def write_gates(run_id, write):
    seconds, failed = gate_seconds(run_id)
    if not seconds:
        sys.exit("that run has no gate times; it has to be a parallel check")
    for name, sec in sorted(seconds.items(), key=lambda x: -x[1])[:15]:
        print(f"{sec:7.1f}  {name}")
    print(f"{len(seconds)} gates, {sum(seconds.values()):.0f}s together, {len(failed)} failed")
    if write:
        old = json.load(open(TIMES)) if os.path.exists(TIMES) else {}
        with open(TIMES, "w") as f:
            json.dump({"seconds": dict(sorted({**old.get("seconds", {}), **seconds}.items()))}, f, indent=1)
            f.write("\n")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("cmd", nargs="?", default="report", choices=("report", "learn", "gates"))
    p.add_argument("run", nargs="?")
    p.add_argument("--days", type=float, default=1)
    p.add_argument("--until")
    p.add_argument("--json")
    p.add_argument("--write", action="store_true")
    a = p.parse_args()
    os.chdir(git("rev-parse", "--show-toplevel"))
    if a.cmd == "report":
        end = stamp(a.until) if a.until else time.time()
        m = measure(end - a.days * 86400, end)
        show(m)
        if a.json:
            with open(a.json, "w") as f:
                json.dump(m, f, indent=1)
    elif not a.run:
        sys.exit(f"{a.cmd} needs a run id")
    elif a.cmd == "learn":
        learn(a.run)
    else:
        write_gates(a.run, a.write)


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, subprocess.CalledProcessError) as e:
        sys.exit(f"ship-metrics: {e}")
