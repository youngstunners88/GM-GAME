#!/usr/bin/env python3
"""Who is conducting the merge train, shared by every account and machine through one git ref.

The baton is a small JSON file on branch claude/ship-baton. Updates are plain fast-forward pushes, so when two
sessions reach for it at once git accepts exactly one. Nothing here touches the working tree, master or a train branch.

  status                      show the holder, the train, the note and what to do next (--json for the raw record)
  take   [--train B] [--note] become conductor; refused while another session's lease is alive
  beat   [--wait MIN] [--note] renew the lease; --wait covers a known quiet stretch such as a gate run
  pass   [--note]             give it up on purpose, with the next step in the note
  limited                     same as pass, called by the rate-limit hook
  wait   [--max MIN]          standby: block without using tokens until the baton can be taken, then exit 0
  ask                         ask a working conductor for the job; its next step hands it over. Then `wait`
  tell "TEXT"                 leave a message for the other sessions; `status` shows it to them until they `ack`
  log                         what happened, newest first
  rescue DIR                  write the last holder's unpushed commits to DIR/unpushed.patch
  job    start|done|failed    recorded by ship-to-master.sh; never renews the lease
"""
import argparse, contextlib, hashlib, io, json, os, re, subprocess, sys, time

os.environ["TZ"] = "UTC"
REF = "refs/heads/" + os.environ.get("SHIP_BATON_BRANCH", "claude/ship-baton")
REMOTE = os.environ.get("SHIP_BATON_REMOTE", "origin")
LEASE_MIN = 20
MAX_WAIT_MIN = 180
ROBOT = "github-robot"  # .github/workflows/ship-train.yml; any session may take over from it at any time
PATCH_CAP = 400_000
# The repo is public: a patch that looks like it carries a credential is listed by commit name only.
SECRET = re.compile(rb"PRIVATE KEY-----|\b(sk|rk|pk)[-_][A-Za-z0-9_-]{16,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_|AKIA[0-9A-Z]{16}"
                    rb"|AIza[0-9A-Za-z_-]{30,}|xox[abpr]-|rpa_[A-Za-z0-9]{20,}|eyJ[A-Za-z0-9_-]{20,}\.eyJ"
                    rb"|(?i:(api[_-]?key|secret|token|passw(or)?d)[\"']?\s*[:=]\s*[\"'][^\s\"']{16,})")


def git(*args, data=None, check=True):
    r = subprocess.run(["git", *args], input=data, capture_output=True, text=True, errors="replace", timeout=180)
    if check and r.returncode:
        raise RuntimeError(f"git {args[0]}: {r.stderr.strip()[:400]}")
    return r.stdout.strip() if r.returncode == 0 else ""


def deepen():
    """Cloud clones are shallow, and git cannot tell there what already landed. Fetch the missing history, commits and trees only."""
    if git("rev-parse", "--is-shallow-repository") != "true":
        return
    key = f"remote.{REMOTE}.partialclonefilter"
    had = git("config", "--get", key, check=False)
    git("fetch", "-q", "--unshallow", "--filter=blob:none", REMOTE)
    if not had:
        git("config", "--unset", key, check=False)  # later fetches bring whole files again


def me(required=True):
    account = os.environ.get("CLAUDE_CODE_ACCOUNT_UUID", "")
    label = os.environ.get("SHIP_ACCOUNT") or (
        "acct-" + hashlib.sha256(account.encode()).hexdigest()[:6] if account else "acct-unknown")
    session = (os.environ.get("SHIP_SESSION") or os.environ.get("CLAUDE_CODE_SESSION_ID")
               or os.environ.get("CLAUDE_CODE_REMOTE_SESSION_ID"))
    if not session and required:
        sys.exit("no session id: set SHIP_SESSION to a name that is unique to this session")
    return label, session


def read():
    """Return (tip sha or None, record). An unreachable remote raises; it never looks like a free baton."""
    out = git("ls-remote", REMOTE, REF)
    if not out:
        return None, {"state": "free", "note": "never taken"}
    tip = out.split()[0]
    git("fetch", "-q", REMOTE, REF)
    return tip, json.loads(git("show", f"{tip}:BATON.json"))


def write(tip, rec, subject, patch=None):
    """Push the new record on top of tip. False means someone else moved the baton first."""
    entries = f"100644 blob {git('hash-object', '-w', '--stdin', data=json.dumps(rec, indent=2) + chr(10))}\tBATON.json\n"
    if patch is None and tip and rec.get("patch"):
        patch = subprocess.run(["git", "show", f"{tip}:unpushed.patch"], capture_output=True).stdout
    if patch:
        blob = subprocess.run(["git", "hash-object", "-w", "--stdin"], input=patch, capture_output=True, check=True)
        entries += f"100644 blob {blob.stdout.decode().strip()}\tunpushed.patch\n"
    page = "# Shipping, right now\n\nWritten by `scripts/ship.py`; do not edit.\n\n```\n" + render(rec) + "```\n"
    entries += f"100644 blob {git('hash-object', '-w', '--stdin', data=page)}\tSTATE.md\n"
    tree = git("mktree", data=entries)
    parent = ["-p", tip] if tip else []
    commit = git("commit-tree", tree, *parent, "-m", f"baton: {subject} [skip ci]")
    r = subprocess.run(["git", "push", "-q", REMOTE, f"{commit}:{REF}"], capture_output=True, text=True, timeout=180)
    if r.returncode == 0:
        return True
    if "rejected" in r.stderr and ("fetch first" in r.stderr or "non-fast-forward" in r.stderr
                                   or "cannot lock ref" in r.stderr or "failed to update ref" in r.stderr):
        return False
    raise RuntimeError(f"cannot push the baton: {r.stderr.strip()[:400]}")


def mine(rec):
    session = me(required=False)[1]
    return bool(session) and rec["state"] == "held" and rec.get("session") == session


def mark(held):
    """A file in the git dir tells the hooks that this session holds the baton."""
    path = os.path.join(git("rev-parse", "--git-dir"), "ship-baton-" + me()[1])
    if held:
        open(path, "w").close()
    elif os.path.exists(path):
        os.remove(path)


def takeable(rec):
    return abandoned(rec) or rec.get("session") == ROBOT


def abandoned(rec):
    """Nobody is conducting. The robot counts as somebody, so a standby session sleeps through the night."""
    return rec["state"] != "held" or time.time() > rec["lease_until"]


def clock(t):
    return time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime(t))


def render(rec):
    """The state as text for anyone, not from one session's point of view."""
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        show(rec, reader=False)
    return out.getvalue()


def unread(rec):
    session = me(required=False)[1]
    return [m for m in rec.get("messages") or [] if m["session"] != session and session not in m["read"]]


def show(rec, reader=True):
    s = rec["state"]
    if s == "held" and abandoned(rec):
        s = "EXPIRED (holder went quiet)"
    print(f"baton:  {s}" + ("  <- this session" if reader and mine(rec) else ""))
    if rec.get("holder"):
        print(f"holder: {rec['holder']} session {rec['session'][:8]}, last seen {clock(rec['seen'])}")
    if rec["state"] == "held":
        print(f"lease:  until {clock(rec['lease_until'])}")
    for key in ("train", "head", "note"):
        if rec.get(key):
            print(f"{key + ':':7} {rec[key]}")
    if rec.get("wanted"):
        print(f"asked:  {rec['wanted']['holder']} wants the job; the conductor's next step hands it over")
    auto = rec.get("auto") or {}
    if auto.get("train"):
        print("aboard: " + ", ".join(b for b, _ in auto["train"]["aboard"]))
    for b, h in (auto.get("held") or {}).items():
        print(f"HELD:   {b} ({h['why']}). Its builder fixes it, then runs ship-train.py ready")
    if auto.get("landed"):
        done = auto["landed"]
        print(f"landed: {done['sha'][:8]} {', '.join(done['branches'])}" + (" (live)" if done.get("live") else " (deploy not proven yet)"))
    if health(rec):
        print(f"checks: {health(rec)}")
    show_relay(rec)
    for m in reversed(unread(rec) if reader else rec.get("messages") or []):  # newest first: session start shows only the top
        print(f"message from {m['holder']}, {clock(m['at'])}: {m['text']}")
    if rec.get("job"):
        j = rec["job"]
        print(f"gates:  {j['state']} on {j['branch']} @ {j['sha'][:8]}, since {clock(j['at'])} ({j['holder']})")
        if j["state"] == "start":
            print("        That run can still land on its own: a rate limit stops the chat, not the shell. Check master.")
    if rec.get("unpushed"):
        print("unpushed commits of the last holder" + ("" if rec.get("patch") else " (names only)") + ":")
        for line in rec["unpushed"]:
            print("   ", line)
        if rec.get("patch"):
            print("    get them: python3 scripts/ship-baton.py rescue <empty dir>, read the patch, then git am")
    if reader and takeable(rec):
        print("next:   free to take -> python3 scripts/ship-baton.py take, then skill ship-handover")


def health(rec, last=15):
    """One line that names the slowest and the most often failing check of the last measured runs."""
    runs = (rec.get("runs") or [])[-last:]
    if not runs:
        return ""
    count = lambda names: sorted(((names.count(n), n) for n in set(names)), reverse=True)
    red = [r for r in runs if r["result"] != "success"]
    mins = sorted(r["min"] for r in runs if r["result"] == "success")
    text = f"last {len(runs)} checks: {len(red)} failed"
    if mins:
        text += f", {mins[len(mins) // 2]:g} min typical"
    slow = count([r["slow"][0] for r in runs])
    secs = max(r["slow"][1] for r in runs if r["slow"][0] == slow[0][1])
    text += f". Slowest: {slow[0][1]} ({secs}s)"
    worst = count([g for r in red for g in r["failed"]])
    if worst:
        text += ". Fails most: " + ", ".join(f"{n} x{c}" for c, n in worst[:3])
    return text


def show_relay(rec):
    """Each account's limit and the open builds."""
    now = time.time()
    for name, a in (rec.get("accounts") or {}).items():
        if a.get("until", 0) > now:
            state = f"LIMITED until {clock(a['until'])}"
        else:
            state = f"{a['used']}% used" if a.get("used") and a.get("used_until", 0) > now else "working"
        print(f"account: {name} {state}" + ("" if a.get("task") else "; cannot be woken yet (ship.py setup)"))
    for b, j in (rec.get("jobs") or {}).items():
        offer = f", offered to {j['offered']['to']}" if j.get("offered") else ""
        print(f"{'PAUSED' if j['state'] == 'paused' else 'build'}:  {b} ({j['holder']}, {clock(j['at'])}{offer}): {j['brief'][:160]}")


def local_work():
    """Commits only this clone has, as (subjects, patch bytes or None)."""
    branch = git("rev-parse", "--abbrev-ref", "HEAD")
    spec = ["HEAD", "--not", f"--remotes={REMOTE}"]
    subjects = git("log", "--no-merges", "--format=%h %s", *spec).splitlines()
    if not subjects:
        return branch, [], None
    patch = subprocess.run(["git", "log", "-p", "--binary", "--reverse", "--no-merges", "--pretty=email", *spec, "--",
                            ".", ":!web/game"], capture_output=True, timeout=120).stdout
    safe = len(patch) <= PATCH_CAP and not SECRET.search(patch)
    return branch, subjects[:40], patch if safe else None


def hold(wait=0):
    """Take or renew the baton for an automatic step. Exits when another session has it."""
    label, session = me()

    def change(rec):
        now = time.time()
        until = now + max(wait, LEASE_MIN) * 60
        if mine(rec):
            until = max(until, rec["lease_until"])
        elif not takeable(rec):
            sys.exit("LOST: another session took the baton")
        elif rec.get("holder"):
            rec["previous"] = {k: rec.get(k) for k in ("holder", "session", "state", "seen", "note")}
        rec.update(state="held", holder=label, session=session, seen=now, lease_until=until)

    rec = update(change, f"{label} conducts")
    mark(True)
    return rec


def update(change, subject):
    """Apply change(record) and push, re-reading if another session moved the baton."""
    for _ in range(4):
        tip, rec = read()
        patch = change(rec)
        if patch is False:
            return None
        if write(tip, rec, subject, patch):
            return rec
        time.sleep(1)
    sys.exit("baton kept moving; run status and try again")


def transfer(rec):
    """Give the baton to the session that asked for it, with a fresh lease."""
    to = rec.pop("wanted")
    now = time.time()
    rec["previous"] = {k: rec.get(k) for k in ("holder", "session", "state", "seen", "note")}
    rec.update(state="held", holder=to["holder"], session=to["session"], seen=now, lease_until=now + LEASE_MIN * 60)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("cmd", choices="status take beat pass limited wait ask tell ack log rescue job".split())
    p.add_argument("arg", nargs="?")
    p.add_argument("--train")
    p.add_argument("--note")
    p.add_argument("--wait", type=int, default=0)
    p.add_argument("--max", type=int, default=720)
    p.add_argument("--json", action="store_true")
    p.add_argument("--founder-said", action="store_true", help="take a live lease; only on the founder's own words")
    a = p.parse_args()
    os.chdir(git("rev-parse", "--show-toplevel"))

    if a.cmd == "status":
        _, rec = read()
        print(json.dumps(rec, indent=2)) if a.json else show(rec)
        return
    if a.cmd == "log":
        tip, _ = read()
        if tip:
            print(git("log", "-25", "--date=format-local:%m-%d %H:%M", "--format=%cd %s", tip).replace("baton: ", "").replace(" [skip ci]", ""))
        return
    if a.cmd == "rescue":
        tip, rec = read()
        if not a.arg or not rec.get("patch"):
            sys.exit("no patch in the baton, or no DIR given")
        os.makedirs(a.arg, exist_ok=True)
        dest = os.path.join(a.arg, "unpushed.patch")
        with open(dest, "wb") as f:
            f.write(subprocess.run(["git", "show", f"{tip}:unpushed.patch"], capture_output=True, check=True).stdout)
        print(dest)
        return
    if a.cmd == "wait":
        end = time.time() + a.max * 60
        while time.time() < end:
            try:
                _, rec = read()
                if mine(rec) or abandoned(rec) and rec.get("holder"):
                    show(rec)
                    return
            except (RuntimeError, subprocess.TimeoutExpired) as e:
                print(f"remote not readable, still waiting: {e}", file=sys.stderr)
            time.sleep(int(os.environ.get("SHIP_BATON_POLL", "60")))
        sys.exit("still held; run wait again to stay on standby")

    label, session = me()
    now = time.time()

    if a.cmd == "ask":
        def change(rec):
            if mine(rec):
                print("this session already conducts")
                return False
            if takeable(rec):
                print("nobody has to be asked; run take")
                return False
            rec["wanted"] = {"holder": label, "session": session, "at": now}
        if update(change, f"{label} asks for the job"):
            print("asked. Run wait in the background; it returns when the job is yours")
    elif a.cmd == "tell":
        text = (a.arg or a.note or "").strip()
        if not text or len(text) > 2000 or SECRET.search(text.encode()):
            sys.exit("a message needs 1 to 2000 characters and no credentials; the repo is public")
        def change(rec):
            rec["messages"] = (rec.get("messages") or [])[-19:] + [
                {"at": now, "holder": label, "session": session, "text": text, "read": []}]
        update(change, f"{label} leaves a message")
        print("message left")
    elif a.cmd == "ack":
        def change(rec):
            new = unread(rec)
            for m in new:
                m["read"].append(session)
            return None if new else False
        update(change, f"{label} read the messages")
    elif a.cmd == "take":
        def change(rec):
            if not takeable(rec) and not mine(rec) and not a.founder_said:
                show(rec)
                sys.exit("REFUSED: another conductor is working. Stand by with: python3 scripts/ship-baton.py wait")
            if not mine(rec) and rec.get("holder"):
                rec["previous"] = {k: rec.get(k) for k in ("holder", "session", "state", "seen", "note")}
            rec.update(state="held", holder=label, session=session, seen=now, lease_until=now + LEASE_MIN * 60)
            rec.pop("wanted", None)
            rec["train"] = a.train or rec.get("train")
            rec["note"] = a.note or rec.get("note")
        rec = update(change, f"{label} takes")
        mark(True)
        show(rec)
    elif a.cmd == "beat":
        def change(rec):
            if not mine(rec):
                mark(False)
                show(rec)
                sys.exit("LOST: this session no longer holds the baton. Stop merging and shipping the train.")
            quiet = min(max(a.wait, LEASE_MIN), MAX_WAIT_MIN)
            rec.update(seen=now, lease_until=max(now + quiet * 60, rec["lease_until"] if not a.wait else 0))
            rec["train"] = a.train or rec.get("train")
            rec["note"] = a.note or rec.get("note")
        rec = update(change, f"{label} beats")
        print(f"baton held until {clock(rec['lease_until'])}")
    elif a.cmd in ("pass", "limited"):
        _, rec = read()
        if not mine(rec):
            print("not the holder; nothing to pass")
            return
        branch, subjects, patch = local_work()
        def change(rec):
            if not mine(rec):
                return False
            rec.update(state="free" if a.cmd == "pass" else "limited", seen=now, unpushed=subjects, patch=bool(patch))
            rec["head"] = f"{branch} @ {git('rev-parse', '--short', 'HEAD')}"
            rec["note"] = a.note or rec.get("note")
            if rec.get("wanted"):
                transfer(rec)
            return patch
        if update(change, f"{label} {a.cmd}"):
            mark(False)
            print("baton passed")
    elif a.cmd == "job":
        if a.arg not in ("start", "done", "failed"):
            sys.exit("job needs start, done or failed")
        def change(rec):
            old = rec.get("job") or {}
            if not mine(rec) and not (a.arg != "start" and old.get("session") == session):
                return False
            rec["job"] = {"state": a.arg, "branch": git("rev-parse", "--abbrev-ref", "HEAD"),
                          "sha": git("rev-parse", "HEAD"), "at": now, "holder": label, "session": session}
        update(change, f"gates {a.arg}")


if __name__ == "__main__":
    try:
        main()
    except RuntimeError as e:
        sys.exit(str(e))
