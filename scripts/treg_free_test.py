#!/usr/bin/env python3
"""Offline checks: free suffix is forced, expired and missing keys are refused."""
import base64
import json

from treg_free import expiry, free_id, key_problem, page_text, read_options


def key(claims):
    return base64.urlsafe_b64encode(json.dumps(claims).encode()).decode().rstrip("=") + ".sig"


assert free_id("treg.web.search") == "treg.web.search:free"
assert free_id("treg.web.search:pro") == "treg.web.search:free"
for bad in ("a/b", "x?y=1", ""):
    try:
        free_id(bad)
        raise AssertionError("accepted " + bad)
    except ValueError:
        pass
assert key_problem("")
assert "expired" in key_problem(key({"exp": 1000}), now=2000)
assert not key_problem(key({"exp": 3000}), now=2000)
assert not key_problem("opaque-token-without-claims")
assert expiry("opaque") is None
reply = json.dumps({"output": {"pages": [{"final_url": "u", "markdown": "abcdefghij", "ladder": ["x"]}]}, "raw": "noise"})
assert page_text(reply, cap=4) == "u [0-4 of 10 chars, next: --from 4]\nabcd"
assert page_text(reply, start=8, cap=4) == "u [8-10 of 10 chars]\nij"
assert page_text(reply, cap=0).endswith("abcdefghij")
blank = json.dumps({"output": {"pages": [{"final_url": "", "markdown": "a"}]}})
assert page_text(blank, url="asked").startswith("asked [")
assert "no text" in page_text(json.dumps({"output": {"pages": [{"final_url": "u"}]}}))
assert page_text("<html>", cap=3) == "unknown reply shape:\n<ht"
assert read_options([]) == (0, 8000)
assert read_options(["--max", "0", "--from", "5"]) == (5, 0)
for bad in (["--max"], ["--max", "x"], ["--all", "1"]):
    try:
        read_options(bad)
        raise AssertionError("accepted " + str(bad))
    except ValueError:
        pass
print("treg_free: ok")
