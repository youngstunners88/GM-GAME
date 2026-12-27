#!/usr/bin/env bash
# Two accounts, one throwaway remote: handover both ways, races, expiry, rescue and the rate-limit hook.
set -uo pipefail
ROOT=$(git rev-parse --show-toplevel)
T=$(mktemp -d); trap 'rm -r "$T"' EXIT
export GIT_CONFIG_GLOBAL="$T/gitconfig" SHIP_BATON_POLL=1
unset CLAUDE_CODE_SESSION_ID CLAUDE_CODE_ACCOUNT_UUID CLAUDE_PROJECT_DIR SHIP_ACCOUNT SHIP_SESSION
git config --global user.name t; git config --global user.email t@example.invalid; git config --global init.defaultBranch master
git init -q --bare "$T/origin.git"; git init -q "$T/seed"
mkdir -p "$T/seed/scripts" "$T/seed/.claude/hooks"
cp "$ROOT"/scripts/{ship,ship-baton,ship-train,ship-relay}.py "$T/seed/scripts/"; cp "$ROOT/.claude/hooks/ship-baton.sh" "$T/seed/.claude/hooks/"
git -C "$T/seed" add -A; git -C "$T/seed" commit -qm seed; git -C "$T/seed" push -q "$T/origin.git" master
git clone -q "$T/origin.git" "$T/a"; git clone -q "$T/origin.git" "$T/b"
as() { local w=$1; shift; (cd "$T/$w" && SHIP_ACCOUNT="acct-$w" SHIP_SESSION="session-$w" "$@"); }
baton() { local w=$1; shift; as "$w" python3 scripts/ship-baton.py "$@"; }
field() { baton a status --json | python3 -c "import json,sys; print(json.load(sys.stdin).get('$1'))"; }
expire() { as a python3 - <<'PY'
import importlib.util
s = importlib.util.spec_from_file_location("b", "scripts/ship-baton.py"); b = importlib.util.module_from_spec(s); s.loader.exec_module(b)
tip, rec = b.read(); rec["lease_until"] = 1; assert b.write(tip, rec, "expire")
PY
}
N=0; BAD=0
ok() { N=$((N+1)); if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; BAD=$((BAD+1)); fi; }

baton a take --train claude/t1 --note "gate it" >/dev/null
ok "A takes a new baton" '[ "$(field holder)" = acct-a ]'
ok "B is refused while A is alive" '! baton b take >/dev/null 2>&1 && [ "$(field holder)" = acct-a ]'
ok "B's beat reports LOST" '! baton b beat >/dev/null 2>&1'
(cd "$T/a" && echo work > w.txt && git add w.txt && git commit -qm "unpushed work")
baton b wait --max 1 > "$T/wait.log" 2>&1 & W=$!
sleep 2
echo '{"session_id":"session-a","error":"rate_limit"}' | as a env -u SHIP_SESSION CLAUDE_PROJECT_DIR="$T/a" bash .claude/hooks/ship-baton.sh limit
ok "the rate-limit hook frees the baton" '[ "$(field state)" = limited ]'
ok "standby B wakes" 'wait $W && grep -q "free to take" "$T/wait.log"'
baton b take >/dev/null
ok "B takes over and keeps the train" '[ "$(field holder)" = acct-b ] && [ "$(field train)" = claude/t1 ]'
baton b rescue "$T/r" >/dev/null
ok "B recovers A's unpushed commit" 'as b git am -q "$T/r/unpushed.patch" && [ "$(cat "$T/b/w.txt")" = work ]'
ok "A learns it lost the baton" '! baton a beat >/dev/null 2>&1'
echo '{"session_id":"session-a"}' | as a env CLAUDE_PROJECT_DIR="$T/a" bash .claude/hooks/ship-baton.sh limit
ok "A's late hook cannot free B's baton" '[ "$(field holder)" = acct-b ] && [ "$(field state)" = held ]'
baton b pass --note "back to A" >/dev/null; baton a take >/dev/null
ok "A takes it back" '[ "$(field holder)" = acct-a ] && [ "$(field note)" = "back to A" ]'
expire
ok "a silent holder expires and B can take" 'baton b take >/dev/null && [ "$(field holder)" = acct-b ]'
baton b beat --wait 90 >/dev/null
ok "a declared wait outlasts the normal lease" '[ "$(field lease_until | python3 -c "import time; print(int(float(input())-time.time() > 5000))")" = 1 ]'
(cd "$T/b" && printf 'api_key = "%s"\n' abcdefghij0123456789 > k.txt && git add k.txt && git commit -qm "holds a key")
baton b pass >/dev/null
ok "a patch with a credential is not published" '[ "$(field patch)" = False ] && ! git -C "$T/origin.git" cat-file -e claude/ship-baton:unpushed.patch 2>/dev/null'
baton a take > "$T/ra" 2>&1 & X=$!; baton b take > "$T/rb" 2>&1 & Y=$!
wait $X; x=$?; wait $Y; y=$?
ok "two simultaneous takes leave one winner" '[ $((x == 0)) -ne $((y == 0)) ]'
ship() { local w=$1; shift; as "$w" python3 scripts/ship.py "$@"; }
[ "$(field holder)" = acct-a ] && { S=a; O=b; } || { S=b; O=a; }
ok "go names each session's role" 'ship $S go | grep -q "YOU ARE THE SHIPPER" && ship $O go | grep -q "You are a builder"'
ship $S tell "watch the lake branch" >/dev/null
first=$(ship $O go); second=$(ship $O go)  # read to the end: a closed pipe would stop `go` before it marks the message read
ok "the other side gets a message once" 'grep -q "watch the lake branch" <<<"$first" && ! grep -q "watch the lake branch" <<<"$second"'
ship $S tell "older note" >/dev/null; ship $S tell "newer note" >/dev/null
ok "the newest message comes first" '[ "$(baton $O status | grep -oE "(older|newer) note" | sed -n 1p)" = "newer note" ]'
ok "a credential in a message is refused" '! ship $S tell "ghp_abcdefghijklmnopqrstuvwxyz" >/dev/null 2>&1'
ship $O takeover > "$T/swap.log" 2>&1 & W=$!
for _ in $(seq 40); do [ "$(field wanted)" != None ] && break; sleep 0.25; done
ok "a live shipper keeps the job until its next step" '[ "$(field holder)" = acct-$S ]'
as $S python3 scripts/ship-train.py tick > "$T/step.log" 2>&1
ok "its next step hands over" 'grep -q "HANDED OVER to acct-$O" "$T/step.log"'
ok "and the asker becomes the shipper" 'wait $W && grep -q "The job is yours" "$T/swap.log" && [ "$(field holder)" = acct-$O ] && [ "$(field wanted)" = None ]'
as $S python3 - <<'PY'
import importlib.util
s = importlib.util.spec_from_file_location("b", "scripts/ship-baton.py"); b = importlib.util.module_from_spec(s); s.loader.exec_module(b)
run = lambda i, result, failed, slow: {"id": i, "at": i, "branch": "x", "result": result, "min": 12, "failed": failed, "slow": slow}
b.update(lambda r: r.update(runs=[run(1, "success", [], ["town", 390]), run(2, "failure", ["stall"], ["town", 400]), run(3, "failure", ["stall", "lake"], ["town", 380])]), "measured")
PY
first=$(ship $O go)
ok "go names the slowest and the most often failing check" 'grep -q "checks: last 3 checks: 2 failed, 12 min typical. Slowest: town (400s). Fails most: stall x2, lake x1" <<<"$first"'
ok "the state page is written for people" 'git -C "$T/origin.git" show claude/ship-baton:STATE.md | grep -q "holder: acct-$O"'
ok "the log tells the story" 'ship a log | grep -q "hands over to acct-$O"'
mv "$T/origin.git" "$T/gone.git"
ok "an unreachable remote is an error, never a free baton" '! baton a take >/dev/null 2>&1'
mv "$T/gone.git" "$T/origin.git"
ok "master was never touched" '[ "$(git -C "$T/origin.git" rev-parse master)" = "$(git -C "$T/seed" rev-parse HEAD)" ]'
echo "$((N-BAD))/$N passed"; [ "$BAD" = 0 ]
