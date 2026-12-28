#!/usr/bin/env python3
"""Offline checks: free suffix is forced, expired and missing keys are refused."""
import base64
import json

from treg_free import expiry, free_id, key_problem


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
print("treg_free: ok")
