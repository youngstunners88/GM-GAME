#!/bin/bash
# Claude Code hook for shipping: `limit` on a usage-limit stop, `back` when that session runs again, `beat` after tool use.
# `beat` does nothing in a session that never took the baton; `back` does nothing in one that was never limited.
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
IN=$(cat)
SID=$(grep -oE '"session_id" *: *"[^"]+"' <<<"$IN" | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
export SHIP_SESSION="${CLAUDE_CODE_SESSION_ID:-$SID}"
[ -n "$SHIP_SESSION" ] || exit 0
DIR=$(git rev-parse --absolute-git-dir 2>/dev/null)
MARK="$DIR/ship-baton-$SHIP_SESSION"
case "$1" in
  limit) timeout 280 python3 scripts/ship-relay.py limited <<<"$IN" >"$DIR/ship-relay.log" 2>&1 ;;
  back) [ -f "$DIR/ship-paused-$SHIP_SESSION" ] && timeout 25 python3 scripts/ship-relay.py back <<<"$IN" 2>/dev/null ;;
esac
[ -f "$MARK" ] || exit 0
case "$1" in
  limit) timeout 110 python3 scripts/ship-baton.py limited >/dev/null 2>&1 ;;
  beat)
    [ -n "$(find "$MARK" -mmin +8 2>/dev/null)" ] || exit 0
    touch "$MARK"
    timeout 25 python3 scripts/ship-baton.py beat >/dev/null 2>&1 ;;
esac
exit 0
