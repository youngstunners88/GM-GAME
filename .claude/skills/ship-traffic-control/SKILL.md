---
name: ship-traffic-control
description: Air-traffic control for shipping when several builders push to GM-GAME at once (Claude cloud sessions, Claude laptop sessions, Codex, opencode). Run scripts/ship-radar.sh to see what itch is serving, which other branches were pushed lately and whether any holds work that never reached master, which open PRs are already merged in content, and which STATUS.md lines still say "deploying/pending" after the deploy landed. TRIGGER at the start of every session, before scripts/ship-to-master.sh, after any merge conflict, and whenever anyone (founder, Grok, another model, STATUS.md) says work is "not shipped", "pending", "missing on itch", "stuck on a branch", "Codex did X", "another session is shipping", or when two sessions may touch the same files.
---

# Ship traffic control

Several builders ship to this repo at the same time: Claude in the cloud, Claude on the laptop, Codex on the laptop and sometimes opencode. Only `master` deploys to itch. Every "it's done but I can't see it" report so far has had one of five causes, and **each one can be checked mechanically**. Don't guess from STATUS.md, a PR's state or another model's summary. Run the radar.

```bash
bash scripts/ship-radar.sh            # full read (first run fetches every head, ~2 min)
bash scripts/ship-radar.sh --quiet    # problems only; exit 1 = act
bash scripts/ship-radar.sh --hours 24 --no-fetch
```

It is read-only. It never merges, pushes or closes anything.

## The five causes, and what the radar prints for each

| Cause | Radar line | Fix |
|---|---|---|
| Work only on a branch (a session ended before shipping, or Codex pushed a `codex/*` branch and nobody merged it) | `STRANDED [agent] branch: N file(s) never on master` | Merge that branch into yours (`git merge origin/<branch>`), keep both sides, run the gates, `scripts/ship-to-master.sh`. If the work is superseded, say so in STATUS and leave it. |
| Work on master but itch is older | `N source commit(s) on master are NOT on itch yet` + `! ... no deploy is running` | Open the last master run. If it was cancelled or failed, fix and push again. Never claim "live". |
| Itch is current but STATUS.md says "deploying/pending/release candidate" | `STALE? <line>` | Rewrite those lines to `LIVE on itch (master <sha>, deployed <UTC time>; not founder-verified, hard-refresh)`. This is what made Grok's 2026-12-19 report call shipped work pending. |
| An open PR whose content is already on master (another session cherry-picked or re-landed it) | `#N ...: content already on master -> close it` | Close it with a comment naming the master commit, so nobody thinks it's outstanding. |
| Two builders editing the same file at once | `COLLISION risk with your branch: <files>` | Merge that branch into yours **before** you edit further, or take turns: whoever ships second merges master and keeps both features. |

## How "shipped" is judged (don't re-derive this)
- **By content, not commit counts.** CI adds a `build: export Godot` commit to every branch, and master was **restarted on a fresh root on 2026-12-15**, so `git rev-list master..branch` and `git cherry` report hundreds of "missing" commits that are really there. A branch file counts as shipped when its exact blob is on master now, or appeared anywhere in master's history (so master improved it since).
- **Branches older than the restart** share no history with master. The radar lists them as "predate master's restart". To check one by hand, take its last real commit and test whether each file it added exists on master (`git cat-file -e origin/master:<path>`). On 2026-12-20 every FTS4 branch checked this way was already on master.
- `web/`, `.import` and `STATUS.md` are ignored. CI regenerates the first two, and everyone edits STATUS.

## What the radar can't see
**Unpushed work on a laptop.** That's the only blind spot, and it's how the Codex stockpile/Rich-Utah work sat unseen until 2026-12-19. The rule for every builder, Codex included (also in `AGENTS.md`):
1. Push a WIP branch (`codex/<topic>` or `claude/<topic>`) **as soon as you start editing**, and again at every milestone. A pushed WIP branch is visible; a laptop-only one isn't.
2. Run the radar before you start and again right before you ship.
3. Ship through `scripts/ship-to-master.sh`. It fast-forwards only and runs the radar first.

## Session routine
1. **Start:** `bash scripts/ship-radar.sh`. Merge any STRANDED branch that touches your area first. Note COLLISION files and tell the user which other builder is in them.
2. **Before shipping:** `scripts/ship-to-master.sh` prints the radar (quiet mode) on its own. Read it.
3. **After CI deploys:** run the radar again. "Live" may only be said once section 1 says `everything on master is live`. Then fix any `STALE?` STATUS lines in the same session.
4. **When the founder or another model says "X isn't shipped":** run the radar, then answer with what it shows: the commit, the deploy time and the branch. That's the `ship-gap-diagnosis` skill's first step too.

## Related
`ship-conductor` (two or more STRANDED branches: ship them together as one train), `parallel-session-build` (how to split work), `ship-gap-diagnosis` (code on master but not visible in game: pack gates, extras), `always-ship-live` (end-of-turn gate), `ep2-stranded-fix-audit` (founder says "I told you").
