#!/usr/bin/env python3
"""Merge train: builders mark a branch ready, the conductor picks it up, GitHub checks it, master gets it.

Builder (any account, any machine):
  ready            push this branch and mark it ready to ship; then start the next build
  hold             take the mark off again
  remind           Stop hook: point out finished work without a mark
Conductor:
  twins [BRANCH]   unlanded branches that look like the same job as this one; exits 3 when there are any
  list             every marked branch and whether it would board
  tick             one step: land a train that passed, then build the next one. Exits 3 when someone has to act, 4 on good news
  watch            tick every few minutes without using tokens; returns when something needs a decision or went live
  adopt BRANCH     make a hand-built, pushed train the current one

A train lands only when the export job passed on that exact commit. Merges happen in the object store, so the working
tree is never touched. scripts/ship-baton.py decides who conducts; github-robot steps in when nobody holds the baton.
"""
import argparse, copy, importlib.util, json, os, re, subprocess, sys, tempfile, time

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("ship_baton", os.path.join(HERE, "ship-baton.py"))
baton = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(baton)
git = baton.git

WORKFLOW = "export-game.yml"
DEPLOY_STEP = "Deploy to itch.io via butler"
SECRET_STEP = "Secret scan"
EXPORT_SUBJECT = "build: export Godot"
SKIP = ("claude/ship-baton", "claude/train-", "claude/relay-save-", "claude/relay-wake-")
REMIND_HOURS = 12
KEEP_BOTH = ("STATUS.md", ".claude/ROUTING.md")  # lists every session adds to: a merge keeps all lines, STATUS.md each entry once
KEEP_KEYS = ("assets/town-audio-generated.json",)  # lists by name: a merge keeps every name
GRACE_MIN = int(os.environ.get("SHIP_GRACE_MIN", "10"))
ROBOT = os.environ.get("SHIP_SESSION") == baton.ROBOT
NO_WORKFLOW_PUSH = ROBOT and not os.environ.get("SHIP_CAN_EDIT_WORKFLOWS")


def repo():
    return os.environ.get("GITHUB_REPOSITORY") or re.sub(r".*github\.com[:/]|\.git$", "", git("remote", "get-url", baton.REMOTE))


def gh(*args):
    r = subprocess.run(["gh", *args], capture_output=True, text=True, timeout=90)
    if r.returncode:
        raise RuntimeError(f"gh {args[0]} {args[1]}: {r.stderr.strip()[:300]}")
    return r.stdout


def fetch():
    baton.deepen()
    git("fetch", "-q", "--prune", baton.REMOTE, f"+refs/heads/*:refs/remotes/{baton.REMOTE}/*")


def ref(branch):
    return f"{baton.REMOTE}/{branch}"


def is_ancestor(a, b):
    return subprocess.run(["git", "merge-base", "--is-ancestor", a, b], capture_output=True).returncode == 0


def outside_export(files):
    return [f for f in files.splitlines() if f and not f.startswith("web/game/")]


def source_changes(a, b):
    """Files that differ between two commits, leaving out the export CI regenerates."""
    return outside_export(git("diff", "--name-only", "--no-renames", a, b))


def tree_key(sha):
    """The content a check depends on: the commit's tree without the export CI regenerates. None for an unknown commit."""
    if git("cat-file", "-t", sha, check=False) != "commit":
        return None
    top = [l for l in git("ls-tree", sha).splitlines() if not l.endswith("\tweb")]
    web = [l for l in git("ls-tree", f"{sha}:web", check=False).splitlines() if not l.endswith("\tgame")]
    return git("hash-object", "--stdin", data="\n".join(top + web))


# ---------- two builds of the same thing ----------
def stem(branch):
    """claude/fix-lake-gloves-214f and claude/fix-lake-gloves-f553 are the same job from two playtests."""
    return re.sub(r"-(?=[a-z]*\d)[a-z0-9]{4,6}$", "", branch)


def work_files(branch):
    skip = ("docs/", "web/", ".github/", "STATUS.md", ".claude/", "ops/")
    return {f for f in git("diff", "--name-only", f"{ref('master')}...{ref(branch)}", check=False).splitlines() if not f.startswith(skip)}


def twins(branch, days=5):
    """[(other branch, why)] for unlanded work that looks like the same job: the same name, or mostly the same files."""
    rows = git("for-each-ref", "--format=%(refname:lstrip=3) %(committerdate:unix)", f"--no-merged={ref('master')}",
               f"refs/remotes/{baton.REMOTE}").splitlines()
    recent = [b for b, at in (r.split() for r in rows) if float(at) > time.time() - days * 86400
              and b not in (branch, "HEAD", "gh-pages") and not b.startswith(SKIP)]
    mine = work_files(branch) if git("rev-parse", "-q", "--verify", ref(branch), check=False) else set()
    out = []
    for b in recent:
        if stem(b) == stem(branch):
            out.append((b, "same job by name"))
        elif len(mine) > 2 and mark_state(b)[0] == "ready":
            theirs = work_files(b)
            both = mine & theirs
            if len(theirs) > 2 and len(both) >= 0.6 * min(len(mine), len(theirs)) and not is_ancestor(ref(b), ref(branch)) \
                    and not is_ancestor(ref(branch), ref(b)):
                out.append((b, f"{len(both)} of the same files, such as {sorted(both)[0]}"))
    return out


def show_twins(branch):
    found = twins(branch)
    for b, why in found:
        print(f"SAME WORK? {b} ({why}; {mark_state(b)[0]} mark)")
    if found:
        print("Compare them before going on, and agree with ship.py tell which one ships. The other one runs ship.py hold.")
    return bool(found)


# ---------- the ready mark ----------
def mark_state(branch, tip=None):
    """(state, mark sha): ready, hold, stale (work after the mark) or none."""
    tip = tip or ref(branch)
    for line in git("log", "--topo-order", "--format=%H %s", tip, "--not", ref("master")).splitlines():
        sha, _, subject = line.partition(" ")
        if subject == f"ship: hold {branch}":
            return "hold", sha
        if subject == f"ship: ready {branch}":
            later = git("log", "--no-merges", "--format=%s", f"{sha}..{tip}", "--not", ref("master")).splitlines()
            return ("ready" if all(s.startswith(EXPORT_SUBJECT) for s in later) else "stale"), sha
    return "none", None


def queue(only=None):
    """Board every ready branch in order on paper: [(branch, conflicting files, the waiting branch each clash is with)]."""
    held = (baton.read()[1].get("auto") or {}).get("held") or {}
    tip, aboard, out = git("rev-parse", ref("master")), [], []
    for b, state, sha in candidates():
        if state != "ready" or (b != only and on_hold(held.get(b), b, sha)):
            continue
        merged, clash = merge(tip, ref(b), "dry run")
        if clash:
            rivals = [o for o in aboard if set(clash) & set(merge(ref(o), ref(b), "dry run")[1])]
            out.append((b, clash, rivals or ["master"]))
        else:
            tip = merged
            aboard.append(b)
    return out, aboard


def show_queue(only=None):
    clashes, aboard = queue(only)
    for b, files, rivals in clashes:
        if only in (None, b, *rivals):
            print(f"WILL BE HELD {b}: clashes with {', '.join(rivals)} in {', '.join(files[:6])}")
    if not only:
        print(f"{len(aboard)} ready branches fit together, {len(clashes)} will be held")
    elif any(only in (b, *rivals) for b, _, rivals in clashes):
        print("Two waiting branches change the same lines. The later one is held until its builder merges the other in (keep both sides) and "
              "marks it ready again. Tell the other session now; do not wait for the hold.")


def mark(kind):
    branch = git("rev-parse", "--abbrev-ref", "HEAD")
    if branch in ("master", "main", "HEAD") or branch.startswith(SKIP):
        sys.exit(f"{branch} cannot be marked; use a working branch")
    dirty = [l for l in git("status", "--porcelain").splitlines() if not l.rstrip('"').endswith(".import")]
    if dirty and kind == "ready":
        sys.exit("commit these first:\n" + "\n".join(dirty[:15]))
    fetch()
    if git("rev-parse", "-q", "--verify", ref(branch), check=False) and not is_ancestor(ref(branch), "HEAD"):
        export_only = not outside_export(git("diff", "--name-only", f"HEAD...{ref(branch)}"))
        option = ["-X", "theirs"] if export_only else []
        if subprocess.run(["git", "merge", "-q", "--no-edit", *option, ref(branch)], capture_output=True).returncode:
            subprocess.run(["git", "merge", "--abort"], capture_output=True)
            sys.exit(f"{ref(branch)} has other work that conflicts; merge it, then run this again")
    if kind == "ready" and not source_changes(ref("master"), "HEAD"):
        sys.exit("nothing to ship: master already has this")
    git("commit", "-q", "--allow-empty", "--only", "-m", f"ship: {kind} {branch}")
    git("push", "-q", "-u", baton.REMOTE, f"HEAD:refs/heads/{branch}")
    print(f"{branch} marked {kind} at {git('rev-parse', '--short', 'HEAD')}.")
    if kind == "ready":
        print("Start the next build now; the conductor picks this up. New commits on this branch need a new mark.")
        wake_robot()
        try:
            show_twins(branch)
            show_queue(branch)
        except (Exception, SystemExit) as e:
            print(f"note: the queue could not be checked for clashes ({e})")


def wake_robot():
    """Start the robot's next step now. Its schedule finds the mark anyway, only later."""
    try:
        gh("api", "-X", "POST", f"repos/{repo()}/actions/workflows/ship-train.yml/dispatches", "-f", "ref=master")
    except (RuntimeError, OSError, subprocess.SubprocessError):
        pass


def remind():
    """Stop hook: ask once per commit about recent work that carries no ready or hold mark. Works offline."""
    try:
        if json.load(sys.stdin).get("stop_hook_active"):
            return
    except ValueError:
        pass
    branch, head = git("rev-parse", "--abbrev-ref", "HEAD"), git("rev-parse", "HEAD")
    if branch in ("master", "main", "HEAD") or branch.startswith(SKIP + ("backup/",)):
        return
    when, _, subject = git("log", "-1", "--format=%ct %s").partition(" ")
    if time.time() - int(when) > REMIND_HOURS * 3600 or re.search(r"\bWIP\b", subject):
        return
    if not source_changes(git("merge-base", ref("master"), head), head) or mark_state(branch, head)[0] in ("ready", "hold"):
        return
    seen = os.path.join(git("rev-parse", "--absolute-git-dir"), "ship-reminded")
    if os.path.exists(seen) and open(seen).read() == head:
        return
    with open(seen, "w") as f:
        f.write(head)
    print(json.dumps({"decision": "block", "reason":
        f"{branch} has commits that are not marked ready, so nothing will ship them. If the work is finished and tested, run "
        "python3 scripts/ship.py ready now, without asking. If it is not finished, or the user wants it held, "
        "do not mark it: end the turn and say in one line what is left."}))


def candidates():
    """[(branch, state, mark sha)], oldest mark first."""
    out = []
    names = git("for-each-ref", "--format=%(refname:lstrip=3)", f"--no-merged={ref('master')}",
                f"refs/remotes/{baton.REMOTE}").splitlines()
    marks = set(git("log", "--all", "--since=30 days ago", "--grep=^ship: ", "--format=%s").splitlines())
    for b in names:
        if b in ("", "HEAD", "master", "main", "gh-pages") or b.startswith(SKIP):
            continue
        if not {f"ship: ready {b}", f"ship: hold {b}"} & marks:
            continue
        state, sha = mark_state(b)
        if state != "none":
            out.append((int(git("log", "-1", "--format=%ct", sha)), b, state, sha))
    return [c[1:] for c in sorted(out)]


def on_hold(hold, branch, mark):
    """A hold lasts for one ready mark. A conflict hold also ends once master has moved and the branch fits it."""
    if (hold or {}).get("mark") != mark:
        return False
    tip = git("rev-parse", ref("master"))
    if not hold["why"].startswith("conflicts in ") or hold.get("master") == tip:
        return True
    return bool(merge(tip, ref(branch), "dry run")[1])


# ---------- merging without a checkout ----------
def blob(commit, path):
    return git("rev-parse", "-q", "--verify", f"{commit}:{path}", check=False)


ENTRY = re.compile(r"- (\d{4}-\d\d-\d\d)[^*\n]*\*\*(?!LIVE)(.+?)\*\*")


def tail(heading):
    """(is it live, the words after its state) for a STATUS.md heading, cut at its title."""
    rest = heading[ENTRY.match(heading).end():].strip()
    live = re.match(r"[\s(\u2014-]*LIVE\b", rest) is not None
    if rest.startswith("("):
        depth = 0
        for i, ch in enumerate(rest):
            depth += {"(": 1, ")": -1}.get(ch, 0)
            if not depth:
                return live, rest[i + 1:].strip(" .")
    return live, "" if live else rest.strip(" .")


def one_entry_each(text):
    """STATUS.md with every entry (date and title) once: the LIVE heading wins and each detail line is kept. A copy whose heading says
    something the kept one does not is left alone."""
    blocks = []
    for line in text.split("\n"):
        if line.startswith("  ") and blocks and blocks[-1][0].startswith("- "):
            blocks[-1].append(line)
        else:
            blocks.append([line])
    groups = {}
    for b in blocks:
        m = ENTRY.match(b[0])
        if m:
            groups.setdefault(m.groups(), []).append(b)
    gone = set()
    for copies in groups.values():
        if len(copies) < 2:
            continue
        best = max(copies, key=lambda b: (*tail(b[0])[:1], len(tail(b[0])[1]), len(b[0])))
        same = [b for b in copies if b is best or tail(b[0])[1] in best[0]]
        merged = [best[0], *dict.fromkeys(line for b in same for line in b[1:])]
        same[0][:] = merged
        gone.update(id(b) for b in same[1:])
    return "\n".join(line for b in blocks if id(b) not in gone for line in b)


def union(ours, theirs, path, tmp):
    """Both sides' lines of a log-like file, as a blob."""
    sides = []
    for i, c in enumerate((ours, git("merge-base", ours, theirs), theirs)):
        sides.append(os.path.join(tmp, f"side{i}"))
        with open(sides[-1], "wb") as out:
            if blob(c, path):
                out.write(subprocess.run(["git", "show", f"{c}:{path}"], capture_output=True, check=True).stdout)
    both = subprocess.run(["git", "merge-file", "--union", "-p", *sides], capture_output=True).stdout
    if path == "STATUS.md":
        both = one_entry_each(both.decode()).encode()
    return subprocess.run(["git", "hash-object", "-w", "--stdin"], input=both, capture_output=True,
                          check=True).stdout.decode().strip()


def union_keys(ours, theirs, path):
    """Both sides' entries of a JSON object, as a blob. None when both changed the same entry differently."""
    try:
        base, a, b = (json.loads(git("show", f"{c}:{path}")) for c in (git("merge-base", ours, theirs), ours, theirs))
    except (RuntimeError, subprocess.CalledProcessError, ValueError, SystemExit):
        return None
    out = {}
    for k in [*a, *(k for k in b if k not in a)]:
        x, y, z = a.get(k), b.get(k), base.get(k)
        if x != y and x != z and y != z:
            return None
        keep = y if x == z else x
        if keep is not None:
            out[k] = keep
    text = json.dumps(out, indent=2, ensure_ascii=False) + "\n"
    return subprocess.run(["git", "hash-object", "-w", "--stdin"], input=text.encode(), capture_output=True, check=True).stdout.decode().strip()


MERGE_TRIES = 4


def merge(ours, theirs, message):
    """(commit, []) or (None, conflicting files). KEEP_BOTH and KEEP_KEYS files keep both sides; web/game keeps ours."""
    for _ in range(MERGE_TRIES):
        r = subprocess.run(["git", "merge-tree", "--write-tree", "--name-only", "--no-messages", "-z", ours, theirs],
                           capture_output=True, text=True)
        # In a clone without file contents git can ask GitHub for a file this very merge wrote. The next try finds it on disk.
        if r.returncode in (0, 1) or "promisor remote" not in r.stderr:
            break
    if r.returncode not in (0, 1):
        raise RuntimeError(f"merge-tree: {r.stderr.strip()[:300]}")
    parts = [p for p in r.stdout.split("\0") if p]
    tree, files = parts[0], sorted(set(parts[1:]))
    named = {f: union_keys(ours, theirs, f) for f in files if f in KEEP_KEYS}
    hard = [f for f in files if f not in KEEP_BOTH and not named.get(f) and not f.startswith("web/game/")]
    if hard:
        return None, hard
    if files:
        with tempfile.TemporaryDirectory() as tmp:
            env = {**os.environ, "GIT_INDEX_FILE": os.path.join(tmp, "index")}

            def run(*a):
                return subprocess.run(["git", *a], env=env, check=True, capture_output=True, text=True).stdout.strip()

            run("read-tree", tree)
            for f in files:
                keep = named.get(f) or (union(ours, theirs, f, tmp) if f in KEEP_BOTH else blob(ours, f))
                if keep:
                    run("update-index", "--add", "--cacheinfo", f"100644,{keep},{f}")
                else:
                    run("update-index", "--force-remove", f)
            tree = run("write-tree")
    return git("commit-tree", tree, "-p", ours, "-p", theirs, "-m", message), []


# ---------- GitHub ----------
def push(commit, branch):
    """Fast-forward push. False when the branch moved; raises on anything else."""
    r = subprocess.run(["git", "push", "-q", baton.REMOTE, f"{commit}:refs/heads/{branch}"],
                       capture_output=True, text=True, timeout=300)
    if r.returncode == 0:
        git("update-ref", f"refs/remotes/{ref(branch)}", commit)
        return True
    if any(s in r.stderr for s in ("fetch first", "non-fast-forward", "cannot lock ref")):
        return False
    raise RuntimeError(f"push to {branch}: {r.stderr.strip()[:300]}")


def recent_runs(branch):
    return json.loads(gh("run", "list", "-R", repo(), "--workflow", WORKFLOW, "--branch", branch, "--limit", "20",
                         "--json", "databaseId,headSha,status,conclusion,event"))


def runs(branch, sha):
    return [r for r in recent_runs(branch) if r["headSha"] == sha]


def ensure_run(branch, sha):
    """A docs-only push, or a push with the robot's own token, starts nothing. Ask for the run then."""
    for _ in range(int(os.environ.get("SHIP_RUN_POLLS", "4"))):
        if runs(branch, sha):
            return
        time.sleep(5)
    gh("workflow", "run", WORKFLOW, "-R", repo(), "--ref", branch)


def steps_of(run_id, conclusion):
    jobs = json.loads(gh("run", "view", str(run_id), "-R", repo(), "--json", "jobs"))["jobs"]
    return [s["name"] for j in jobs for s in j["steps"] if s["conclusion"] == conclusion]


def what_failed(run_id):
    """The failed gates by name when the run says so, otherwise the failed steps."""
    gates = []
    try:
        jobs = json.loads(gh("run", "view", str(run_id), "-R", repo(), "--json", "jobs"))["jobs"]
        for j in jobs:
            if j.get("conclusion") == "failure" and j.get("databaseId"):
                notes = json.loads(gh("api", f"repos/{repo()}/check-runs/{j['databaseId']}/annotations"))
                gates += [n["message"].split(" (")[0] for n in notes if n.get("title") == "Gate failed"]
    except (RuntimeError, ValueError, subprocess.SubprocessError):
        pass
    return ", ".join(dict.fromkeys(gates or steps_of(run_id, "failure")[:3])) or "unknown step"


def deployed(run_id):
    return DEPLOY_STEP in steps_of(run_id, "success")


def own_checks(branch):
    """(passed | failed | running | none, run) for the newest check of exactly this branch's work."""
    for r in recent_runs(branch):
        if git("cat-file", "-t", r["headSha"], check=False) != "commit" or source_changes(r["headSha"], ref(branch)):
            continue
        if r["status"] != "completed":
            return "running", r
        if r["conclusion"] in ("success", "failure"):
            return {"success": "passed", "failure": "failed"}[r["conclusion"]], r
    return "none", None


def passed_already(commit, branches):
    """The run that already passed on exactly this content, or None."""
    key = tree_key(commit)
    for b in branches:
        for r in recent_runs(b):
            if r["status"] == "completed" and r["conclusion"] == "success" and tree_key(r["headSha"]) == key:
                return r
    return None


def measure(run):
    """Add a finished run to the shared numbers. Shipping never waits for or fails on this."""
    tool = os.path.join(HERE, "ship-metrics.py")
    if run and os.path.exists(tool):
        try:
            subprocess.run([sys.executable, tool, "learn", str(run["databaseId"])], capture_output=True, timeout=150)
        except subprocess.SubprocessError:
            pass


# ---------- the conductor ----------
class Step:
    def __init__(self, rec):
        self.before = rec.get("auto")
        self.auto = copy.deepcopy(self.before) or {}
        self.auto.setdefault("held", {})
        self.auto.setdefault("suspects", [])
        self.lines, self.code = [], 0

    def say(self, text, act=False, live=False):
        self.lines.append(text)
        self.code = 3 if act or self.code == 3 else 4 if live else self.code

    def save(self):
        if self.auto == self.before:
            return

        def change(rec):
            if not baton.mine(rec):
                sys.exit("LOST: another conductor took over during this step")
            rec["auto"] = self.auto
            if self.auto.get("train"):
                rec["train"] = self.auto["train"]["branch"]

        baton.update(change, "; ".join(self.lines)[:300] or "train step")
        self.before = copy.deepcopy(self.auto)


def conduct():
    """(record, None) with the baton held for this step, or (None, who has it)."""
    _, rec = baton.read()
    if not baton.mine(rec):
        if not baton.takeable(rec):
            return None, f"{rec['holder']} is conducting"
        freed = rec.get("lease_until", 0) if rec["state"] == "held" else rec.get("seen", 0)
        if ROBOT and time.time() < freed + GRACE_MIN * 60:
            return None, "the baton was freed a moment ago; leaving time for the other account"
    if not baton.mine(rec) or rec["lease_until"] < time.time() + 15 * 60:
        rec = baton.hold(wait=75 if ROBOT else 30)
    return rec, None


def check_live(step):
    landed = step.auto.get("landed")
    if not landed or landed.get("live"):
        return
    since = [r for r in recent_runs("master") if is_ancestor(landed["sha"], r["headSha"])]
    for r in since:
        if r["conclusion"] not in ("failure", "cancelled", "skipped") and deployed(r["databaseId"]):
            landed["live"] = True
            measure(r)
            step.say(f"LIVE on itch: master {landed['sha'][:8]} ({', '.join(landed['branches'])})", live=True)
            return
    if not since:
        ensure_run("master", git("rev-parse", ref("master")))
        step.say("master had no deploy run; asked for one")
    elif any(r["status"] != "completed" for r in since):
        step.say(f"deploying: master {landed['sha'][:8]}")
    elif not landed.get("alarm"):
        landed["alarm"] = True
        step.say(f"ON MASTER BUT NOT LIVE: run {since[0]['databaseId']} ended {since[0]['conclusion']}", True)


def finish_train(step):
    """Advance the current train. True when the track is free for the next one."""
    t = step.auto.get("train")
    if not t:
        return True
    found = runs(t["branch"], t["sha"])
    names = ", ".join(b for b, _ in t["aboard"])
    green = next((r for r in found if r["status"] == "completed" and r["conclusion"] == "success"), None)
    if green:
        measure(green)
        return land(step, t)
    if not found:
        ensure_run(t["branch"], t["sha"])
        step.say(f"started the checks on {t['branch']}")
        return False
    if any(r["status"] != "completed" for r in found):
        step.say(f"checking {t['branch']} @ {t['sha'][:8]}: {names}")
        return False
    run = found[0]
    measure(run)
    if run["conclusion"] != "failure" and not t.get("retried"):
        t["retried"] = True
        gh("run", "rerun", str(run["databaseId"]), "-R", repo())
        step.say(f"run {run['databaseId']} ended {run['conclusion']}; running it again")
        return False
    failed = what_failed(run["databaseId"])
    if run.get("event") == "workflow_dispatch" and SECRET_STEP in failed:
        # A requested run scans every branch's full history, so its findings say nothing about who is aboard.
        first = t.get("scan") != run["databaseId"]
        t["scan"] = run["databaseId"]
        step.say(f"NOT LANDED: the secret scan of the full history stopped {t['branch']}, run {run['databaseId']}. "
                 "A session has to read the findings; no branch is blamed", first)
        return False
    if len(t["aboard"]) > 1:
        names = [b for b, _ in t["aboard"]]
        proven = [b for b in names if own_checks(b)[0] == "passed"]
        # Branches that passed on their own go next together. When that tells nothing, half of them do.
        first = proven if 0 < len(proven) < len(names) else names[:(len(names) + 1) // 2]
        step.auto["suspects"] = first + [b for b in names if b not in first]
        step.auto["next"] = len(first)
        step.say(f"{t['branch']} failed at {failed}, run {run['databaseId']}. Next, to find the cause: {', '.join(first)}", True)
    elif not t.get("retried") and (t.get("own") or own_checks(t["aboard"][0][0])[0] != "failed"):
        # Its own checks did not fail, so a single failure here may be a slow machine.
        t["retried"] = True
        gh("run", "rerun", str(run["databaseId"]), "--failed", "-R", repo())
        step.say(f"{names} failed at {failed}, " + ("" if t.get("own") else "but not in its own checks; ") + "running the train once more")
        return False
    else:
        b, sha = t["aboard"][0]
        step.auto["held"][b] = {"mark": sha, "why": f"checks failed at {failed}, run {run['databaseId']}"}
        step.auto["suspects"] = [s for s in step.auto["suspects"] if s != b]
        step.say(f"HELD {b}: checks failed at {failed}, run {run['databaseId']}. Fix it there and mark it ready again", True)
    step.auto["train"] = None
    return True


def land(step, t):
    master, commit = ref("master"), t["sha"]
    if not is_ancestor(master, commit):
        commit, clash = merge(master, t["sha"], f"Merge {t['branch']} into master")
        if clash:
            step.auto["train"] = None
            step.say(f"master moved and clashes with {t['branch']} in {', '.join(clash[:5])}; building a new train", True)
            return True
        if source_changes(t["sha"], commit) and t.get("own"):
            step.auto["train"] = None
            step.say(f"master moved with new work; {t['branch']} goes on a train with it")
            return True
        if source_changes(t["sha"], commit):
            again, _ = merge(t["sha"], master, "Merge master into the train")
            if push_train(step, t, again):
                step.say(f"master moved with new work; {t['branch']} is being checked again on top of it")
            return False
    try:
        if not push(commit, "master"):
            step.say("master moved while landing; trying again next step")
            return False
    except RuntimeError as e:
        step.say(f"NOT LANDED, a session has to push this one: {e}", True)
        return False
    names = [b for b, _ in t["aboard"]]
    before = step.auto.get("landed") or {}
    unproven = [] if before.get("live") else [b for b in before.get("branches", []) if b not in names]
    step.auto["landed"] = {"sha": commit, "branches": unproven + names}
    step.auto["suspects"] = [s for s in step.auto["suspects"] if s not in names]
    step.auto["train"] = None
    step.save()
    ensure_run("master", commit)
    step.say(f"LANDED on master {commit[:8]}: {', '.join(names)}. Deploying")
    return True


def push_train(step, t, commit):
    """Bring in CI's own export commit first, so the push stays a fast-forward."""
    tip = ref(t["branch"])
    if not is_ancestor(tip, commit):
        if source_changes(t["sha"], tip):
            step.say(f"{t['branch']} has commits its conductor did not record; a session should look", True)
            return False
        commit, _ = merge(commit, tip, "Keep the train's generated export")
    if not push(commit, t["branch"]):
        return False
    t.update(sha=commit, retried=False)
    step.save()
    ensure_run(t["branch"], commit)
    return True


def proven(step, waiting):
    """Leave out branches whose own checks failed, and those still running while others are ready to go."""
    good, running = [], []
    reran = step.auto.setdefault("reran", {})
    for b, sha in waiting:
        state, run = own_checks(b)
        if state == "failed" and reran.get(b) != run["databaseId"]:
            reran[b] = run["databaseId"]
            gh("run", "rerun", str(run["databaseId"]), "--failed", "-R", repo())
            step.say(f"{b}: its own checks failed, run {run['databaseId']}; running them once more while the others go")
        elif state == "failed":
            failed = what_failed(run["databaseId"])
            step.auto["held"][b] = {"mark": sha, "why": f"its own checks failed at {failed}, run {run['databaseId']}"}
            step.say(f"HELD {b}: its own checks failed twice at {failed}, run {run['databaseId']}. Fix it there and mark it ready again", True)
        else:
            (running if state == "running" else good).append((b, sha))
    if good and running:
        step.say("next train, their own checks are still running: " + ", ".join(b for b, _ in running))
    return good or running


def build(step):
    held, waiting, marked = step.auto["held"], [], candidates()
    asking = {b for b, state, _ in marked if state != "hold"}
    for b in [b for b in held if b not in asking]:
        del held[b]  # landed another way, deleted, or taken back by its builder
    for b, state, sha in marked:
        if state != "ready" or on_hold(held.get(b), b, sha):
            continue
        if NO_WORKFLOW_PUSH and git("diff", "--name-only", f"{ref('master')}...{ref(b)}", "--", ".github/workflows"):
            step.say(f"waiting for a session: {b} changes a GitHub workflow, which the robot may not push")
            continue
        waiting.append((b, sha))
    names = [b for b, _ in waiting]
    suspects = [s for s in step.auto["suspects"] if s in names]
    if suspects:
        half = suspects[:step.auto.pop("next", 0) or (len(suspects) + 1) // 2]
        waiting = [w for w in waiting if w[0] in half]
    else:
        step.auto["suspects"] = []
        waiting = proven(step, waiting)
    tip, aboard = git("rev-parse", ref("master")), []
    for b, sha in waiting:
        merged, clash = merge(tip, ref(b), f"train: board {b} @ {git('rev-parse', '--short', ref(b))}")
        if clash:
            held[b] = {"mark": sha, "why": "conflicts in " + ", ".join(clash[:6]), "master": git("rev-parse", ref("master"))}
            step.auto["suspects"] = [s for s in step.auto["suspects"] if s != b]
            step.say(f"HELD {b}: conflicts in {', '.join(clash[:6])}. Merge master into it, then mark it ready again", True)
            continue
        held.pop(b, None)
        tip = merged
        aboard.append([b, sha])
    if not aboard:
        step.say("no branch is waiting to ship")
        return
    run = passed_already(tip, [b for b, _ in aboard])
    if run:
        step.say(f"run {run['databaseId']} already passed on exactly this content; no second check")
        land(step, {"branch": aboard[0][0], "sha": tip, "aboard": aboard})
        return
    b, sha = aboard[0]
    state, run = own_checks(b)
    if len(aboard) == 1 and state == "running" and run["headSha"] == git("rev-parse", ref(b)) and tree_key(tip) == tree_key(ref(b)):
        # The branch holds everything master has, so its own check is checking exactly what would land.
        step.auto["train"] = {"branch": b, "sha": run["headSha"], "aboard": aboard, "own": True}
        step.say(f"NEW TRAIN {b} on its own check, run {run['databaseId']}: {b}")
        return
    branch = "claude/train-" + time.strftime("%Y%m%d-%H%M-", time.gmtime()) + tip[:8]
    if not push(tip, branch):
        step.say("could not push the new train; trying again next step")
        return
    step.auto["train"] = {"branch": branch, "sha": tip, "aboard": aboard}
    step.save()
    ensure_run(branch, tip)
    step.say(f"NEW TRAIN {branch}: {', '.join(b for b, _ in aboard)}")


def tick():
    fetch()
    rec, busy = conduct()
    if busy:
        print(busy)
        return 0
    if rec.get("wanted"):
        to = rec["wanted"]["holder"]
        baton.update(lambda r: baton.transfer(r) if baton.mine(r) and r.get("wanted") else False, f"{rec['holder']} hands over to {to}")
        baton.mark(False)
        print(f"HANDED OVER to {to}, which asked for the job. This session is on standby now")
        return 3
    step = Step(rec)
    check_live(step)
    if finish_train(step):
        build(step)
    step.save()
    print("\n".join(step.lines), flush=True)
    return step.code


def watch(minutes, every):
    end, last = time.time() + minutes * 60, None
    while time.time() < end:
        try:
            r = subprocess.run([sys.executable, os.path.abspath(__file__), "tick"], capture_output=True, text=True, timeout=600)
            out = (r.stdout + r.stderr).strip()
            if out != last:
                print(time.strftime("%H:%M ", time.gmtime()) + out, flush=True)
            last = out
            if r.returncode in (3, 4) or "LOST" in out or "is conducting" in out:
                return
        except subprocess.TimeoutExpired:
            print("a step took too long; trying again", flush=True)
        time.sleep(every)
    print("watch ended; run it again to keep conducting")


def adopt(branch):
    fetch()
    rec, busy = conduct()
    if busy:
        sys.exit(busy)
    step = Step(rec)
    if step.auto.get("train"):
        sys.exit(f"{step.auto['train']['branch']} is already running")
    head = git("rev-parse", ref(branch))
    step.auto["train"] = {"branch": branch, "sha": head, "aboard": [[branch, head]]}
    step.save()
    ensure_run(branch, head)
    print(f"adopted {branch} @ {head[:8]}")


def listing():
    fetch()
    _, rec = baton.read()
    auto = rec.get("auto") or {}
    t, held, landed = auto.get("train"), auto.get("held") or {}, auto.get("landed")
    print(f"train: {t['branch']} @ {t['sha'][:8]} with {', '.join(b for b, _ in t['aboard'])}" if t else "train: none")
    for b, state, sha in candidates():
        if held.get(b, {}).get("mark") == sha:
            print(f"held   {b}  ({held[b]['why']})")
        else:
            print(f"{state:6} {b}")
    if landed:
        print(f"last landed: {landed['sha'][:8]} {', '.join(landed['branches'])}"
              + (" LIVE" if landed.get("live") else " (not proven live yet)"))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("cmd", choices="ready hold remind twins list queue tick watch adopt".split())
    p.add_argument("branch", nargs="?")
    p.add_argument("--minutes", type=int, default=600)
    p.add_argument("--every", type=int, default=240, help="seconds between steps")
    a = p.parse_args()
    os.chdir(git("rev-parse", "--show-toplevel"))
    if a.cmd in ("ready", "hold"):
        mark(a.cmd)
    elif a.cmd == "remind":
        remind()
    elif a.cmd == "twins":
        fetch()
        sys.exit(3 if show_twins(a.branch or git("rev-parse", "--abbrev-ref", "HEAD")) else 0)
    elif a.cmd == "list":
        listing()
    elif a.cmd == "queue":
        fetch()
        show_queue()
    elif a.cmd == "tick":
        sys.exit(tick())
    elif a.cmd == "watch":
        watch(a.minutes, a.every)
    elif a.branch:
        adopt(a.branch)
    else:
        sys.exit("adopt needs a branch")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, subprocess.CalledProcessError) as e:
        sys.exit(f"ship-train: {e}")
