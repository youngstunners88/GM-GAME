#!/usr/bin/env bash
# Turn Claude Code's experimental Code Mode on (or off with --off) in ~/.claude/settings.json.
# Run on your own computer. Code Mode works only in a terminal session, never in cloud,
# Desktop or VS Code sessions, and Claude Code ignores this variable in project settings.
set -euo pipefail
value=1
[ "${1:-}" = "--off" ] && value=0

command -v claude >/dev/null || { echo "claude is not installed"; exit 1; }
have=$(claude --version | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
if [ "$(printf '%s\n2.1.323\n' "$have" | sort -V | head -1)" != "2.1.323" ]; then
    echo "Claude Code $have is too old, Code Mode needs 2.1.323. Run: claude update"
    exit 1
fi

python3 - "$value" <<'PY'
import json, shutil, sys
from pathlib import Path

path = Path.home() / ".claude/settings.json"
path.parent.mkdir(parents=True, exist_ok=True)
data = {}
if path.exists():
    shutil.copy2(path, path.with_name("settings.json.before-code-mode"))
    data = json.loads(path.read_text() or "{}")
data.setdefault("env", {})["CLAUDE_CODE_EXPERIMENTAL_CODE_MODE"] = sys.argv[1]
path.write_text(json.dumps(data, indent=2) + "\n")
print(f"{path}: CLAUDE_CODE_EXPERIMENTAL_CODE_MODE={sys.argv[1]}")
PY

[ "$value" = 1 ] && echo "Now run 'claude' in the repository, choose 'Yes, turn on Code Mode', and look for 'Code Mode (experimental) is on'."
exit 0
