#!/usr/bin/env bash
# Episode 2 must open while ep2_extras.pck is still downloading.   tools/ep2_extras/early_start_check.sh [index.pck] [room ...]
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"
G=$(realpath "$(command -v "${GODOT_BIN:-.godot-cache/Godot_v4.3-stable_linux.x86_64}")")
HERE=$PWD
PACK=$(realpath "${1:-web/game/index.pck}"); shift || true
[ -f "$PACK" ] || { echo "EARLY_START: no pack at $PACK"; exit 1; }
LOG=$(mktemp); DIR=$(mktemp -d)
(cd "$DIR" && XDG_DATA_HOME="$DIR" timeout 150 "$G" --headless --fixed-fps 60 --main-pack "$PACK" --script "$HERE/tools/ep2_extras/early_start_check.gd" -- "$@") > "$LOG" 2>&1
rc=$?
grep -E '^\[(PASS|FAIL)\]|^EARLY_ROOM' "$LOG"
missing=$(grep -E 'No loader found|Failed loading resource|Cannot open file|Parse Error|SCRIPT ERROR' "$LOG" | sort | uniq -c)
if [ $rc -eq 0 ] && [ -z "$missing" ] && grep -q '^EARLY_START: DONE' "$LOG" && ! grep -q '^\[FAIL\]' "$LOG"; then
  echo "EARLY_START: ALL PASS"; exit 0
fi
echo "$missing"
echo "EARLY_START: FAILED (exit $rc). A file under src/episode2/extras/ is used before the streamed pack has arrived:"
echo "ship it in the main pack, or ask for it only when Ep2Extras.has(path). Skill: ep2-freeze-prevention."
tail -5 "$LOG"
exit 1
