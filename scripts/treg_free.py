#!/usr/bin/env python3
"""Call Treg's free-tier tools. Every call carries ':free', so it cannot bill.

  treg_free.py check                       is there a usable key?
  treg_free.py search "godot 4.3 web audio crackle"
  treg_free.py read https://docs.godotengine.org/... [--max 8000] [--from 0]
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
READ_CAP = 8000
ITEM_CAP = 10
TEXT_CAP = 300
NOISE = re.compile(r"^(raw|_treg)$|avatar|thumb|cover|image|music|audio", re.I)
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


def page_text(reply, start=0, cap=READ_CAP, url=""):
    """A read reply cut down to the page's own text. cap 0 means no limit."""
    try:
        pages = json.loads(reply)["output"]["pages"]
        parts = []
        for page in pages:
            text = page.get("markdown") or ""
            if not text:
                parts.append(f"{page.get('final_url') or url}: no text came back")
                continue
            end = min(len(text), start + cap) if cap else len(text)
            more = f", next: --from {end}" if end < len(text) else ""
            parts.append(f"{page.get('final_url') or url} [{start}-{end} of {len(text)} chars{more}]\n{text[start:end]}")
        return "\n\n".join(parts) or "no page came back"
    except (ValueError, KeyError, TypeError, AttributeError):
        return "unknown reply shape:\n" + reply[:cap or None]


def slim(value):
    """Drop picture and bookkeeping fields, shorten long text and long lists."""
    if isinstance(value, dict):
        return {k: slim(v) for k, v in value.items() if not NOISE.search(k) and v not in (None, "", [], {})}
    if isinstance(value, list):
        return [slim(v) for v in value[:ITEM_CAP]]
    if isinstance(value, str) and len(value) > TEXT_CAP and not value.startswith("http"):
        return value[:TEXT_CAP] + "..."
    return value


def compact(reply):
    try:
        return json.dumps(slim(json.loads(reply)), ensure_ascii=False)
    except ValueError:
        return reply[:READ_CAP]


def read_options(args):
    opts = {"--from": 0, "--max": READ_CAP}
    if len(args) % 2:
        raise ValueError("an option needs a number")
    for name, value in zip(args[::2], args[1::2]):
        if name not in opts or not value.isdigit():
            raise ValueError("bad option: " + name)
        opts[name] = int(value)
    return opts["--from"], opts["--max"]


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
        print(compact(call("treg.web.search", {"q": argv[1]})))
    elif len(argv) >= 2 and argv[0] == "read":
        start, cap = read_options(argv[2:])
        print(page_text(call("treg.web.extract", {"url": argv[1]}), start, cap, argv[1]))
    elif len(argv) == 3 and argv[0] == "call":
        print(compact(call(argv[1], json.loads(argv[2]))))
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
