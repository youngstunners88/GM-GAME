#!/usr/bin/env bash
# Run a noisy command and print only verdict lines, the tail and the log path.
# Usage: bash scripts/quiet.sh <command> [args...]
log=$(mktemp "${TMPDIR:-/tmp}/quiet.XXXXXX.log")
"$@" >"$log" 2>&1
code=$?
grep -aE 'FAIL|ALL PASS|SCRIPT ERROR|Parse Error|BLOCKER|Traceback' "$log" | cut -c1-200 | head -40
echo "--- tail"
grep -av "meta' values" "$log" | tail -n 8 | cut -c1-200
echo "exit $code, $(wc -l <"$log") lines in $log"
exit $code
