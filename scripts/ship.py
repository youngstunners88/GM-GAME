#!/usr/bin/env python3
"""The front door for shipping GM-GAME. Every session, every account, laptop or cloud, starts here.

  go          what is this session's job right now? (reads the shared state, changes nothing)
  ready       builder: this branch is finished, ship it
  hold        builder: take that back
  takeover    become the shipper; a working shipper is asked first and hands over between two steps
  watch       shipper: do the shipping (run in the background)
  pass        shipper: stop; the other account or GitHub carries on
  list        the train, the queue and what is held
  queue       which waiting branches will clash with each other, before the train finds out
  twins       is another branch doing this same job? (`job` and `ready` ask this too)
  speed       how long work takes to reach players, and what slows it: speed --days 2
  job "..."   builder: what this branch is building, so the other account could finish it (do this first)
  claim       take over a build that a usage limit paused
  jobs        each account's limit and every open build
  shift PCT   before the limit: record usage and list what is not safe to hand over yet (skill account-shift)
  handover    give this branch to another account now: ship.py handover "BRIEF"
  usage PCT   record this account's usage, --resets TIME
  setup       let this account be woken when the other one runs out
  tell "..."  leave a message for the other sessions
  log         what happened, newest first
  doctor      can this machine ship? checks access and the state itself

The state lives on branch claude/ship-baton. Guide: ops/shipping/README.md
"""
import importlib.util, json, os, subprocess, sys, time

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
PY = sys.executable
_spec = importlib.util.spec_from_file_location("ship_baton", os.path.join(HERE, "ship-baton.py"))
baton = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(baton)

TRAIN = ("ready", "hold", "list", "queue", "twins", "watch")
BATON = ("pass", "tell", "log")
RELAY = ("job", "claim", "jobs", "usage", "shift", "handover", "setup", "done")


def call(script, *args):
    return subprocess.run([PY, os.path.join(HERE, script), *args]).returncode


def go():
    _, rec = baton.read()
    baton.show(rec)
    if baton.unread(rec):
        subprocess.run([PY, os.path.join(HERE, "ship-baton.py"), "ack"], stdout=subprocess.DEVNULL)
    print()
    if baton.mine(rec):
        print("YOU ARE THE SHIPPER. Run in the background: python3 scripts/ship.py watch")
    elif baton.abandoned(rec):
        print("NOBODY IS SHIPPING. If the user wants this session to: python3 scripts/ship.py takeover\n"
              "Otherwise build; GitHub's robot starts by itself.")
    elif rec.get("session") == baton.ROBOT:
        print("GITHUB IS SHIPPING. Build, and mark finished branches: python3 scripts/ship.py ready")
    else:
        print(f"{rec['holder']} IS SHIPPING. You are a builder: python3 scripts/ship.py ready\n"
              "To swap, when the user asks: python3 scripts/ship.py takeover")


    label, _ = baton.me(required=False)
    paused = [b for b, j in (rec.get("jobs") or {}).items() if j["state"] == "paused"]
    if paused:
        print(f"PAUSED BY A USAGE LIMIT: {', '.join(paused)}. If the user gave you no other task: python3 scripts/ship.py claim")
    if not (rec.get("accounts") or {}).get(label, {}).get("task"):
        print(f"{label} is not woken by itself when the other account runs out. Only if the user asks for that: python3 scripts/ship.py setup")


def takeover():
    _, rec = baton.read()
    if not baton.mine(rec) and not baton.takeable(rec):
        code = call("ship-baton.py", "ask")
        if code:
            return code
        print("Waiting for the hand-over (the shipper steps every few minutes)...", flush=True)
        while True:
            code = call("ship-baton.py", "wait", "--max", "60")
            if code:
                return code
            _, rec = baton.read()
            if baton.mine(rec) or baton.takeable(rec):
                break
    code = call("ship-baton.py", "take")
    if code == 0:
        print("\nThe job is yours. Run in the background: python3 scripts/ship.py watch")
    return code


def doctor():
    bad = 0

    def check(name, test, fix):
        nonlocal bad
        try:
            result = test()
        except Exception as e:
            result, fix = False, f"{fix} ({str(e)[:160]})"
        bad += not result
        print(f"{'ok  ' if result else 'FAIL'} {name}" + ("" if result else f" -> {fix}"))

    def can_push(branch):
        tip, _ = baton.read()
        r = subprocess.run(["git", "push", "--dry-run", baton.REMOTE, f"{tip or 'HEAD'}:refs/heads/{branch}"],
                           capture_output=True, text=True, timeout=90)
        if r.returncode:
            raise RuntimeError(r.stderr.strip())
        return True

    def gh(*args):
        r = subprocess.run(["gh", *args], capture_output=True, text=True, timeout=60)
        if r.returncode:
            raise RuntimeError(r.stderr.strip())
        return r.stdout

    def state_ok():
        _, rec = baton.read()
        t = (rec.get("auto") or {}).get("train")
        baton.git("fetch", "-q", baton.REMOTE)
        if t:
            baton.git("cat-file", "-e", t["sha"])
        return rec["state"] in ("free", "held", "limited") and (rec["state"] != "held" or bool(rec.get("session")))

    check("this session has an id", lambda: bool(baton.me(required=False)[1]), "export SHIP_SESSION=<a unique name>")
    check("git can merge without a checkout", lambda: "--write-tree" in subprocess.run(
        ["git", "merge-tree", "-h"], capture_output=True, text=True).stdout, "needs git 2.38 or newer")
    check("the shared state is readable and whole", state_ok, "read branch claude/ship-baton by hand before anything else")
    check("may push the shared state", lambda: can_push(baton.REF.removeprefix("refs/heads/")),
          "this machine can build, not ship: use `ready` and let the robot or the other account ship")
    check("may push train branches", lambda: can_push("claude/train-doctor-probe"), "same: build here, ship elsewhere")
    check("gh can read the check runs", lambda: gh("run", "list", "--workflow", "export-game.yml", "--limit", "1") is not None,
          "gh is missing or signed out; build here, ship elsewhere")
    robot = baton.git("ls-tree", f"{baton.REMOTE}/master", ".github/workflows/ship-train.yml", check=False)
    print("ok   the overnight robot is on master" if robot else "note the overnight robot is not on master yet; it starts when its train lands")
    print("\nThis machine can ship." if not bad else f"\n{bad} problem(s) above.")
    return 1 if bad else 0


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "go"
    rest = sys.argv[2:]
    os.chdir(baton.git("rev-parse", "--show-toplevel"))
    if cmd in TRAIN:
        code = call("ship-train.py", cmd, *rest)
        if cmd == "ready" and code == 0:
            call("ship-relay.py", "done")
            if os.path.exists(os.path.join(HERE, "founder_eye.py")):
                call("founder_eye.py", "touched")
        return code
    if cmd == "speed":
        return call("ship-metrics.py", "report", *rest)
    if cmd in RELAY:
        code = call("ship-relay.py", cmd, *rest)
        if cmd == "job" and code == 0:
            call("ship-train.py", "twins")
        return code
    if cmd in BATON:
        return call("ship-baton.py", cmd, *rest)
    if cmd in ("go", "takeover", "doctor"):
        return {"go": go, "takeover": takeover, "doctor": doctor}[cmd]()
    print(__doc__)
    return 0 if cmd in ("-h", "--help", "help") else 2


if __name__ == "__main__":
    try:
        sys.exit(main())
    except RuntimeError as e:
        sys.exit(f"ship: {e}")
