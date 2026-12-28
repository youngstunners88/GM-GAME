# Proven speedups

Written by `python3 scripts/perf.py report` from `benchmarks/`. Do not edit; on a merge conflict run it again.
Seconds are from the machine named in each benchmark file, not from the player's browser.

| Name | Before | After | Gain | Command |
|---|---|---|---|---|
| security-sentinel | 16.1705 s | 7.4704 s | 2.2x faster | `bash scripts/security-sentinel.sh --fail-on=high` |
