---
name: ep2-stranded-fix-audit
description: Before fixing anything the founder says he "already asked for", find out whether it was already fixed and where it stopped - on a branch never merged, on master but not deployed, deployed but in a pack the build does not load, or shipped but fixing the wrong thing. Use at the start of every founder round and for any repeat complaint ("I told you", "still", "again", "already addressed"). TRIGGER on "addressed but not shipped", "stranded", "still broken", "I told you", "repeat myself", a new FIX THE SHIT doc.
argument-hint: "<item> | all"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash
---

# Stranded-fix audit

A repeat complaint has exactly one of five causes. Name which, with evidence, before writing code.

| state | meaning | test |
|---|---|---|
| **NEVER BUILT** | nobody did it (it may sit in a handoff prompt) | ledger / STATUS say NOT STARTED; no commit touches the carrier |
| **STRANDED** | fixed on a branch that never reached master | `git log origin/master..origin/<branch>` has the commit |
| **NOT LIVE** | on master, but the deployed build is older, or its asset is in a pack the web build does not stream | master CI run for the SHA succeeded *and* its "Deploy to itch.io via butler" step ran; `node scripts/live-itch-probe.mjs` BUILD tag; for extras, `scripts/check-ep2-extras-pack.sh` |
| **WRONG THING** | live, gate green, but the fix touched something other than what he circled, or the gate proves a different moment | put his image beside a capture of the same moment from the live build: if his fault is still there, the gate measured the wrong thing |
| **REGRESSED** | it was right, a later commit broke it | `git log -S<symbol>` / bisect the carrier since the fix |

## Procedure
1. `git fetch origin --prune`. List branches not merged into master that changed since the earlier ask:
   ```bash
   for b in $(git branch -r --no-merged origin/master | grep -v HEAD); do
     echo "$(git log -1 --format=%cs $b) $b $(git rev-list --count origin/master..$b) | $(git log -1 --format=%s $b | cut -c1-80)"
   done | sort -r | head -20
   ```
   For each, `git log --format='%h %s' origin/master..<branch> | grep -v 'automated CI'`. A branch whose only extra commit is
   "build: export ... (automated CI)" is noise.
2. Grep the earlier round's ledger and STATUS for the item (`docs/episode2-quality/audit-*/LEDGER.md`, `grep -n "<item words>" STATUS.md | head`).
3. Master CI: `gh run list --branch master --workflow export-game.yml -L 5` - the newest successful run's SHA is what is live
   (only if its deploy step ran; a path-filtered commit may not trigger a run at all).
4. Open his image, then capture the same moment on the current master build (`see-it-yourself`). Same fault = WRONG THING or
   REGRESSED; gone on master but he still sees it = NOT LIVE (or his cache: ask him for the BUILD tag on screen).
5. Write the verdict into the round's table (state, commit, branch, evidence path) before starting the item.

## Merging a STRANDED branch
- Merge it into your working branch (never straight to master), keep **both** sides on conflicts (`CLAUDE.md` parallel rule),
  re-run its own gates and the gates of every file it touched, capture again, then ship with `python3 scripts/ship.py ready`.
- Two stranded branches that edit the same file (e.g. `logans_lake.gd`): merge the older first, gate, then the second.
- After shipping, mark the branch's work in STATUS with the master SHA, and tell the founder which earlier fix just went live.

## Never
- Never say "already fixed" to the founder because a gate is green or a STATUS line says LIVE. Only his moment, captured on
  the live build, counts.
- Never delete a stranded branch; leave clean-up to `worktree-hygiene`.
</content>
</invoke>
