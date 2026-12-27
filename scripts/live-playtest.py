#!/usr/bin/env python3
"""Play what itch is serving. One pass per merge train, not per branch: every train contains all earlier ones.

  pending            is there a live train nobody has played yet, and what did it bring?
  turn               take the live build for this session, so the other account does not play it too (run before fetch)
  brief PLAN         the prompt for the fresh session that fixes a failed plan (five parts, stands alone)
  fetch              download the exact zip CI uploaded to itch for the newest live master (into --dir)
  play [plan ...]    play the plans in tools/live_playtest/plans against those files, three at a time
  record VERDICTS    append a finished pass to ops/playtest/LEDGER.json (a JSON file: {"plan": ["pass|fail|unclear", "note"], ...})
                     a plan with a fixed look also needs {"question": ["yes|no|unclear", "what the picture shows"]} to pass

The itch page answers cloud machines with a bot check, so the proof chain is: master's run succeeded, its butler step succeeded, and the
zip from that same run is what is played here.
"""
import argparse
import calendar
import concurrent.futures as cf
import glob
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import zipfile

import founder_eye
from ship import baton

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = "youngstunners88/gm-game"
LEDGER = os.path.join(ROOT, "ops/playtest/LEDGER.json")
KIT = os.path.join(ROOT, "tools/live_playtest")
GODOT = os.path.join(ROOT, ".godot-cache/Godot_v4.3-stable_linux.x86_64")
DISPATCH = os.path.join(ROOT, "ops/playtest/DISPATCH.json")
ENOUGH_BRANCHES, ENOUGH_HOURS = 3, 12  # play once this many branches went live, or this long after the last pass
TURN_HOURS = 4  # a turn older than this belongs to a session that died
SHARED = "origin/claude/live-playtest"  # both accounts leave their passes here before they reach master
DEPLOY = "Deploy to itch.io via butler"
WEB = "web/game/"  # where the web build sits inside its artifact


def sh(*cmd):
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    if r.returncode:
        sys.exit(f"{cmd[0]} {cmd[1]}: {r.stderr.strip()[:300]}")
    return r.stdout.strip()


def api(path):
    return json.loads(sh("gh", "api", f"repos/{REPO}/{path}"))


def live():
    """(run id, master sha, upload time) of the newest build whose itch upload succeeded."""
    for r in api("actions/workflows/export-game.yml/runs?branch=master&status=success&per_page=10")["workflow_runs"]:
        for j in api(f"actions/runs/{r['id']}/jobs")["jobs"]:
            for s in j["steps"]:
                if s["name"] == DEPLOY and s["conclusion"] == "success":
                    return r["id"], r["head_sha"], s["completed_at"]
    sys.exit("no live build found")


def ledger(path=LEDGER):
    if not os.path.exists(path):
        return []
    with open(path) as f:
        return json.load(f)


def newest(mine, shared):
    """The ledger with the latest pass, whichever account played it."""
    return max(mine, shared, key=lambda l: l[-1]["played"] if l else "")


def shared_ledger():
    r = subprocess.run(["git", "show", f"{SHARED}:ops/playtest/LEDGER.json"], cwd=ROOT, capture_output=True, text=True)
    return newest(ledger(), json.loads(r.stdout) if r.returncode == 0 else [])


def taken(rec, sha, session, now):
    """Who else is playing this build now, or None."""
    t = rec.get("playtest") or {}
    busy = t.get("sha") == sha and t.get("session") != session and now - t.get("at", 0) < TURN_HOURS * 3600
    return t["holder"] if busy else None


def turn(_):
    _, sha, _ = live()
    sh("git", "fetch", "-q", "origin")
    done = shared_ledger()
    if done and done[-1]["master"] == sha:
        sys.exit(f"NOT YOURS: {sha[:8]} has already been played. Stop here.")
    holder, session = baton.me()
    other = []

    def take(rec):
        other[:] = [taken(rec, sha, session, time.time())]
        if other[0]:
            return False
        rec["playtest"] = {"sha": sha, "holder": holder, "session": session, "at": time.time()}

    if baton.update(take, f"{holder} plays {sha[:8]}") is None:
        sys.exit(f"NOT YOURS: {other[0]} is playing {sha[:8]}. Stop here.")
    print(f"YOUR TURN: {holder} plays {sha[:8]}")


def verdict(cond, carried, risk, retest, hours):
    """PLAY or WAIT, and why, for a live build nobody has played."""
    if not cond:
        return "NOTHING TO PLAY: no game files changed"
    why = [f"{len(carried)} branches went live"] * (len(carried) >= ENOUGH_BRANCHES) + [f"fixed look at risk: {n}" for n in risk] \
        + [f"fix to retest: {g}" for g in retest] + [f"{hours:.0f} h since the last pass"] * (hours >= ENOUGH_HOURS)
    return "PLAY NOW: " + "; ".join(why) if why else f"WAIT: only {len(carried)} branch(es) since the last pass, {hours:.0f} h ago"


def retests(last, sha):
    """Goals whose fix branch went live after the last pass."""
    out = []
    for d in ledger(DISPATCH):
        ref = f"origin/{d.get('branch')}"
        inside = lambda c: subprocess.run(["git", "merge-base", "--is-ancestor", ref, c], cwd=ROOT, capture_output=True).returncode == 0
        if d.get("branch") and inside(sha) and not inside(last):
            out.append(d["goal"])
    return out


def brief(a):
    r = subprocess.run([sys.executable, os.path.join(ROOT, "scripts/ship-train.py"), "twins", f"claude/fix-{a.plan.replace('_', '-')}"],
                       cwd=ROOT, capture_output=True, text=True)
    if r.returncode == 3 and not a.anyway:
        sys.exit(f"ALREADY BEING FIXED, open no second session:\n{r.stdout}If that branch is abandoned: brief {a.plan} --anyway")
    print(brief_text(a.plan, ledger()))


def brief_text(plan, passes):
    """The five parts of a fix session's prompt, from the newest failed verdict."""
    entry = next((e for e in reversed(passes) if plan in e["verdicts"]), None)
    if not entry or entry["verdicts"][plan][0] != "fail":
        sys.exit(f"{plan}: its newest verdict is not a fail, so there is nothing to hand out")
    v = entry["verdicts"][plan]
    with open(f"{KIT}/plans/{plan}.json") as f:
        goal = json.load(f)["goal"]
    look, asked = founder_eye.plan_look(plan), founder_eye.questions(plan)
    seen = [f"- No to \"{asked.get(q, q)}\" {x[1]}" for q, x in (v[2] if len(v) > 2 else {}).items() if x[0] != "yes"]
    said = [f'- The founder said: "{s["said"]}"' for s in founder_eye.load(founder_eye.FOUNDER, []) if s["plan"] == plan]
    fixed = [f"- This is the fixed look `{look}` in ops/playtest/STANDARDS.json. Use `founder-eye`; open his pictures first: "
             + ", ".join(founder_eye.looks()[look]["pictures"])] if look else []
    branch = f"claude/fix-{plan.replace('_', '-')}-{entry['master'][:4]}"
    return "\n".join([
        "IDENTITY", "You are the GM-GAME builder for this one correction. You did not build it and did not judge it.", "",
        "TASK", f"Make this true in the game: {goal}.", f"Work on a new branch `{branch}` from origin/master.", "",
        "CONTEXT", f"- The playtest of live build {entry['master'][:8]} saw: {v[1]}", *seen, *said, *fixed,
        f"- See it first: `python3 scripts/live-playtest.py fetch`, then `play {plan}`. [START FILES: add them if known]",
        "- Read ops/playtest/FIX.md, then use `quality-adjust`.", "",
        "CONSTRAINTS", "- Fix this one goal. Report other faults; do not fix them.",
        "- Do not edit the plan, the goal or a verdict. The front page is locked. Never push to master.", "[MUST NOT CHANGE: add what is special here]", "",
        "OUTPUT", "- A before and after of the same moment, and a test with a number that fails on master.",
        "- `python3 scripts/ship.py ready` has run. Report \"changed, waiting for the playtest\", what you could not check, and other faults seen."])


def pending(_):
    run, sha, at = live()
    sh("git", "fetch", "-q", "origin")
    done = shared_ledger()
    last = done[-1]["master"] if done else None
    print(f"live: master {sha[:8]}, uploaded {at}, run {run}")
    if last == sha:
        print("NOTHING TO PLAY: this build has already been played")
        return
    other = taken(baton.read()[1], sha, baton.me(required=False)[1], time.time())
    if other:
        print(f"WAIT: {other} is playing this build now")
        return
    print(f"TO PLAY: last played {last[:8] if last else 'never'}")
    span = f"{last}..{sha}" if last else f"{sha}~30..{sha}"
    log = sh("git", "log", "--no-merges", "--format=%h %s", span).splitlines()
    print("\n".join(l for l in log if not re.search(r"build: export|ship: (ready|hold)", l)))
    changed = sh("git", "diff", "--name-only", span, "--", "src").splitlines()
    print(f"\n{len(changed)} game files changed" + ("" if changed else ": tooling or notes only, nothing to play"))
    at_risk = looks_at_risk(last, sha)
    founder_eye.show(at_risk, founder_eye.looks(), at_risk if last else None)
    carried = sorted(set(re.findall(r"train: board (\S+)", sh("git", "log", "--format=%s", span))))
    hours = (time.time() - calendar.timegm(time.strptime(done[-1]["played"], "%Y-%m-%d %H:%M UTC"))) / 3600 if last else ENOUGH_HOURS
    print("\n" + verdict(changed, carried, at_risk, retests(last, sha) if last else [], hours))
    if last:
        print("\nWhat STATUS.md promises (new lines):")
        diff = sh("git", "diff", "-U0", span, "--", "STATUS.md").splitlines()
        print("\n".join(l[1:400] for l in diff if l.startswith("+- ")))


def looks_at_risk(last, sha):
    """Fixed looks whose files changed since the last pass; all of them before the first pass."""
    table = founder_eye.looks()
    return founder_eye.touched(sh("git", "diff", "--name-only", f"{last}..{sha}").splitlines(), table) if last else {n: [] for n in table}


def sent(log):
    """(run id, artifact id, sha256) of the web build a ship job downloaded, from its log."""
    run = re.search(r"\brun-id: (\d+)", log)
    art = re.search(r"- godot-web-export \(ID: (\d+), .*?sha256:([0-9a-f]{64})\)", log)
    return (int(run[1]), int(art[1]), art[2]) if run and art else None


def uploaded(run):
    """(run id, artifact, sha256 or None) of the files itch was sent. Master may ship the build its train already made."""
    for x in api(f"actions/runs/{run}/artifacts")["artifacts"]:
        if x["name"] == "itch-build":
            return run, x, None
    ship = next(j for j in api(f"actions/runs/{run}/jobs")["jobs"] if any(s["name"] == DEPLOY for s in j["steps"]))
    found = sent(sh("gh", "api", f"repos/{REPO}/actions/jobs/{ship['id']}/logs"))
    if not found:
        sys.exit(f"run {run} has no itch-build and its ship log names no other build")
    source, number, digest = found
    return source, {"id": number, "name": "godot-web-export"}, digest


def fetch(a):
    run, sha, _ = live()
    game = os.path.join(a.dir, "game")
    stamp = os.path.join(a.dir, "SHA")
    if os.path.exists(stamp):
        with open(stamp) as f:
            if f.read() == sha:
                print("already here:", sha[:8])
                return
    os.makedirs(game, exist_ok=True)
    source, art, digest = uploaded(run)
    outer = os.path.join(a.dir, "build.zip")
    with open(outer, "wb") as f:
        subprocess.run(["gh", "api", f"repos/{REPO}/actions/artifacts/{art['id']}/zip"], stdout=f, check=True)
    if digest:
        with open(outer, "rb") as f:
            got = hashlib.file_digest(f, "sha256").hexdigest()
        if got != digest:
            sys.exit(f"the download is {got[:12]} but itch was sent {digest[:12]}: fetch again")
    with zipfile.ZipFile(outer) as z:
        if art["name"] == "itch-build":
            with z.open("lil-blunt-itch.zip") as inner:
                zipfile.ZipFile(inner).extractall(game)
        else:
            for m in z.infolist():
                if m.filename.startswith(WEB) and not m.is_dir():
                    m.filename = m.filename[len(WEB):]
                    z.extract(m, game)
    os.remove(outer)
    print(f"build of run {source}")
    with open(stamp, "w") as f:
        f.write(sha)
    print("fetched", sha[:8], "->", game)


def one(name, a):
    out = os.path.join(a.dir, "out", name)
    os.makedirs(out, exist_ok=True)
    for old in glob.glob(out + "/*.jpg"):
        os.remove(old)
    game = os.path.join(a.dir, "game")
    log = os.path.join(out, "log.txt")
    began = time.time()
    with tempfile.TemporaryDirectory() as home, open(log, "w") as f:
        cmd = ["env", f"XDG_DATA_HOME={home}", "xvfb-run", "-a", "-s", "-screen 0 960x540x24", GODOT, "--main-pack", f"{game}/index.pck",
               "--rendering-driver", "opengl3", "--rendering-method", "gl_compatibility", "--audio-driver", "Dummy",
               "--resolution", "960x540", "--fixed-fps", "30", "--script", f"{KIT}/boot.gd", "--",
               f"extras={game}/ep2_extras.pck", f"plan={KIT}/plans/{name}.json", f"out={out}", f"repo={ROOT}"]
        try:
            subprocess.run(["timeout", "-k", "5", str(a.timeout)] + cmd, cwd=game, stdout=f, stderr=subprocess.STDOUT)
        except OSError as e:
            f.write(f"\n{e}\n")
    with open(log, errors="replace") as f:
        text = f.read()
    lines = [l for l in text.splitlines() if l.startswith(("[LIVE]", "LIVE_PLAY"))]
    errors = sorted({l[:200] for l in text.splitlines() if "SCRIPT ERROR" in l})
    if not any(l.startswith("LIVE_PLAY:") for l in lines):
        lines.append("LIVE_PLAY: DID NOT FINISH")
    return name, time.time() - began, lines, errors


def play(a):
    names = a.plans or sorted(os.path.basename(p)[:-5] for p in glob.glob(KIT + "/plans/*.json"))
    bad = 0
    with cf.ThreadPoolExecutor(a.jobs) as pool:
        for name, took, lines, errors in pool.map(lambda n: one(n, a), names):
            print(f"\n=== {name} ({took:.0f} s)")
            print("\n".join(l for l in lines if a.verbose or "] shot " not in l))
            if errors:
                print("\n".join(errors[:5]))
            bad += not re.search(r"LIVE_PLAY: \d+ passed, 0 failed", lines[-1])
            sys.stdout.flush()
    print(f"\n{len(names)} plans, {bad} need a look. Pictures: {a.dir}/out/<plan>/. No goal is met until its pictures were looked at.")


def record(a):
    run, sha, at = live()
    with open(os.path.join(a.dir, "SHA")) as f:
        played = f.read()
    if played != sha:
        sys.exit(f"the files played were {played[:8]} but {sha[:8]} is live now: fetch and play that one")
    with open(a.verdicts) as f:
        verdicts = json.load(f)
    before = ledger()
    sh("git", "fetch", "-q", "origin")
    table = founder_eye.looks()
    must = [p for n in looks_at_risk(before[-1]["master"] if before else None, sha) for p in table[n]["plans"]]
    bad = founder_eye.refusals(verdicts, must)
    if bad:
        sys.exit("not recorded:\n" + "\n".join(bad))
    done = before + [{"master": sha, "run": run, "live": at, "played": time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime()),
                        "verdicts": verdicts}]
    os.makedirs(os.path.dirname(LEDGER), exist_ok=True)
    with open(LEDGER, "w") as f:
        json.dump(done, f, indent=1)
    print("recorded", sha[:8])


p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("--dir", default=os.path.join(tempfile.gettempdir(), "gm-live"))
sub = p.add_subparsers(dest="cmd", required=True)
sub.add_parser("pending").set_defaults(run=pending)
sub.add_parser("turn").set_defaults(run=turn)
q = sub.add_parser("brief")
q.add_argument("plan")
q.add_argument("--anyway", action="store_true", help="another branch for this goal is open but abandoned")
q.set_defaults(run=brief)
sub.add_parser("fetch").set_defaults(run=fetch)
q = sub.add_parser("play")
q.add_argument("plans", nargs="*")
q.add_argument("--jobs", type=int, default=3)
q.add_argument("--timeout", type=int, default=600)
q.add_argument("-v", "--verbose", action="store_true")
q.set_defaults(run=play)
q = sub.add_parser("record")
q.add_argument("verdicts")
q.set_defaults(run=record)
if __name__ == "__main__":
    args = p.parse_args()
    args.run(args)
