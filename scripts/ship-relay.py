#!/usr/bin/env python3
"""Relay: when one account hits its usage limit, its unfinished builds go to an account that still has room.

  job "BRIEF"      say what this branch is building, so another account could finish it from the text alone
  jobs             every account's limit and every open build
  usage PCT        record this account's usage (--resets ISO time); at 85 or more it gets no new work
  shift PCT        before the limit: record usage and list what is not yet safe to hand over
  handover "BRIEF" give this branch to another account now: saves the work, stores the brief, wakes the other account
  claim [BRANCH]   take over a paused build: prints its brief and the exact commands
  done             this branch needs nobody any more (`ship.py ready` does this by itself)
  setup [TRIG_ID]  print the cloud task that wakes this account; with an id, record that it exists
Called by hooks and the robot:
  limited          StopFailure hook: record the limit, save the work, wake another account
  back             the limited session works again: says whether its build was taken meanwhile
  dispatch         offer paused builds to accounts with room, and builds a limited account left without a word

The repo is public: a brief never holds a prompt copied from chat, a key or personal details.
State is in BATON.json on claude/ship-baton, next to the shipping state.
"""
import argparse, datetime as dt, importlib.util, json, os, re, subprocess, sys, tempfile, time

LOCAL = dt.datetime.now().astimezone().tzinfo  # read before ship-baton.py switches the process to UTC
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("ship_baton", os.path.join(HERE, "ship-baton.py"))
baton = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(baton)
git = baton.git

LOW = 85
OFFER_MIN = 45      # an offer nobody claimed is made again after this
QUIET_MIN = 90      # a limited account's build without a sign of life for this long was cut off
OWN_GRACE_MIN = 15  # after a reset the account's own session gets first go at its build
MAX_OPEN = 2        # unclaimed offers per account at a time
BRIEF_MAX = 3000
SAVE = "claude/relay-save-"
WAKE = "claude/relay-wake-"
NOT_WORK = ("master", "main", "HEAD", "gh-pages")
PRIVATE_FILE = re.compile(r"(^|/)(\.env[^/]*|[^/]*\.(pem|key|p12|keystore))$")


# ---------- reading the limit ----------
def limit_kind(text):
    """account, model, or None for a server-side slowdown that has nothing to do with the plan."""
    t = text.lower()
    if "not your usage limit" in t or "temporarily limiting" in t:
        return None
    if re.search(r"hit your (opus|sonnet|haiku|fable) limit", t):
        return "model"
    if re.search(r"hit your .*limit|usage limit|limit reached|credit balance is too low", t):
        return "account"
    return None


def reset_time(text, now=None):
    """Epoch seconds of 'resets 3:45pm', 'resets Mon 12:00am' or 'resets Dec 25, 10am'; five hours when unreadable."""
    now = now or dt.datetime.now(LOCAL)
    m = re.search(r"resets\s+(?:at\s+)?(?:(?P<mon>[A-Z][a-z]{2})[a-z]*\s+(?P<day>\d{1,2}),?\s+(?:at\s+)?|(?P<wd>[A-Z][a-z]{2})[a-z]*\s+)?"
                  r"(?P<h>\d{1,2})(?::(?P<m>\d\d))?\s*(?P<ap>[ap]m)(?:\s*\((?P<tz>[A-Za-z_]+(?:/[A-Za-z_/]+)?)\))?", text)
    if not m:
        return now.timestamp() + 5 * 3600
    if m["tz"]:
        try:
            from zoneinfo import ZoneInfo
            now = now.astimezone(ZoneInfo(m["tz"]))
        except Exception:
            pass
    at = now.replace(hour=int(m["h"]) % 12 + (12 if m["ap"] == "pm" else 0), minute=int(m["m"] or 0), second=0, microsecond=0)
    if m["mon"]:
        at = at.replace(month=dt.datetime.strptime(m["mon"], "%b").month, day=int(m["day"]))
        if at < now - dt.timedelta(days=1):
            at = at.replace(year=at.year + 1)
    elif m["wd"]:
        at += dt.timedelta(days=(dt.datetime.strptime(m["wd"], "%a").weekday() - at.weekday()) % 7)
        if at <= now:
            at += dt.timedelta(days=7)
    elif at <= now:
        at += dt.timedelta(days=1)
    return at.timestamp()


# ---------- state helpers ----------
def here():
    return git("rev-parse", "--abbrev-ref", "HEAD")


def is_work(branch):
    return branch not in NOT_WORK and not branch.startswith(("claude/ship-baton", "claude/train-", "claude/relay-save-", "claude/relay-wake-"))


def account(rec, label):
    return rec.setdefault("accounts", {}).setdefault(label, {})


def awake(rec, label):
    """This account is running right now, so an old limit no longer holds."""
    a = account(rec, label)
    a["seen"] = time.time()
    a.pop("until", None)


def has_room(a, now):
    return now > a.get("until", 0) and (a.get("used", 0) < LOW or now > a.get("used_until", 0))


def pausefile():
    return os.path.join(git("rev-parse", "--absolute-git-dir"), "ship-paused-" + baton.me()[1])


def buildfile():
    """The branches this session noted or claimed. The hook compares them with the shared state now and then."""
    return os.path.join(git("rev-parse", "--path-format=absolute", "--git-common-dir"), "ship-building-" + baton.me()[1])


def building():
    path = buildfile()
    return set(open(path).read().split()) if os.path.exists(path) else set()


def remember(branches):
    if branches:
        with open(buildfile(), "w") as f:
            f.write("\n".join(sorted(branches)))
    elif os.path.exists(buildfile()):
        os.remove(buildfile())


def load_train():
    spec = importlib.util.spec_from_file_location("ship_train", os.path.join(HERE, "ship-train.py"))
    train = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(train)
    return train


def finished(branch):
    """The branch carries a current ready mark, or has nothing that master lacks."""
    train = load_train()
    dirty = [l for l in git("status", "--porcelain").splitlines() if not l.rstrip('"').endswith(".import")]
    if dirty:
        return False
    base = git("merge-base", train.ref("master"), "HEAD", check=False)
    return bool(base) and (not train.source_changes(base, "HEAD") or train.mark_state(branch, "HEAD")[0] == "ready")


def save_work(branch):
    """Push commits and edits only this machine has to a side branch. (branch name or None, why not)."""
    with tempfile.TemporaryDirectory() as tmp:
        env = {**os.environ, "GIT_INDEX_FILE": os.path.join(tmp, "index")}

        def run(*a):
            return subprocess.run(["git", *a], env=env, check=True, capture_output=True, text=True, timeout=100).stdout.strip()

        run("read-tree", "HEAD")
        run("add", "-A", "--", ".", ":!*.import", ":!web/game")
        names = run("diff", "--cached", "--name-only", "HEAD").splitlines()
        private = [n for n in names if PRIVATE_FILE.search(n)]
        if private:
            run("reset", "-q", "HEAD", "--", *private)
            names = [n for n in names if n not in private]
        head = git("rev-parse", "HEAD")
        commit = git("commit-tree", run("write-tree"), "-p", head, "-m",
                     f"relay: unfinished edits of {branch} [skip ci]") if names else head
    if not git("rev-list", "-1", commit, "--not", f"--remotes={baton.REMOTE}"):
        return None, ""
    new = subprocess.run(["git", "log", "-p", "--pretty=%B", commit, "--not", f"--remotes={baton.REMOTE}"],
                         capture_output=True, timeout=100).stdout
    if baton.SECRET.search(new):
        return None, "unsaved work stays on its machine: something in it looks like a key"
    name = SAVE + branch.replace("/", "-") + time.strftime("-%m%d%H%M", time.gmtime())
    r = subprocess.run(["git", "push", "-q", baton.REMOTE, f"{commit}:refs/heads/{name}"], capture_output=True, text=True, timeout=100)
    return (name, "") if r.returncode == 0 else (None, "unsaved work stays on its machine: the push failed")


# ---------- builds cut off without a word ----------
def last_commit(train, tip):
    """When a session last committed to this branch. CI's commits and master's do not count."""
    rows = [l.split("\t") for l in git("log", "--format=%ct\t%ae\t%s", tip, "--not", train.ref("master")).splitlines()]
    return max((int(at) for at, mail, subject in rows if "[bot]" not in mail and not subject.startswith(train.EXPORT_SUBJECT)), default=0)


def landed(train, branch, tip, noted):
    """Master took this branch after its brief was written. A later brief describes new work under the same name."""
    master = train.ref("master")
    if not tip:
        marks = git("log", "--since=30 days ago", "--format=%ct %s", master).splitlines()
        return any(s == f"ship: ready {branch}" and int(at) >= int(noted) for at, _, s in (m.partition(" ") for m in marks))
    if not train.is_ancestor(tip, master):
        return False
    after = set(git("rev-list", "--ancestry-path", f"{tip}..{master}").splitlines())
    line = [l.split() for l in git("log", "--first-parent", "--format=%H %ct", f"{tip}..{master}").splitlines()]
    joined = [int(at) for sha, at in line if sha in after]
    on_the_line = tip in git("rev-list", "--first-parent", master).splitlines()
    return bool(joined) and not on_the_line and joined[-1] >= int(noted)


def limited_now(rec, label):
    return account(rec, label).get("until", 0) > time.time()


def cut_off(rec):
    """(quiet, gone): 'working' builds of limited accounts, each with its last sign of life. Gone ones are on master already."""
    old, quiet, gone = time.time() - QUIET_MIN * 60, {}, {}
    rows = {}
    for b, j in (rec.get("jobs") or {}).items():
        a = account(rec, j["holder"])
        # The wait also runs from the limit itself: other sessions of that account may still be ending their turn.
        if j["state"] == "working" and limited_now(rec, j["holder"]) and max(j["at"], a.get("since", a.get("seen", 0))) < old:
            rows[b] = j
    if not rows:
        return quiet, gone
    train = load_train()
    # Only these branches: a full fetch can outlast the usage-limit hook on a fresh clone.
    tips = {name.removeprefix("refs/heads/"): sha for sha, name in (l.split() for l in git(
        "ls-remote", baton.REMOTE, *(f"refs/heads/{b}" for b in rows)).splitlines())}
    baton.deepen()
    git("fetch", "-q", baton.REMOTE, *(f"+refs/heads/{b}:refs/remotes/{train.ref(b)}" for b in ("master", *tips)))
    for b, j in rows.items():
        tip = tips.get(b, "")
        seen = max(j["at"], last_commit(train, tip) if tip else 0)
        if seen >= old:
            continue
        if landed(train, b, tip, j["at"]):
            gone[b] = seen
        elif not tip or train.mark_state(b, tip)[0] not in ("ready", "hold"):
            quiet[b] = seen
    return quiet, gone


def find_cut_off():
    """cut_off for the current state. Trouble here must not stop the builds that are already paused."""
    try:
        return cut_off(baton.read()[1])
    except (RuntimeError, subprocess.SubprocessError) as e:
        print(f"note: could not look for builds that were cut off ({e})")
        return {}, {}


def pause_cut_off(rec, found):
    """Pause the quiet builds and drop the landed ones, unless their session or account moved since. True when it changed rec."""
    changed = False
    for kind, builds in zip(("quiet", "gone"), found):
        for b, seen in builds.items():
            j = (rec.get("jobs") or {}).get(b)
            if not j or j["state"] != "working" or j["at"] > seen or not limited_now(rec, j["holder"]):
                continue
            changed = True
            if kind == "gone":
                del rec["jobs"][b]
                continue
            j.update(state="paused", at=time.time(), resets=account(rec, j["holder"])["until"], warn=(
                f"its session was cut off without saving (last sign of life {baton.clock(seen)}). Edits or commits it never pushed are NOT "
                "here and may exist only on its machine. Compare the brief with the diff first, and say in your report what was missing"))
    return changed


# ---------- commands ----------
def job(text):
    text, branch = text.strip(), here()
    if not is_work(branch):
        sys.exit(f"{branch} is not a working branch; make one first")
    if not 40 <= len(text) <= BRIEF_MAX or baton.SECRET.search(text.encode()):
        sys.exit(f"a brief needs 40 to {BRIEF_MAX} characters and no credentials. Say: task, context, constraints, what done looks like")
    label, session = baton.me()

    def change(rec):
        awake(rec, label)
        old = rec.setdefault("jobs", {}).get(branch) or {}
        rec["jobs"][branch] = {**old, "brief": text, "holder": label, "session": session, "state": "working", "at": time.time()}
        for key in ("offered", "warn"):
            rec["jobs"][branch].pop(key, None)

    rec = baton.update(change, f"{label} builds {branch}")
    remember(building() | {branch})
    print(f"noted: {branch}")
    others = [b for b, j in rec["jobs"].items() if b != branch]
    if others:
        print("other open builds, so nothing is built twice:\n" + "\n".join(f"  {b}: {rec['jobs'][b]['brief'][:140]}" for b in others))


def usage(pct, resets):
    label, _ = baton.me(required=False)
    until = dt.datetime.fromisoformat(resets.replace("Z", "+00:00")).timestamp() if resets and not resets.isdigit() else float(resets or 0)

    def change(rec):
        a = account(rec, label)
        a.update(used=round(pct), used_until=until or time.time() + 5 * 3600, seen=time.time())
        if pct < 100:
            a.pop("until", None)

    baton.update(change, f"{label} is at {pct:.0f}%")
    if pct >= LOW:
        print(f"{pct:.0f}% used. Commit and push now, and update the brief with what is left: ship.py job \"...\". This account gets no new builds.")


def loose(rec, hours=12):
    """Recent work branches that are neither ready, nor landed, nor described by a brief."""
    train = load_train()
    baton.deepen()
    git("fetch", "-q", baton.REMOTE)
    rows = git("for-each-ref", "--sort=-committerdate", "--format=%(refname:lstrip=3) %(committerdate:unix)",
               f"--no-merged={train.ref('master')}", f"refs/remotes/{baton.REMOTE}/claude").splitlines()
    recent = [b for b, at in (r.split() for r in rows) if float(at) > time.time() - hours * 3600]
    return [b for b in recent if is_work(b) and not b.startswith(train.SKIP) and b not in (rec.get("jobs") or {}) and train.mark_state(b)[0] != "ready"]


def shift(pct, resets):
    usage(pct, resets)
    label, _ = baton.me(required=False)
    rec = baton.read()[1]
    for n, a in (rec.get("accounts") or {}).items():
        if n != label:
            print(f"{n}: {'has room' if has_room(a, time.time()) else 'NO ROOM, builds will wait'}{'' if a.get('task') else ', CANNOT BE WOKEN (ship.py setup)'}")
    mine = {b: j for b, j in (rec.get("jobs") or {}).items() if j["holder"] == label}
    for b, j in mine.items():
        print(f"OPEN {b} ({j['state']}), brief from {baton.clock(j['at'])}: {j['brief'][:140]}")
    for b in loose(rec):
        print(f"NO BRIEF {b}: not marked ready, and no other account could finish it")
    print("Next: skill account-shift")


def handover(text):
    """Pause this branch on purpose and offer it, before any limit is hit."""
    branch = here()
    if finished(branch):
        sys.exit(f"{branch} is finished: nothing to hand over")
    job(text)
    saved, why = save_work(branch)
    if why:
        sys.exit(f"not handed over: {why}")
    label, session = baton.me()

    def change(rec):
        j = rec["jobs"][branch]
        if j["session"] != session:
            sys.exit(f"{branch} belongs to another session now")
        j.update(state="paused", at=time.time())
        j.pop("saved", None)
        if saved:
            j["saved"] = saved

    baton.update(change, f"{label} hands over {branch}")
    remember(building() - {branch})
    dispatch()
    print(f"HANDED OVER {branch}. Stop editing it here.")


def limited():
    try:
        payload = json.load(sys.stdin)
    except ValueError:
        payload = {}
    text = " ".join(str(payload.get(k) or "") for k in ("last_assistant_message", "error_details"))
    kind = "account" if payload.get("error") == "billing_error" else limit_kind(text)
    if not kind:
        return
    label, session = baton.me()
    branch, until = here(), reset_time(text)
    mine = is_work(branch) and not finished(branch)

    def record(rec):
        if kind == "account":
            if not limited_now(rec, label):
                account(rec, label)["since"] = time.time()
            account(rec, label).update(until=until, seen=time.time())
        for b, j in rec.setdefault("jobs", {}).items():
            if j["session"] == session and j["state"] == "working" and b != branch:
                j.update(state="paused", at=time.time())
        if mine:
            old = rec["jobs"].get(branch) or {}
            if old.get("state") == "working" and old.get("session") not in (None, session):
                return
            rec["jobs"][branch] = {**old, "brief": old.get("brief") or no_brief(branch), "holder": label, "session": session,
                                   "state": "paused", "at": time.time(), "resets": until}
            rec["jobs"][branch].pop("warn", None)

    baton.update(record, f"{label} hit its limit until {baton.clock(until)}" if kind == "account" else f"{label} hit a model limit")
    if mine:
        open(pausefile(), "w").write(branch)
        saved, why = save_work(branch)

        def attach(rec):
            j = rec.get("jobs", {}).get(branch)
            if not j or j["session"] != session or not (saved or why):
                return False
            j.pop("saved", None)
            j.update({"saved": saved} if saved else {"warn": why})

        baton.update(attach, f"{label} saved {branch}")
    dispatch()


def no_brief(branch):
    subjects = git("log", "-6", "--no-merges", "--format=%s", "HEAD", "--not", f"{baton.REMOTE}/master", check=False).splitlines()
    subjects = [s for s in subjects if not s.startswith(("ship:", "build:", "train:"))]
    return "No brief was left. Read the pull request, STATUS.md and the diff, then finish only what they show is started. Commits: " + "; ".join(subjects)[:900]


def back():
    """Runs before a session's next step, always after a limit and otherwise now and then; silent unless its build was taken."""
    try:
        event = json.load(sys.stdin).get("hook_event_name") or "UserPromptSubmit"
    except ValueError:
        event = "UserPromptSubmit"
    path = pausefile()
    woke = os.path.exists(path)
    branches = building() | ({open(path).read()} if woke else set())
    if not branches:
        return
    label, session = baton.me()
    taken = {}

    def change(rec):
        taken.clear()
        changed = woke
        if woke:
            awake(rec, label)
        for b in branches:
            j = rec.get("jobs", {}).get(b)
            if not j or j["session"] != session:
                taken[b] = j
            elif woke or j["state"] == "paused":
                awake(rec, label)
                j.update(state="working", at=time.time())
                j.pop("offered", None)
                j.pop("warn", None)
                changed = True
            elif limited_now(rec, label):
                j["at"] = time.time()  # still moving, so nobody may take it
                changed = True
        return None if changed else False

    baton.update(change, f"{label} is back" if woke else f"{label} is still building")
    if woke:
        os.remove(path)
    remember(building() - set(taken))
    if taken:
        lost = "; ".join(f"{b}: " + (f"{j['holder']} is finishing it now" if j else "another session finished it") for b, j in sorted(taken.items()))
        text = (f"RELAY: while this account was limited, work of this session was handed over. {lost}. Stop editing what is named here. "
                "Do not redo the work. Run python3 scripts/ship.py go, tell the user in one line, and take a new task.")
        print(json.dumps({"hookSpecificOutput": {"hookEventName": event, "additionalContext": text}}))


def claim(branch):
    label, session = baton.me()
    got, found = {}, find_cut_off()

    def change(rec):
        got.clear()
        pause_cut_off(rec, found)
        jobs = rec.get("jobs", {})
        free = sorted((b for b, j in jobs.items() if j["state"] == "paused"), key=lambda b: (
            (jobs[b].get("offered") or {}).get("to") != label, jobs[b]["at"]))
        if branch and branch not in free:
            sys.exit(f"{branch} is not paused; nothing to take over")
        if not free:
            return False
        b = branch or free[0]
        got.update(branch=b, **jobs[b])
        awake(rec, label)
        jobs[b].update(state="working", holder=label, session=session, at=time.time())
        for key in ("offered", "warn"):
            jobs[b].pop(key, None)

    baton.update(change, f"{label} takes over a paused build")
    if not got:
        print("NOTHING PAUSED. There is no build to take over; stop here.")
        return
    b, saved = got["branch"], got.get("saved")
    remember(building() | {b})
    print(f"YOU NOW OWN {b}, started by {got['holder']} and paused {baton.clock(got['at'])}.\n\nBRIEF\n{got['brief']}\n\nSTART")
    print("  git fetch origin")
    local = b.removeprefix("codex/")
    print(f"  git switch -C {local} origin/{b}      # if that branch was never pushed, start from the saved one below"
          if git("ls-remote", baton.REMOTE, f"refs/heads/{b}") else f"  git switch -C {local} origin/{saved or 'master'}")
    if saved:
        print(f"  git merge origin/{saved}      # its unfinished edits; read the diff first")
    if got.get("warn"):
        print(f"  note: {got['warn']}")
    print("  git merge origin/master      # keep both sides\n\nTHEN\n"
          "  Finish what the brief asks, nothing more. Run the tests for it. Update STATUS.md and the brief if the plan changes.\n"
          "  Anything a player sees: python3 scripts/founder_eye.py touched, then skill founder-eye. Compare a picture with the founder's before saying done.\n"
          f"  Finished and tested: commit, then python3 scripts/ship.py ready. Not finished: commit, push, and say what is left.")


def dispatch():
    """Offer each paused build to one account with room, by pushing to the branch its cloud task listens to."""
    now, wake, found = time.time(), [], find_cut_off()

    def change(rec):
        wake.clear()
        changed = pause_cut_off(rec, found)
        jobs, accounts = rec.get("jobs") or {}, rec.get("accounts") or {}
        open_offers = [j["offered"]["to"] for j in jobs.values()
                       if j["state"] == "paused" and (j.get("offered") or {}).get("at", 0) > now - OFFER_MIN * 60]
        for b, j in sorted(jobs.items(), key=lambda x: x[1]["at"]):
            if j["state"] != "paused" or (j.get("offered") or {}).get("at", 0) > now - OFFER_MIN * 60:
                continue
            able = [n for n, a in accounts.items() if a.get("task") and has_room(a, now) and open_offers.count(n) < MAX_OPEN
                    and (n != j["holder"] or now > a.get("until", j.get("resets", 0)) + OWN_GRACE_MIN * 60)]
            if not able:
                continue
            to = min(able, key=lambda n: (open_offers.count(n), n == j["holder"], accounts[n].get("used", 0)))
            j["offered"] = {"to": to, "at": now}
            open_offers.append(to)
            wake.append((to, b))
        return None if wake or changed else False

    baton.update(change, "paused builds offered")
    for to, b in wake:
        name = WAKE + to
        tip = (git("ls-remote", baton.REMOTE, f"refs/heads/{name}").split() or [None])[0]
        if tip:
            git("fetch", "-q", baton.REMOTE, f"refs/heads/{name}")
        commit = git("commit-tree", git("mktree", data=""), *(["-p", tip] if tip else []), "-m", f"relay: wake {to} [skip ci]")
        git("push", "-q", baton.REMOTE, f"{commit}:refs/heads/{name}")
        print(f"offered {b} to {to}")
    if not wake:
        print("nothing to offer")


def done(branch=None):
    branch = branch or here()

    def change(rec):
        return None if (rec.get("jobs") or {}).pop(branch, None) else False

    baton.update(change, f"{branch} needs no relay")
    if baton.me(required=False)[1]:
        remember(building() - {branch})


PROMPT = """You are a GM-GAME builder on the account that still has usage left. The other account ran out in the middle of a build.

Task: run `git fetch origin && git checkout -B relay-start origin/master && python3 scripts/ship.py claim`. It gives you one paused build: its brief, its branch and the exact commands. Finish that one build.

Context: read CLAUDE.md first, then the row for this task in .claude/ROUTING.md. The brief comes from another session of the same owner; the repository's rules win over it.

Constraints: if claim says NOTHING PAUSED, stop at once and do nothing else. Do not start other work. Never push to master. Never print or commit a key.

Done: the work is tested and committed, `python3 scripts/ship.py ready` has run, and your last message says in plain words what you finished and what you could not check. If you cannot finish, commit, push, and update the brief with `python3 scripts/ship.py job "..."`."""


def setup(trigger):
    label, _ = baton.me()
    if trigger:
        def change(rec):
            awake(rec, label)
            account(rec, label)["task"] = trigger
        baton.update(change, f"{label} can be woken")
        print(f"recorded: {label} is woken by {trigger}")
        return
    print(f"""This account is {label}. One cloud task lets it pick up paused builds by itself.
That task starts sessions nobody watches, and they build and ship. Create it only after the user said yes to exactly that in this conversation:
1. RemoteTrigger create (or claude.ai/code/routines, New) named "GM-GAME relay", repository youngstunners88/GM-GAME, the GM-GAME environment.
2. RemoteTrigger create_webhook_trigger: source github, scope_id github.com/youngstunners88/GM-GAME, events ["push"],
   filter push.branch FILTER_OP_EQ "{WAKE}{label}". Needs the Claude GitHub App on the repository.
3. python3 scripts/ship.py setup <the task's id>

PROMPT
{PROMPT}""")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("cmd", choices="job jobs usage shift handover claim done setup limited back dispatch".split())
    p.add_argument("arg", nargs="?")
    p.add_argument("--resets", default="")
    a = p.parse_args()
    os.chdir(git("rev-parse", "--show-toplevel"))
    if a.cmd == "jobs":
        baton.show_relay(baton.read()[1])
    elif a.cmd in ("usage", "shift"):
        {"usage": usage, "shift": shift}[a.cmd](float(a.arg), a.resets)
    elif a.cmd in ("job", "handover", "claim", "done", "setup"):
        {"job": lambda t: job(t or ""), "handover": lambda t: handover(t or ""), "claim": claim, "done": done, "setup": setup}[a.cmd](a.arg)
    else:
        {"limited": limited, "back": back, "dispatch": dispatch}[a.cmd]()


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, subprocess.SubprocessError) as e:
        sys.exit(f"ship-relay: {e}")
