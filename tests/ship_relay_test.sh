#!/usr/bin/env bash
# One account hits its usage limit, the other is woken and finishes the build. Throwaway remote, no Claude needed.
set -uo pipefail
ROOT=$(git rev-parse --show-toplevel)
T=$(mktemp -d); trap 'rm -r "$T"' EXIT
export GIT_CONFIG_GLOBAL="$T/gitconfig" PYTHONDONTWRITEBYTECODE=1
unset CLAUDE_CODE_SESSION_ID CLAUDE_CODE_ACCOUNT_UUID CLAUDE_PROJECT_DIR SHIP_ACCOUNT SHIP_SESSION
git config --global user.name t; git config --global user.email t@example.invalid; git config --global init.defaultBranch master
git init -q --bare "$T/origin.git"; git init -q "$T/seed"
mkdir -p "$T/seed/scripts" "$T/seed/.claude/hooks" "$T/seed/src"; echo base > "$T/seed/src/base.txt"
cp "$ROOT"/scripts/ship*.py "$T/seed/scripts/"; cp "$ROOT/.claude/hooks/ship-baton.sh" "$T/seed/.claude/hooks/"
git -C "$T/seed" add -A; git -C "$T/seed" commit -qm seed; git -C "$T/seed" push -q "$T/origin.git" master
for w in a b; do git clone -q "$T/origin.git" "$T/$w"; done
as() { local w=$1; shift; (cd "$T/$w" && SHIP_ACCOUNT="acct-$w" SHIP_SESSION="session-$w" "$@"); }
ship() { local w=$1; shift; as "$w" python3 scripts/ship.py "$@" 2>&1; }
hook() { # account mode message
  python3 -c 'import json,sys; print(json.dumps(dict(session_id=sys.argv[1],hook_event_name="PostToolUse",error="rate_limit",last_assistant_message=sys.argv[2])))' "session-$1" "${3:-}" \
    | as "$1" env -u SHIP_SESSION CLAUDE_PROJECT_DIR="$T/$1" bash .claude/hooks/ship-baton.sh "$2"; }
state() { git -C "$T/origin.git" show claude/ship-baton:BATON.json | python3 -c "import json,sys; d=json.load(sys.stdin); print($1)"; }
tips() { git -C "$T/origin.git" for-each-ref --format='%(refname:short)' "refs/heads/claude/relay-$1-*"; }
N=0; BAD=0; out=
ok() { N=$((N+1)); if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; echo "$out" | sed 's/^/       /'; BAD=$((BAD+1)); fi; }

out=$(as a python3 - <<'PY'
import datetime as dt, importlib.util
s = importlib.util.spec_from_file_location("r", "scripts/ship-relay.py"); r = importlib.util.module_from_spec(s); s.loader.exec_module(r)
now = dt.datetime(2026, 12, 23, 9, 0, tzinfo=dt.timezone.utc)
want = {"You've hit your session limit · resets 3:45pm": (23, 15, 45), "hit your session limit · resets 8am": (24, 8, 0),
        "You've hit your weekly limit · resets Mon 12:00am": (28, 0, 0), "You've hit your weekly limit · resets Dec 25, 10am (UTC)": (25, 10, 0),
        "You've hit your session limit · resets 7pm (Asia/Seoul)": (23, 10, 0), "You've hit your session limit": (23, 14, 0)}
for text, (d, h, m) in want.items():
    got = dt.datetime.fromtimestamp(r.reset_time(text, now), dt.timezone.utc)
    assert (got.day, got.hour, got.minute) == (d, h, m), (text, got)
assert r.limit_kind("API Error: Server is temporarily limiting requests (not your usage limit)") is None
assert r.limit_kind("You've hit your Opus limit · resets 3pm") == "model" and r.limit_kind("You've hit your weekly limit") == "account"
print("times ok")
PY
)
ok "reads every reset wording, and a server slowdown is no limit" '[ "$out" = "times ok" ]'

ship a setup trig_a >/dev/null; ship b setup trig_b >/dev/null
ok "a branch may be called relay-something" "as a git checkout -q -b claude/relay-race && ship a job \"Task: a branch name that starts like the reserved ones, nothing more.\" >/dev/null && ship a done"
as a git checkout -q -b claude/bar
out=$(ship a job "Task: rebuild the saloon bar counter. Done: the drink test passes and STATUS.md has a line.")
ok "a build is noted" '[ "$(state "d[\"jobs\"][\"claude/bar\"][\"state\"]")" = working ]'
ok "a brief with a key in it is refused" '! ship a job "Task: use this key sk-abcdefghijklmnopqrstuvwxyz to build it" >/dev/null'
echo pushed > "$T/a/src/pushed.txt"; as a git add -A; as a git commit -qm "bar part one"; as a git push -q origin claude/bar
echo local > "$T/a/src/local.txt"; as a git add -A; as a git commit -qm "bar part two"
echo edit > "$T/a/src/edit.txt"; echo "private=1" > "$T/a/.env.local"
hook a limit "API Error: Server is temporarily limiting requests (not your usage limit)"
ok "a server slowdown pauses nothing" '[ "$(state "d[\"jobs\"][\"claude/bar\"][\"state\"]")" = working ]'
hook a limit "You've hit your session limit · resets 11:59pm"
SAVED=$(tips save)
ok "the limit is recorded and the build is paused" '[ "$(state "d[\"jobs\"][\"claude/bar\"][\"state\"]")" = paused ] && ship b jobs | grep -q "acct-a LIMITED until"'
ok "commits and edits that were only on that machine are saved" '[ "$(git -C "$T/origin.git" show "$SAVED:src/local.txt")$(git -C "$T/origin.git" show "$SAVED:src/edit.txt")" = localedit ]'
ok "but no .env file" '! git -C "$T/origin.git" ls-tree -r --name-only "$SAVED" | grep -q "\.env"'
ok "the session's own files are untouched" '[ "$(cat "$T/a/src/edit.txt")" = edit ] && as a git status --porcelain | grep -q "?? src/edit.txt"'
ok "the other account is woken, the limited one is not" '[ "$(tips wake)" = claude/relay-wake-acct-b ]'
W=$(git -C "$T/origin.git" rev-parse claude/relay-wake-acct-b); out=$(ship b go; as b python3 scripts/ship-relay.py dispatch)
ok "one offer at a time" '[ "$(git -C "$T/origin.git" rev-parse claude/relay-wake-acct-b)" = "$W" ] && grep -q "PAUSED BY A USAGE LIMIT: claude/bar" <<<"$out"'
out=$(ship b claim)
ok "the other account gets the brief and the saved work" 'grep -q "rebuild the saloon bar counter" <<<"$out" && grep -q "merge origin/$SAVED" <<<"$out"'
as b bash -c "git fetch -q && git switch -q -C claude/bar origin/claude/bar && git merge -q origin/$SAVED"
ok "its commands work" '[ "$(cat "$T/b/src/pushed.txt" "$T/b/src/local.txt" "$T/b/src/edit.txt" | tr -d "\n")" = pushedlocaledit ]'
ok "nobody can claim it twice" 'ship b claim | grep -q "NOTHING PAUSED"'
out=$(hook a back)
ok "the first session is told to stop when it returns" 'python3 -c "import json,sys; assert \"Stop editing\" in json.loads(sys.argv[1])[\"hookSpecificOutput\"][\"additionalContext\"]" "$out"'
ok "and only once" '[ -z "$(hook a back)" ]'
ok "marking it ready closes the build" 'ship b ready >/dev/null && [ "$(state "\"claude/bar\" in d[\"jobs\"]")" = False ]'

as a git checkout -q -B claude/roof origin/master; echo roof > "$T/a/src/roof.txt"; as a git add src/roof.txt; as a git commit -qm "roof work"
ship b usage 90 --resets "$(date -u -d '+2 hours' +%Y-%m-%dT%H:%M:%SZ)" >/dev/null
hook a limit "You've hit your session limit · resets 11:59pm"
ok "an account at 90% gets no new build" '[ "$(state "d[\"jobs\"][\"claude/roof\"].get(\"offered\")")" = None ]'
ok "a build without a brief is described by its commits" 'state "d[\"jobs\"][\"claude/roof\"][\"brief\"]" | grep -q "roof work"'
hook a back >/dev/null
ok "a session that returns first simply continues" '[ "$(state "d[\"jobs\"][\"claude/roof\"][\"state\"]")" = working ]'
as b git checkout -q -B claude/idle origin/master
hook b limit "You've hit your session limit · resets 11:59pm"
ok "a session without unfinished work leaves nothing to take over" '[ "$(state "\"claude/idle\" in d[\"jobs\"]")" = False ]'

T2=$(date -u -d '+2 hours' +%Y-%m-%dT%H:%M:%SZ)
ship b usage 10 >/dev/null
as a git checkout -q -B claude/barn origin/master; echo barn > "$T/a/src/barn.txt"; as a git add src/barn.txt; as a git commit -qm "barn work"; as a git push -q origin claude/barn
out=$(ship a shift 93 --resets "$T2")
ok "a shift names the branch nobody could finish, and who has room" 'grep -q "NO BRIEF claude/barn" <<<"$out" && grep -q "acct-b: has room" <<<"$out"'
echo more > "$T/a/src/barn2.txt"
out=$(ship a handover "Task: finish the barn. Context: walls stand, roof is missing. Done: the barn test passes.")
ok "a planned handover pauses the build and wakes the other account" 'grep -q "offered claude/barn to acct-b" <<<"$out" && [ "$(state "d[\"jobs\"][\"claude/barn\"][\"state\"]")" = paused ]'
out=$(ship b claim claude/barn)
ok "the other account gets that brief and the unpushed edit" 'grep -q "roof is missing" <<<"$out" && git -C "$T/origin.git" show "$(grep -o "claude/relay-save-claude-barn[-0-9]*" <<<"$out" | head -1):src/barn2.txt" | grep -q more'
echo "$((N-BAD))/$N passed"; [ "$BAD" = 0 ]
