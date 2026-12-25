#!/usr/bin/env bash
# Builders mark branches ready, a session and the overnight robot ship them. Throwaway remote, fake `gh`.
set -uo pipefail
ROOT=$(git rev-parse --show-toplevel)
T=$(mktemp -d); trap 'rm -r "$T"' EXIT
unset CLAUDE_CODE_SESSION_ID CLAUDE_CODE_ACCOUNT_UUID CLAUDE_PROJECT_DIR SHIP_ACCOUNT SHIP_SESSION GITHUB_REPOSITORY
export GIT_CONFIG_GLOBAL="$T/gitconfig" SHIP_RUN_POLLS=0 SHIP_GRACE_MIN=0 PYTHONDONTWRITEBYTECODE=1 T
git config --global user.name t; git config --global user.email t@example.invalid; git config --global init.defaultBranch master
mkdir -p "$T/bin" "$T/gh"
# Runs live in $T/gh/runs.json; `workflow run` queues one on the branch tip.
cat > "$T/bin/gh" <<'PY'
#!/usr/bin/env python3
import json, os, subprocess, sys
T = os.environ["T"]; path = f"{T}/gh/runs.json"; a = sys.argv[1:]
runs = json.load(open(path)) if os.path.exists(path) else []
opt = lambda n: a[a.index(n) + 1]
if a[:2] == ["run", "list"]:
    print(json.dumps([r for r in reversed(runs) if r["branch"] == opt("--branch")]))
elif a[:2] == ["workflow", "run"]:
    b = opt("--ref"); sha = subprocess.check_output(["git", "-C", f"{T}/origin.git", "rev-parse", b], text=True).strip()
    runs.append({"databaseId": len(runs) + 1, "branch": b, "headSha": sha, "status": "in_progress", "conclusion": "", "event": "workflow_dispatch"})
    json.dump(runs, open(path, "w"))
elif a[:2] == ["run", "view"]:
    run = next(r for r in runs if str(r["databaseId"]) == a[2])
    steps = [{"name": run["failed"], "conclusion": "failure"}] if run.get("failed") else [{"name": "Deploy to itch.io via butler", "conclusion": "success"}]
    print(json.dumps({"jobs": [{"steps": steps}]}))
elif a[:2] == ["run", "rerun"]:
    for r in runs:
        if str(r["databaseId"]) == a[2]: r.update(status="in_progress", conclusion="")
    json.dump(runs, open(path, "w"))
PY
chmod +x "$T/bin/gh"; export PATH="$T/bin:$PATH"
own() { # branch status conclusion: a check run of the branch itself
  B=$1 S=$2 C=${3:-} python3 -c "import json,os,subprocess as s; p=os.environ['T']+'/gh/runs.json'; r=json.load(open(p)); e=os.environ; h=s.check_output(['git','-C',e['T']+'/origin.git','rev-parse',e['B']],text=True).strip(); r.append(dict(databaseId=len(r)+1,branch=e['B'],headSha=h,status=e['S'],conclusion=e['C'],event='push')); json.dump(r,open(p,'w'))"; }
finish() { python3 -c "import json,os; p=os.environ['T']+'/gh/runs.json'; r=json.load(open(p)); r[-1].update(status='completed',conclusion='$1',failed='${2:-}'); json.dump(r,open(p,'w'))"; }
git init -q --bare "$T/origin.git"; git init -q "$T/seed"; cd "$T/seed"
mkdir -p scripts web/game src .github/workflows
cp "$ROOT"/scripts/ship-{baton,train}.py scripts/
echo 'log' > STATUS.md; echo v0 > web/game/index.html; seq 9 > src/shared.txt; echo w > .github/workflows/export-game.yml; mkdir assets; printf '{\n  "wind": {\n    "v": "0"\n  }\n}\n' > assets/town-audio-generated.json
git add -A; git commit -qm seed; git push -q "$T/origin.git" master
for w in a b night; do git clone -q "$T/origin.git" "$T/$w"; done
session() { (cd "$T/a" && SHIP_ACCOUNT=acct-a SHIP_SESSION=session-a python3 scripts/ship-train.py "$@" 2>&1); }
robot() { (cd "$T/night" && SHIP_ACCOUNT=github-robot SHIP_SESSION=github-robot python3 scripts/ship-train.py "$@" 2>&1); }
pass() { (cd "$T/a" && SHIP_ACCOUNT=acct-a SHIP_SESSION=session-a python3 scripts/ship-baton.py pass >/dev/null); }
build() { # branch file text
  (cd "$T/b" && git fetch -q && git checkout -q -B "$1" origin/master && mkdir -p "$(dirname "$2")" && echo "$3" > "$2" \
    && sed -i "1i - $1 entry" STATUS.md && echo "$1" > web/game/index.html && git add -A && git commit -qm "$1 work"); }
ready() { sleep 1.1; (cd "$T/b" && git checkout -q "$1" && python3 scripts/ship-train.py ready >/dev/null); }
on() { git -C "$T/origin.git" show "master:$1" 2>/dev/null; }
N=0; BAD=0
ok() { N=$((N+1)); if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; echo "${out:-}" | sed 's/^/       /'; BAD=$((BAD+1)); fi; }

sounds() { (cd "$T/b" && git checkout -q "$1" && python3 - "$2" "$3" <<'PY'
import json, sys
p = "assets/town-audio-generated.json"; d = json.load(open(p)); d[sys.argv[1]] = {"v": sys.argv[2]}
open(p, "w").write(json.dumps(d, indent=2) + "\n")
PY
git commit -qam sound); }
build claude/one src/one.txt one; ready claude/one
sounds claude/one bell a; ready claude/one
build claude/two src/two.txt two; sounds claude/two horn b; ready claude/two
build claude/wip src/wip.txt wip; (cd "$T/b" && git push -q origin claude/wip)
out=$(session tick)
ok "one train carries both ready branches" 'grep -q "NEW TRAIN.*claude/one, claude/two" <<<"$out"'
build claude/rival src/one.txt rival; sleep 1.1
warn=$(cd "$T/b" && python3 scripts/ship-train.py ready 2>&1)
ok "ready names the waiting branch it clashes with" 'grep -q "WILL BE HELD claude/rival: clashes with claude/one in src/one.txt" <<<"$warn"'
out=$(session queue)
build claude/rival src/other.txt x; sounds claude/rival bell z
warn=$(cd "$T/b" && git checkout -q claude/rival && python3 scripts/ship-train.py ready 2>&1)
ok "one sound changed two ways is still a clash" 'grep -q "WILL BE HELD claude/rival.*town-audio-generated.json" <<<"$warn"'
ok "queue counts what fits" 'grep -q "2 ready branches fit together, 1 will be held" <<<"$out"'
(cd "$T/b" && git push -q origin :claude/rival && git checkout -q origin/master && git branch -qD claude/rival)
ok "unmarked work is not picked up" '! grep -q claude/wip <<<"$out"'
ok "master does not move before the checks pass" '[ -z "$(on src/one.txt)" ]'
ok "the robot stays out while a session conducts" 'robot tick | grep -q "acct-a is conducting"'
finish failure "Secret scan (gitleaks)"; out=$(session tick); code=$?
ok "a full-history secret finding stops the train and blames no branch" '[ $code = 3 ] && grep -q "no branch is blamed" <<<"$out" && [ -z "$(on src/one.txt)" ] && ! session list | grep -qi held'
ok "and is raised once" 'session tick >/dev/null; [ $? != 3 ]'
finish success; out=$(session tick)
ok "it lands on green" '[ "$(on src/one.txt)$(on src/two.txt)" = onetwo ]'
ok "two branches that each add a sound keep both" 'on assets/town-audio-generated.json | python3 -c "import json,sys; assert list(json.load(sys.stdin)) == [\"wind\", \"bell\", \"horn\"]"'
ok "STATUS keeps both entries and no conflict markers" '[ "$(on STATUS.md | grep -c entry)" = 2 ] && ! on STATUS.md | grep -q "<<<<"'
finish success; out=$(session tick); code=$?
ok "live is reported only after the deploy step" '[ $code = 4 ] && grep -q "LIVE on itch" <<<"$out"'

pass
build claude/three src/three.txt three; ready claude/three
build claude/four src/four.txt four; ready claude/four
(cd "$T/b" && echo more >> src/four.txt && git commit -qam "after the mark" && git push -q)
out=$(robot tick)
ok "overnight the robot boards the ready branch" 'grep -q "NEW TRAIN.*claude/three$" <<<"$out"'
ok "work added after the mark waits for a new mark" '! grep -q claude/four <<<"$out"'
(cd "$T/b" && git fetch -q && git checkout -q -B direct origin/master && echo d > src/direct.txt && git add -A && git commit -qm direct && git push -q origin HEAD:master)
finish success; out=$(robot tick)
ok "a train is checked again when master gained new work" 'grep -q "checked again" <<<"$out" && [ -z "$(on src/three.txt)" ]'
finish success; robot tick >/dev/null
ok "then it lands with both" '[ "$(on src/three.txt)$(on src/direct.txt)" = threed ]'
finish success; robot tick >/dev/null

build claude/good src/good.txt good; ready claude/good
build claude/bad src/bad.txt bad; ready claude/bad
robot tick >/dev/null; finish failure; out=$(robot tick); code=$?
ok "a failed train splits up and asks for attention" '[ $code = 3 ] && grep -q "NEW TRAIN.*claude/good$" <<<"$out"'
finish success; robot tick >/dev/null
ok "the good branch still ships" '[ "$(on src/good.txt)" = good ]'
finish failure; out=$(robot tick)
ok "a lone branch gets one more run before it is blamed" 'grep -q "running the train once more" <<<"$out" && ! grep -q HELD <<<"$out"'
finish failure; out=$(robot tick)
ok "the bad branch is held, never landed" 'grep -q "HELD claude/bad" <<<"$out" && [ -z "$(on src/bad.txt)" ]'
out=$(robot tick)
ok "a held branch does not come back by itself" '! grep -q "NEW TRAIN" <<<"$out"'
(cd "$T/b" && git checkout -q claude/bad && echo fixed > src/bad.txt && git commit -qam fix); ready claude/bad
out=$(robot tick)
ok "fixed and marked again, it boards" 'grep -q "NEW TRAIN.*claude/bad" <<<"$out"'
finish success; robot tick >/dev/null; finish success; robot tick >/dev/null

build claude/x src/shared.txt left; build claude/y src/shared.txt right; ready claude/x; ready claude/y
build claude/flow .github/workflows/export-game.yml changed; ready claude/flow
out=$(robot tick)
ok "a code conflict holds one branch and ships the other" 'grep -q "HELD claude/y: conflicts in src/shared.txt" <<<"$out" && grep -q "NEW TRAIN.*claude/x$" <<<"$out"'
ok "without the deploy key the robot leaves workflow changes to a session" 'grep -q "waiting for a session: claude/flow" <<<"$out"'
out=$(session tick)
ok "a session takes the running train back from the robot" 'grep -q "checking claude/train-.*claude/x" <<<"$out"'
finish success; out=$(session tick)
ok "and ships what the robot could not" 'grep -q "NEW TRAIN.*claude/flow" <<<"$out"'
finish success; session tick >/dev/null; finish success; session tick >/dev/null; pass
ok "a clash stays held while it still clashes" '! session queue | grep -q "WILL BE HELD claude/y" && session queue | grep -q "^0 ready"'
(cd "$T/seed" && git pull -q "$T/origin.git" master && seq 9 > src/shared.txt && git commit -qam back && git push -q "$T/origin.git" HEAD:master); (cd "$T/a" && git fetch -q)
ok "and is free again once it fits master" 'session queue | grep -q "^1 ready"'
build claude/flow2 .github/workflows/export-game.yml again; ready claude/flow2
out=$(SHIP_CAN_EDIT_WORKFLOWS=1 robot tick)
ok "with the deploy key the robot boards them" 'grep -q "NEW TRAIN.*claude/flow2" <<<"$out"'
session tick >/dev/null
build claude/later src/later.txt later; ready claude/later
(cd "$T/b" && git checkout -q claude/later && python3 scripts/ship-train.py hold >/dev/null)
ok "hold takes the mark off" 'session list | grep -q "hold   claude/later"'
stop() { (cd "$T/b" && echo "{\"stop_hook_active\": ${1:-false}}" | python3 scripts/ship-train.py remind); }
build claude/quiet src/quiet.txt quiet
ok "finished work without a mark gets a reminder" 'stop | grep -q "\"decision\": \"block\".*claude/quiet"'
ok "once per commit" '[ -z "$(stop)" ]'
(cd "$T/b" && echo more >> src/quiet.txt && git commit -qam "more")
ok "never twice in the same stop" '[ -z "$(stop true)" ]'
ok "again after new work" '[ -n "$(stop)" ]'
ready claude/quiet
ok "marked work is left alone" '[ -z "$(stop)" ]'
(cd "$T/b" && echo x >> src/quiet.txt && git commit -qam "WIP: half done")
ok "so is work called WIP" '[ -z "$(stop)" ]'
(cd "$T/b" && git checkout -q -B claude/empty origin/master)
ok "and a branch without work" '[ -z "$(stop)" ]'
cp "$ROOT/scripts/ship-to-master.sh" "$T/direct.sh"; before=$(git -C "$T/origin.git" rev-parse master)
out=$(cd "$T/b" && git checkout -q claude/quiet && bash "$T/direct.sh" 2>&1); code=$?
ok "landing directly is refused and names the way" '[ $code = 6 ] && grep -q "ship.py ready" <<<"$out" && [ "$(git -C "$T/origin.git" rev-parse master)" = "$before" ]'
finish success; session tick >/dev/null; finish success; session tick >/dev/null
for n in green red slow; do build claude/$n src/$n.txt $n; ready claude/$n; done
own claude/green completed success; own claude/red completed failure; own claude/slow in_progress
out=$(session tick)
ok "a branch whose own checks passed goes without the failed and the unfinished one" 'grep -q "NEW TRAIN" <<<"$out" && grep "NEW TRAIN" <<<"$out" | grep -q claude/green && ! grep "NEW TRAIN" <<<"$out" | grep -qE "claude/(red|slow)"'
ok "the failed one is checked once more" 'grep -q "claude/red: its own checks failed.*once more" <<<"$out"'
entry='- 2026-01-02 (newest): **A door opens**'
out=$(cd "$T/a" && python3 - <<'PY'
import importlib.util
s = importlib.util.spec_from_file_location("t", "scripts/ship-train.py"); t = importlib.util.module_from_spec(s); s.loader.exec_module(t)
one = t.one_entry_each
stale, live = "- 2026-01-02 (newest): **A door** (pushed; not verified). It swings.", "- 2026-01-02: **A door** (LIVE on itch (master `ab`); not verified). It swings."
assert one(f"# T\n{stale}\n  - a\n{live}\n  - a\n  - b\nend") == f"# T\n{live}\n  - a\n  - b\nend", "live wins, details kept once"
assert one(f"{live}\n{stale}\n  - a") == f"{live}\n  - a", "a detail under the stale copy moves to the live one"
for text in (f"{stale}\n- 2026-01-03: **A door** (pushed). It swings.",                  # another day
             f"{live}\n{stale} And it squeaks.",                                         # the copy says more
             "- 2026-01-02: x **LIVE in BUILD `a`** (one)\n- 2026-01-02: y **LIVE in BUILD `a`** (two)", "a\n\n  b\n"):
    assert one(text) == text, text
PY
)
ok "a status entry is kept once, and no words are lost" '[ $? = 0 ]'
(cd "$T/b" && git fetch -q && git checkout -q -B claude/seed2 origin/master && printf '%s (pushed)\n  - it creaks\n' "$entry" | cat - STATUS.md > s && mv s STATUS.md && git add -A && git commit -qm entry && git push -q origin HEAD:master)
(cd "$T/b" && git fetch -q && git checkout -q -B claude/live origin/master && sed -i '1s/(pushed)/(LIVE on itch)/' STATUS.md && git commit -qam live && git checkout -q -B claude/other origin/master && sed -i '1i - 2026-01-03: **A window** (pushed)' STATUS.md && git commit -qam other)
out=$(cd "$T/b" && python3 - <<'PY'
import importlib.util
s = importlib.util.spec_from_file_location("t", "scripts/ship-train.py"); t = importlib.util.module_from_spec(s); s.loader.exec_module(t)
c, bad = t.merge("claude/live", "claude/other", "m"); assert not bad, bad
print(t.git("show", f"{c}:STATUS.md"))
PY
)
ok "marking an entry live survives a neighbour's new entry" 'grep -q "A window" <<<"$out" && [ "$(grep -c "A door opens" <<<"$out")" = 1 ] && grep -q "A door opens.*LIVE" <<<"$out" && grep -q creaks <<<"$out"'
ok "no working tree was touched" '[ -z "$(git -C "$T/a" status --porcelain)$(git -C "$T/night" status --porcelain)" ]'
echo "$((N-BAD))/$N passed"; [ "$BAD" = 0 ]
