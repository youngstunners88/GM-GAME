#!/usr/bin/env bash
# The split check never loses a gate, a broken gate always blocks, and a pass or an import is reused only for equal content.
set -uo pipefail
ROOT=$(git rev-parse --show-toplevel)
T=$(mktemp -d); trap 'rm -r "$T"' EXIT
export GIT_CONFIG_GLOBAL="$T/gitconfig" PYTHONDONTWRITEBYTECODE=1 GITHUB_REPOSITORY=o/r RUNNER_TEMP="$T/tmp"
git config --global user.name t; git config --global user.email t@example.invalid; git config --global init.defaultBranch master
N=0; BAD=0
ok() { N=$((N+1)); if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; echo "${out:-}" | tail -15 | sed 's/^/       /'; BAD=$((BAD+1)); fi; }
P="$T/p"; mkdir -p "$P/.github/workflows" "$P/scripts/ci" "$P/ops/shipping" "$P/tests" "$P/src" "$T/tmp"
cp "$ROOT"/scripts/ci/*.py "$P/scripts/ci/"; cp "$ROOT"/scripts/ship-{baton,train}.py "$P/scripts/"
cat > "$T/godot" <<'SH'
#!/usr/bin/env bash
for a; do case $a in res://tests/*) n=$(basename "$a" .tscn); cat "tests/$n.result"; echo "$n" >> "$RUNNER_TEMP/order"; esac; done
SH
chmod +x "$T/godot"; export GODOT_BIN="$T/godot"
step() { printf '      - name: %s\n        run: |\n          set -euo pipefail\n' "$1"; }
gate() { printf '          # a comment about %s\n          timeout 9 "$GODOT_BIN" --headless res://tests/%s.tscn > %s.log 2>&1\n          grep -q "%s: ALL PASS" %s.log || { echo "GATE_MISSING %s.log"; exit 1; }\n' $1 $1 $1 $1 $1 $1; }
W="$P/.github/workflows/export-game.yml"
{ printf 'jobs:\n  serial:\n    steps:\n'
  step "Script compile and excluded-texture checks"; gate compile
  step "Portal room gameplay and rendered visibility"; echo '          timeout 600 "$GODOT_BIN" --headless --import > i.log 2>&1'; gate one; gate two; gate clock; gate three
  echo "          if grep -E 'SCRIPT ERROR' one.log; then exit 1; fi"
  step "Verify elevator portal foreground on Compatibility"; gate four
  step "Capture town autonomy through the player camera"; echo '          mkdir -p "$RUNNER_TEMP/shots"'; gate five
  step "Capture stable yard through the player camera"; gate six
  step "Verify the auction oaks read from the road (FIX THE SHIT 7 M7)"; gate seven; } > "$W"
for n in compile one two three four five six seven clock; do echo "$n: ALL PASS" > "$P/tests/$n.result"; echo 'extends Node' > "$P/tests/$n.gd"; done
echo 'var t := Time.get_ticks_msec()' >> "$P/tests/clock.gd"
cd "$P" && printf '*.log\n.godot/\n*.import\n' > .gitignore && printf '[rendering]\na=1\n[input]\nb=1\n' > project.godot && git init -q . && git add -A && git commit -qm one
gates() { python3 scripts/ci/gates.py "$@" 2>&1; }
parts() { rm -rf "$T/tmp"; mkdir "$T/tmp"; for i in 1 2 3; do gates run --part $i/3 --jobs 2 "$@"; done; }

out=$(gates audit --part 1/3 --jobs 2)
ok "every line of the gate steps is in one part" 'grep -q "AUDIT OK" <<<"$out" && grep -q "^9 gates" <<<"$out"'
out=$(gates run --only one)
ok "a later check of a log stays with the gate that wrote it" 'python3 - <<PY
import sys; sys.path.insert(0, "scripts/ci"); import gates
g = {g["name"]: g for g in gates.gates()[0]}
assert "SCRIPT ERROR" in g["one"]["shell"] and "SCRIPT ERROR" not in g["three"]["shell"] and "mkdir" in g["five"]["shell"]
PY'
out=$(parts; gates verdict "$T/tmp")
ok "all parts green is a pass" 'gates verdict "$T/tmp" >/dev/null && grep -q "9 gates in the list, 9 ran, 0 failed" <<<"$out"'
out=$(rm "$T/tmp/order"; gates run --part 1/1 --jobs 3)
ok "a test that reads the clock runs alone, after the others" '[ "$(tail -1 "$T/tmp/order")" = clock ] && grep -q "clock (alone)" <<<"$out"'
echo "two: 1 FAILED" > tests/two.result
out=$(parts --keep-going; gates verdict "$T/tmp"); gates verdict "$T/tmp" >/dev/null; code=$?
ok "a broken gate fails the verdict and is named" '[ $code = 1 ] && grep -q "::error title=Gate failed::two " <<<"$out" && grep -q "^FAILED: two$" <<<"$out"'
echo "two: ALL PASS" > tests/two.result; parts >/dev/null; rm "$T/tmp/gate-times-2.json"
out=$(gates verdict "$T/tmp"); code=$?
ok "a part that never reported fails the verdict" '[ $code = 1 ] && grep -q "DID NOT RUN" <<<"$out"'
cp "$W" "$T/old.yml"; python3 - <<'PY'
p = ".github/workflows/export-game.yml"; s = open(p).read(); a = s.index("          # a comment about two"); b = s.index("          # a comment about clock")
open(p, "w").write(s[:a] + s[b:])
PY
out=$(gates compare "$T/old.yml" "$W"); code=$?
ok "a gate removed from the workflow is named" '[ $code = 1 ] && grep -q "1 of the old ones" <<<"$out" && grep -q "^   two$" <<<"$out"'
git checkout -q "$W"
sed -i 's/name: Capture stable yard.*/name: Renamed/' "$W"; { step "A gate step somebody adds"; gate eight; printf '      - uses: actions/upload-artifact@v4\n        with:\n          name: x\n      - name: One line\n        run: python3 tools/x.py\n  verdict:\n    steps:\n'; step "Not a gate"; gate nine; } >> "$W"
out=$(gates list --part 1/2)
ok "every step of the gate section counts, also a renamed, a new and a one-line one, and nothing after it" '[ "$(grep -cE "^ +[0-9.?]+ (six|eight|x.py)$" <<<"$out")" = 3 ] && ! grep -q nine <<<"$out" && gates audit >/dev/null'
sed -i 's/name: Script compile.*/name: Something else/' "$W"; out=$(gates audit); code=$?
ok "a workflow without the start of the gate section is refused" '[ $code != 0 ] && grep -q "must start with the step" <<<"$out"'
git checkout -q "$W"

# --- a pass counts for equal content only
passed() { python3 - "$1" <<'PY'
import importlib.util, json, os, subprocess, sys
s = importlib.util.spec_from_file_location("p", "scripts/ci/passed.py"); p = importlib.util.module_from_spec(s); s.loader.exec_module(p)
green, home, result = json.loads(sys.argv[1])
print(p.find("HEAD", lambda sha: [{"id": 7, "head_sha": sha, "status": "completed", "conclusion": result, "head_repository": {"full_name": home}}] if sha == green else []))
PY
}
train=$(git rev-parse HEAD); mkdir -p web/game && echo new > web/game/index.html && git add -A && git commit -qm "build: export"
ok "the train's pass counts after CI added its export" '[ "$(passed "[\"$train\",\"o/r\",\"success\"]")" = 7 ]'
ok "a pass without a downloadable build is no build" '[ "$(python3 - "$train" <<PY
import importlib.util, sys
s = importlib.util.spec_from_file_location("p", "scripts/ci/passed.py"); p = importlib.util.module_from_spec(s); s.loader.exec_module(p)
run = lambda i, sha: {"id": i, "head_sha": sha, "status": "completed", "conclusion": "success", "head_repository": {"full_name": "o/r"}}
p.get = lambda path: {"artifacts": [{"name": p.BUILD, "expired": "runs/7/" in path}]}
print(p.find("HEAD", lambda sha: [run(7, sha), run(8, sha)] if sha == sys.argv[1] else [], p.has_build), p.find("HEAD", lambda sha: [run(7, sha)], p.has_build))
PY
)" = "8 None" ]'
ok "a failed run does not" '[ "$(passed "[\"$train\",\"o/r\",\"failure\"]")" = None ]'
ok "nor does a run in somebody else's copy" '[ "$(passed "[\"$train\",\"x/r\",\"success\"]")" = None ]'
echo changed > src/a.gd && git add -A && git commit -qm change
ok "nor a pass from before a change" '[ "$(passed "[\"$train\",\"o/r\",\"success\"]")" = None ]'

# --- the import cache
cache() { python3 scripts/ci/import_cache.py "$@" 2>&1; }
fake() { # what Godot leaves for one source
  h=$(printf 'res://%s' "$1" | md5sum | cut -c1-32); mkdir -p .godot/imported; b=$(basename "$1"); echo "$2" > ".godot/imported/$b-$h.ctex"; echo m > ".godot/imported/$b-$h.md5"
  printf 'uid="uid://%s"\ndest_files=["res://.godot/imported/%s-%s.ctex"]\n' "$RANDOM" "$b" "$h" > "$1.import"; }
for n in same edit gone; do echo $n > src/$n.png; done; git add -A; git commit -qm art
for n in same edit gone; do fake src/$n.png $n; done; touch -d '2020-01-01' src/same.png; cache digest "$T/full.txt" >/dev/null; cache save "$T/i.tar" >/dev/null; k=$(cache key)
fresh() { rm -rf .godot src/*.import; touch src/*; }
fresh; out=$(cache load "$T/i.tar" --exact); cache digest "$T/again.txt" >/dev/null
ok "an import of the same commit comes back whole" 'cache same "$T/full.txt" "$T/again.txt" | grep -q "SAME IMPORT"'
ok "with the file times Godot compares" '[ "$(stat -c %Y src/same.png)" = "$(date -d 2020-01-01 +%s)" ]'
echo other > src/edit.png; git rm -q src/gone.png; git add -A; git commit -qm edit; fresh
out=$(cache load "$T/i.tar" --exact); code=$?
ok "a part refuses an import of another commit" '[ $code != 0 ] && grep -q "belongs to other sources" <<<"$out"'
fresh; out=$(cache load "$T/i.tar")
ok "a changed and a deleted source lose their old import, the rest stays" 'grep -q "2 sources changed" <<<"$out" && ls .godot/imported | grep -q same && ! ls .godot/imported src | grep -qE "edit.png[.-]|gone"'
git reset -q --hard; for n in m.glb m_skin.jpg other.jpg; do echo $n > src/$n; fake src/$n x; done; git add -A; git commit -qm model; cache save "$T/m.tar" >/dev/null
echo new > src/m_skin.jpg; git add -A; git commit -qm skin; fresh; out=$(cache load "$T/m.tar")
ok "a model and the pictures unpacked from it are redone together" 'ls .godot/imported | grep -q "^other.jpg" && ! ls .godot/imported | grep -q "^m[._]"'
k=$(cache key)
sed -i 's/b=1/b=2/' project.godot; ok "input settings do not reset the cache" '[ "$(cache key)" = "$k" ]'
sed -i 's/a=1/a=2/' project.godot; ok "rendering settings do" '[ "$(cache key)" != "$k" ]'
fresh; out=$(cache load "$T/i.tar"); ok "and then nothing old is kept" '! ls .godot/imported | grep -q ctex'
echo "$((N-BAD))/$N passed"; [ "$BAD" = 0 ]
