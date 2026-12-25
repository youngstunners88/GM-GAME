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
# Builds that stay `working` because their session was cut off and no hook ran.
ship a usage 10 >/dev/null; ship b usage 10 >/dev/null
edit() { as a python3 - "$1" <<'PY'
import importlib.util, sys, time
s = importlib.util.spec_from_file_location("b", "scripts/ship-baton.py"); b = importlib.util.module_from_spec(s); s.loader.exec_module(b)
def change(d):
    now, old, acc = time.time(), time.time() - 3 * 3600, d["accounts"]
    exec(sys.argv[1])
b.update(change, "test state")
PY
}
OLD="$(date -u -d '-3 hours' +%Y-%m-%dT%H:%M:%SZ)"
work() { # branch, commit date: a build of account a with one pushed commit, noted three hours ago
  as a git fetch -q; as a git checkout -q -f -B "claude/$1" origin/master; echo "$1" > "$T/a/src/$1.txt"; as a git add "src/$1.txt"
  GIT_COMMITTER_DATE="$2" as a git commit -qm "$1 work"; as a git push -q origin "claude/$1"
  ship a job "Task: build the $1. Done: the $1 test passes and STATUS.md has a line." >/dev/null
  edit "d['jobs']['claude/$1']['at'] = old"; }
land() { # branch: merge it into master the way a train does
  as b bash -c "git fetch -q && git checkout -q -f -B landing origin/master && git merge -q --no-ff -m 'train: board $1' origin/claude/$1 && git push -q origin landing:master"; }
job() { state "(d['jobs'].get('claude/$1') or {}).get('$2')"; }
sweep() { as b env SHIP_SESSION=github-robot SHIP_ACCOUNT=github-robot python3 scripts/ship-relay.py dispatch 2>&1; }
LIMIT="acc['acct-a'].update(until=now + 7200, since=old, seen=now)"
rm -f "$T/a/src/barn2.txt" "$T/a/src/edit.txt" "$T/a/.env.local"

work well "$OLD"; W=$(tips wake; git -C "$T/origin.git" rev-parse claude/relay-wake-acct-b); out=$(sweep)
ok "an account that is not limited keeps its quiet build" '[ "$(job well state)" = working ] && [ "$(tips wake; git -C "$T/origin.git" rev-parse claude/relay-wake-acct-b)" = "$W" ]'
edit "acc['acct-a'].update(until=now + 7200, since=now)"; out=$(sweep)
ok "a limit that has just begun leaves time to finish the turn" '[ "$(job well state)" = working ]'
edit "acc['acct-a'].update(until=now - 60, since=old)"; out=$(sweep)
ok "a limit that has reset takes nothing" '[ "$(job well state)" = working ]'
edit "$LIMIT"; edit "acc['acct-b']['until'] = now + 7200; d['jobs'].pop('claude/roof', None)"; out=$(sweep)
ok "with no account free the quiet build waits as paused" '[ "$(job well state) $(job well offered)" = "paused None" ]'
edit "acc['acct-b'].pop('until')"; out=$(sweep)
ok "a quiet build of a limited account is offered" 'grep -q "offered claude/well to acct-b" <<<"$out" && [ "$(git -C "$T/origin.git" rev-parse claude/relay-wake-acct-b)" != "${W##*$'"'\n'"'}" ]'
out=$(sweep)
ok "and only once" 'grep -q "nothing to offer" <<<"$out"'
out=$(ship b claim claude/well)
ok "claim gives its brief and says that unpushed edits may be missing" 'grep -q "build the well" <<<"$out" && grep -q "NOT here" <<<"$out" && [ "$(job well holder) $(job well warn)" = "acct-b None" ]'
ok "a check that is not due stays silent" '[ -z "$(hook a back)" ]'
touch -d '30 minutes ago' "$T/a/.git/ship-building-session-a"; out=$(hook a back)
ok "the returning session is told to stop although no hook had paused it" 'grep -q "claude/well: acct-b is finishing it now. Stop editing" <<<"$out"'
touch -d '30 minutes ago' "$T"/a/.git/ship-building-session-a 2>/dev/null
ok "and it is told once" '[ -z "$(hook a back)" ]'

work moving "$(date -u +%Y-%m-%dT%H:%M:%SZ)"; edit "$LIMIT"; out=$(sweep)
ok "a build with a recent commit is not taken" '[ "$(job moving state)" = working ]'
work busy "$OLD"; edit "$LIMIT"; touch -d '30 minutes ago' "$T/a/.git/ship-building-session-a"; hook a back; out=$(sweep)
ok "nor one whose session still uses its tools" '[ "$(job busy state)" = working ]'
work robot "$OLD"
echo x > "$T/a/src/export.txt"; as a git add src/export.txt; as a git commit -qm "build: export Godot 4.3 game to web (automated CI)"; as a git push -q origin claude/robot
edit "$LIMIT"; out=$(sweep)
ok "a commit by the CI robot is no sign of life" '[ "$(job robot state)" = paused ]'
work open "$OLD"; edit "$LIMIT"; out=$(ship b claim claude/open)
ok "claim takes a quiet build that was not offered yet" 'grep -q "YOU NOW OWN claude/open" <<<"$out" && [ "$(job open holder)" = acct-b ]'

for m in ready hold; do
  work "$m" "$OLD"; GIT_COMMITTER_DATE="$OLD" as a git commit -q --allow-empty -m "ship: $m claude/$m"; as a git push -q origin "claude/$m"
done
work stale "$OLD"; GIT_COMMITTER_DATE="$OLD" as a git commit -q --allow-empty -m "ship: ready claude/stale"
echo y >> "$T/a/src/stale.txt"; GIT_COMMITTER_DATE="$OLD" as a git commit -qam "more"; as a git push -q origin claude/stale
work shipped "$OLD"; land shipped
work removed "$OLD"; as a git commit -q --allow-empty -m "ship: ready claude/removed"; as a git push -q origin claude/removed; land removed; as a git push -q origin :claude/removed
work again "$OLD"; land again; edit "d['jobs']['claude/again']['at'] = now"
as a git checkout -q -B claude/fresh origin/master; as a git push -q origin claude/fresh
ship a job "Task: build the fresh one. Nothing is pushed yet. Done: its test passes." >/dev/null; edit "d['jobs']['claude/fresh']['at'] = old"
edit "$LIMIT"; out=$(sweep)
ok "a build marked ready or on hold is left alone" '[ "$(job ready state) $(job hold state)" = "working working" ]'
ok "work after the ready mark is unfinished again" '[ "$(job stale state)" = paused ]'
ok "a landed build is cleared, not offered, also when its branch is gone" '[ "$(job shipped state) $(job removed state)" = "None None" ] && ! grep -Eq "shipped|removed" <<<"$out"'
ok "a branch pushed without work yet is not mistaken for a landed one" '[ "$(job fresh state)" = paused ]'
python3 - "$T/a" <<'PY' >"$T/again" 2>&1
import importlib.util, os, sys, time
os.chdir(sys.argv[1])
s = importlib.util.spec_from_file_location("r", "scripts/ship-relay.py"); r = importlib.util.module_from_spec(s); s.loader.exec_module(r)
t = r.load_train(); t.fetch(); tip = r.git("rev-parse", "origin/claude/again")
print(r.landed(t, "claude/again", tip, time.time() - 3600), r.landed(t, "claude/again", tip, time.time() + 60))
PY
out=$(cat "$T/again")
ok "a brief written after the landing is new work, not a landed build" '[ "$out" = "True False" ]'
echo "$((N-BAD))/$N passed"; [ "$BAD" = 0 ]
