---
name: ship-lanes
description: Builder and shipper lanes for GM-GAME. Builders mark a finished branch ready and start the next build; one conductor (a Claude session by day, GitHub Actions overnight) merges all ready branches into one train, lands it on GitHub's checks and proves the itch deploy. TRIGGER when a change is finished and verified, on "ship it", "ready to ship", "going to bed", "ship overnight", "waiting for things to ship", "automatic pickup", "HELD", or when starting a session as builder or as shipper.
---

# Ship lanes

Not sure what this session should do? `python3 scripts/ship.py go`. Map of everything: `ops/shipping/README.md`.

## Builder
1. Work on your own branch. Verify the change and write its STATUS.md lines as usual ("pushed / deploying"). To mark one LIVE, change its state and keep its date and **title** as they are: the train joins copies by those two, and the LIVE one wins.
2. Commit, then:
   ```bash
   python3 scripts/ship.py ready
   ```
3. Start the next build now, on a **new branch**. If it needs the work you just marked, branch from your own branch, not from master.

More commits on a marked branch take it out of the queue until you mark it again, so half-finished work never ships. `hold` takes the mark off. No finished work without a mark: an unmarked branch is never picked up.

**SAME WORK?** `job` and `ready` name another open branch that looks like the same job. Compare the two and agree who ships; the other runs `hold`.

**HELD branch:** its checks failed or it conflicts, and its builder fixes it. Read the run named in `python3 scripts/ship.py list`, or merge `origin/master` and keep both features. Then `ready` again. The other branches have shipped meanwhile.

## Shipper (a session)
```bash
python3 scripts/ship.py watch
```
Run it with `run_in_background`. It uses no tokens. It returns when something is live, held or stuck: deal with that, tell the user, start it again. For a held branch, repair it only if its builder is not around; otherwise tell the user which session should.

## Overnight
Nothing to start. When no session has held the baton for 10 minutes, `.github/workflows/ship-train.yml` does the same steps: no model, no laptop. `ready` and each finished check wake it at once. Its schedule is only a net: GitHub really starts it about every 6 hours, not every 20 minutes. Going to bed is just `python3 scripts/ship.py pass`, and closing the laptop works too once the lease runs out. Any session's `takeover` gets the job back at once, in the middle of a train if need be; sessions on standby stay asleep while the robot works. In the morning: `ship.py list`.

The robot has no judgement. It does not fix code or solve conflicts. It pushes with the deploy key in the `SHIP_DEPLOY_KEY` secret; if that key is removed it falls back to GitHub's own token and leaves branches that change `.github/workflows/` for a session. To revoke the key: repo Settings, Deploy keys, "gm-game-ship-robot". A red "Ship train" run means a branch was held or a deploy failed.

## What decides that a train lands
- The full check is `success` on the train's exact commit, or already was on exactly the same content (`ops/shipping/CHECK.md`). It includes the compile, texture, security, front-page and pack-size checks.
- A branch that already sits on top of master needs no second check: its own one is the train's. So merge `origin/master` before `ready`.
- If master gained other work meanwhile, the train is merged and checked again first.
- A failed train is split: the branches that passed on their own go first, so one bad branch cannot block the rest.
- Never force-pushed, never landed on red. "Live" means the butler step succeeded.

Tests: `bash tests/ship_train_test.sh`, `ship_baton_test.sh`, `ship_relay_test.sh`, `ship_check_test.sh` (about a minute each, throwaway remotes).

## What keeps every session on this route
- `scripts/ship-to-master.sh` refuses to land unless GitHub Actions is down.
- A Stop hook (`ship-train.py remind`) asks once per commit about work without a mark. `hold`, or `WIP` in the last commit subject, says it is unfinished. Codex has no such hook; `AGENTS.md` tells it.
- A session started before these rules needs one message: merge `origin/master`, run `python3 scripts/ship.py go`, follow it.
