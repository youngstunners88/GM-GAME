#!/usr/bin/env python3
"""Call Treg's free-tier tools. Every call carries ':free', so it cannot bill.

  treg_free.py check                       is there a usable key?
  treg_free.py search "godot 4.3 web audio crackle"
  treg_free.py read https://docs.godotengine.org/...
  treg_free.py call treg.reddit.search.posts '{"q": "..."}'
"""
import base64
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

BASE = "https://treg.to/call/"
KEY_NAMES = ("TREG_API_KEY", "TREG_TOKEN", "TREQ_API_KEY")


def find_key():
    for name in KEY_NAMES:
        if os.environ.get(name):
            return name, os.environ[name].strip()
    return "", ""


def expiry(key):
    """Unix expiry written inside a signed Treg key, or None."""
    try:
        head = key.split(".", 1)[0]
        return json.loads(base64.urlsafe_b64decode(head + "=" * (-len(head) % 4))).get("exp")
    except Exception:
        return None


def key_problem(key, now=None):
    if not key:
        return "no key: set TREG_API_KEY (free at https://treg.to/free)"
    end = expiry(key)
    if end and end < (now or time.time()):
        day = time.strftime("%Y-%m-%d", time.gmtime(end))
        return f"the key expired on {day} (UTC): get a new one at https://treg.to and set TREG_API_KEY"
    return ""


def free_id(tool):
    base = tool.split(":", 1)[0]
    if not re.fullmatch(r"[A-Za-z0-9._-]+", base):
        raise ValueError("bad tool id: " + tool)
    return base + ":free"


def call(tool, body):
    name, key = find_key()
    problem = key_problem(key)
    if problem:
        sys.exit(problem)
    if key in json.dumps(body):
        sys.exit("refused: the request body holds the key")
    req = urllib.request.Request(
        BASE + free_id(tool), data=json.dumps(body).encode(), method="POST",
        headers={"Content-Type": "application/json", "User-Agent": "treg-free/1"})
    req.add_unredirected_header("X-Treg-Token", key)
    try:
        with urllib.request.urlopen(req, timeout=90) as res:
            return res.read().decode(errors="replace")
    except urllib.error.HTTPError as err:
        text = err.read().decode(errors="replace")[:600].replace(key, "<key>")
        sys.exit(f"HTTP {err.code} (no paid fallback): {text}")
    except urllib.error.URLError as err:
        sys.exit(f"treg.to unreachable: {err.reason}")


def main(argv):
    if argv == ["check"]:
        name, key = find_key()
        print(key_problem(key) or f"{name}: present, not expired (not yet proven by a call)")
        return 1 if key_problem(key) else 0
    if len(argv) == 2 and argv[0] == "search":
        print(call("treg.web.search", {"q": argv[1]}))
    elif len(argv) == 2 and argv[0] == "read":
        print(call("treg.web.extract", {"url": argv[1]}))
    elif len(argv) == 3 and argv[0] == "call":
        print(call(argv[1], json.loads(argv[2])))
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
