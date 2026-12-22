#!/bin/bash
# Claude Code hook for the merge-train baton: `limit` on a rate-limit stop, `beat` after tool use.
# Does nothing in a session that never took the baton.
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
SID=$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("session_id",""))' 2>/dev/null)
export SHIP_SESSION="${CLAUDE_CODE_SESSION_ID:-$SID}"
MARK="$(git rev-parse --git-dir 2>/dev/null)/ship-baton-$SHIP_SESSION"
[ -n "$SHIP_SESSION" ] && [ -f "$MARK" ] || exit 0
case "$1" in
  limit) timeout 110 python3 scripts/ship-baton.py limited >/dev/null 2>&1 ;;
  beat)
    [ -n "$(find "$MARK" -mmin +8 2>/dev/null)" ] || exit 0
    touch "$MARK"
    timeout 25 python3 scripts/ship-baton.py beat >/dev/null 2>&1 ;;
esac
exit 0
