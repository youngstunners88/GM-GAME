#!/usr/bin/env bash
# ship-radar.sh — who else is shipping right now, and is anything stranded?
#
# Why this exists (2026-12-20): Claude cloud sessions, Claude laptop sessions and Codex
# all push to this repo at once. The founder kept seeing "done" work missing from itch,
# and an outside report (Grok) called shipped work "pending" because STATUS.md lagged
# behind the deploy. Every one of those questions has a mechanical answer; this script
# gives it in one read-only pass instead of a session guessing from STATUS.md.
#
# It answers four questions, read-only (it never merges, pushes or closes anything):
#   1. LIVE    — which master commit did itch last get, and is a newer one deploying?
#   2. TRAFFIC — which branches (claude/*, codex/*, opencode/*, ...) were pushed lately,
#                and does any of them hold content that never reached master (STRANDED)?
#                Files they share with YOUR branch are flagged as COLLISION risks.
#   3. PRS     — open PRs whose content is already on master (safe to close).
#   4. STATUS  — top-of-STATUS lines still saying deploying/pending after the deploy landed.
#
# Content, not ancestry: master was restarted on a fresh root on 2026-12-15, and CI adds
# a "build: export" commit to every branch, so commit counts lie. A branch file counts
# as shipped when its exact blob is on master now or appeared in master's history.
#
# Usage: scripts/ship-radar.sh [--hours N] [--no-fetch] [--quiet]
#   --hours N   look at branches pushed in the last N hours (default 72)
#   --no-fetch  skip `git fetch` (use what is already local)
#   --quiet     print only problems (for hooks); exit code still tells
# Exit: 0 = clear, 1 = something needs action (stranded work, stale STATUS, deploy failed).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"

HOURS=72; FETCH=1; QUIET=0
while [ $# -gt 0 ]; do
  case "$1" in
    --hours) HOURS="$2"; shift 2 ;;
    --no-fetch) FETCH=0; shift ;;
    --quiet) QUIET=1; shift ;;
    -h|--help) sed -n 2,26p "$0"; exit 0 ;;
    *) echo "unknown arg: $1"; exit 2 ;;
  esac
done

say() { [ "$QUIET" = 1 ] || echo "$@"; }
warn() { echo "$@"; PROBLEMS=$((PROBLEMS+1)); }
PROBLEMS=0
EXPORT_RE='^build: export Godot'
SKIP_RE='^(web/|STATUS\.md$)|\.import$'
REPO=$(git remote get-url origin 2>/dev/null | sed -E 's#.*github\.com[:/]##; s#\.git$##')

if [ "$FETCH" = 1 ]; then
  # Many clones only track master + their own branch; the radar needs every head.
  # First run can take ~2 min (269 heads); later runs are incremental.
  timeout 600 git fetch -q --prune origin '+refs/heads/*:refs/remotes/origin/*' 2>/dev/null \
    || echo "! fetch failed or timed out — results use local refs"
fi
M=origin/master
git rev-parse -q --verify $M >/dev/null || { echo "no $M"; exit 2; }
SRC_TIP=$(git log -1 --no-merges --invert-grep -E --grep="$EXPORT_RE" --format=%H $M)

# ---------- 1. LIVE ----------
say "=== 1. LIVE (what itch serves) ==="
say "master tip:        $(git log -1 --format='%h %s' $M | cut -c1-90)"
say "newest source:     $(git log -1 --format='%h %ci %s' $SRC_TIP | cut -c1-100)"
if command -v gh >/dev/null && [ -n "$REPO" ] && \
   RUNS=$(gh api "repos/$REPO/actions/runs?branch=master&per_page=15" \
     --jq '.workflow_runs[]|select(.name|test("Export";"i"))|"\(.id) \(.head_sha) \(.status) \(.conclusion)"' 2>/dev/null); then
  LIVE_SHA=""; LIVE_AT=""
  while read -r id sha st con; do
    [ -z "$id" ] && continue
    if [ "$st" != completed ]; then say "deploying now:     ${sha:0:8} ($st)"; continue; fi
    [ "$con" = success ] || continue
    d=$(gh api "repos/$REPO/actions/runs/$id/jobs" \
      --jq '[.jobs[].steps[]|select(.name|test("butler";"i"))]|first|"\(.conclusion) \(.completed_at)"' 2>/dev/null)
    if [ "${d%% *}" = success ]; then LIVE_SHA=$sha; LIVE_AT=${d#* }; break; fi
  done <<< "$RUNS"
  if [ -n "$LIVE_SHA" ]; then
    say "on itch:           ${LIVE_SHA:0:8} (butler deploy $LIVE_AT)"
    git fetch -q origin "$LIVE_SHA" 2>/dev/null
    if git merge-base --is-ancestor "$SRC_TIP" "$LIVE_SHA" 2>/dev/null; then
      say "verdict:           everything on master is live"
    else
      LAG=$(git rev-list --count --no-merges --invert-grep -E --grep="$EXPORT_RE" "$LIVE_SHA..$M")
      say "verdict:           $LAG source commit(s) on master are NOT on itch yet"
      echo "$RUNS" | grep -q ' in_progress \| queued ' || warn "! master is ahead of itch and no deploy is running — check the last failed/cancelled run"
    fi
  else
    warn "! no successful butler deploy found in the last 15 master runs"
  fi
else
  say "(gh unavailable — skipping CI/deploy check; on a laptop run: gh auth login)"
  LIVE_SHA=""; LIVE_AT=""
fi

# ---------- 2. TRAFFIC ----------
say ""
say "=== 2. TRAFFIC (branches pushed in the last ${HOURS}h) ==="
ME=$(git rev-parse --abbrev-ref HEAD)
MY_FILES=""
if [ "$ME" != master ] && MB=$(git merge-base HEAD $M 2>/dev/null); then
  MY_FILES=$(git diff --name-only "$MB" HEAD | grep -Ev "$SKIP_RE")
fi
since=$(( $(date +%s) - HOURS*3600 ))
STRANDED_BRANCHES=""
UNRELATED=0
while read -r t ref; do
  [ "$t" -lt "$since" ] && break
  case "$ref" in origin/master|origin/HEAD|origin/gh-pages|origin/main|origin) continue ;; esac
  br=${ref#origin/}; agent=${br%%/*}
  [ "$br" = "$ME" ] && continue
  if ! base=$(git merge-base $M "$ref" 2>/dev/null); then UNRELATED=$((UNRELATED+1)); continue; fi
  stranded=(); shared=()
  while read -r f; do
    [ -z "$f" ] && continue
    b=$(git rev-parse -q --verify "$ref:$f" 2>/dev/null) || b=""
    m=$(git rev-parse -q --verify "$M:$f" 2>/dev/null) || m=""
    if [ "$b" != "$m" ]; then
      if [ -z "$b" ]; then
        # deleted on the branch: stranded only if master still has the base version
        [ "$m" = "$(git rev-parse -q --verify "$base:$f" 2>/dev/null)" ] && stranded+=("$f (deleted)")
      elif [ -z "$(git log -1 --format=%h $M --find-object="$b" 2>/dev/null)" ]; then
        stranded+=("$f")
      fi
    fi
    printf '%s\n' "$MY_FILES" | grep -qxF "$f" && shared+=("$f")
  done < <(git diff --name-only "$base" "$ref" | grep -Ev "$SKIP_RE")
  age=$(( ($(date +%s) - t) / 3600 ))
  if [ ${#stranded[@]} -gt 0 ]; then
    warn "STRANDED [$agent] $br (${age}h ago): ${#stranded[@]} file(s) never on master"
    printf '    %s\n' "${stranded[@]:0:8}"
    [ ${#stranded[@]} -gt 8 ] && echo "    ... and $(( ${#stranded[@]} - 8 )) more"
    STRANDED_BRANCHES="$STRANDED_BRANCHES $br"
  else
    say "shipped  [$agent] $br (${age}h ago)"
  fi
  if [ ${#shared[@]} -gt 0 ]; then
    echo "  COLLISION risk with your branch ($ME): ${shared[*]:0:6}"
  fi
done < <(git for-each-ref --sort=-committerdate --format='%(committerdate:unix) %(refname:short)' refs/remotes/origin)
[ "$UNRELATED" -gt 0 ] && say "($UNRELATED recent branch(es) predate master's 2026-12-15 restart; check them by file with the ship-traffic-control skill)"
say "Not visible here: unpushed laptop work (Codex, local Claude). Push a WIP branch early so the radar sees it."

# ---------- 3. PRS ----------
say ""
say "=== 3. OPEN PRS ==="
if command -v gh >/dev/null && [ -n "$REPO" ] && \
   PRS=$(gh api "repos/$REPO/pulls?state=open&per_page=50" --jq '.[]|"\(.number) \(.head.ref) \(.draft)"' 2>/dev/null); then
  while read -r n head draft; do
    [ -z "$n" ] && continue
    if ! git rev-parse -q --verify "origin/$head" >/dev/null; then say "#$n $head: branch gone"; continue; fi
    if ! base=$(git merge-base $M "origin/$head" 2>/dev/null); then say "#$n $head: pre-restart history, judge by hand"; continue; fi
    left=0
    while read -r f; do
      [ -z "$f" ] && continue
      b=$(git rev-parse -q --verify "origin/$head:$f" 2>/dev/null) || continue
      [ "$b" = "$(git rev-parse -q --verify "$M:$f" 2>/dev/null)" ] && continue
      [ -n "$(git log -1 --format=%h $M --find-object="$b" 2>/dev/null)" ] || left=$((left+1))
    done < <(git diff --name-only "$base" "origin/$head" | grep -Ev "$SKIP_RE")
    if [ "$left" = 0 ]; then say "#$n $head: content already on master -> close it (comment: shipped in master)"
    else echo "#$n $head: $left file(s) not on master -> merge or close deliberately"; fi
  done <<< "$PRS"
else
  say "(gh unavailable — skipping)"
fi

# ---------- 4. STATUS ----------
say ""
say "=== 4. STATUS.md top lines that still say not-live ==="
if [ -n "${LIVE_AT:-}" ] && git cat-file -e "$M:STATUS.md" 2>/dev/null; then
  live_day=${LIVE_AT:0:10}
  git show "$M:STATUS.md" | head -25 | grep -nE '^- 20[0-9-]+' \
    | grep -iE 'deploying|pending|release candidate|is verifying|ship pending' \
    | grep -v 'LIVE on itch' \
    | while IFS= read -r line; do
        day=$(printf '%s' "$line" | grep -oE '20[0-9]{2}-[0-9]{2}-[0-9]{2}' | head -1)
        if [[ "$day" < "$live_day" || "$day" == "$live_day" ]]; then
          echo "STALE? ${line:0:140}"
        fi
      done | tee /tmp/ship-radar-stale.$$ >/dev/null
  if [ -s /tmp/ship-radar-stale.$$ ]; then
    cat /tmp/ship-radar-stale.$$
    warn "! STATUS.md says not-live for entries dated on/before the last deploy ($live_day): check each against section 1 and update"
  else
    say "none"
  fi
  rm -f /tmp/ship-radar-stale.$$
else
  say "(no deploy time known — skipped)"
fi

say ""
if [ "$PROBLEMS" -gt 0 ]; then echo "ship-radar: $PROBLEMS item(s) need action"; exit 1; fi
say "ship-radar: clear"
exit 0
