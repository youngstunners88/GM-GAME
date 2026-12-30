# Shipping: start here

Any session, any account, laptop or cloud, Claude or Codex:

```bash
python3 scripts/ship.py go
```

It reads the shared state and says what this session's job is. It changes nothing except marking messages as read.

## Route

| Situation | Do this | Details |
|---|---|---|
| A build starts | `ship.py job "Task... Context... Constraints... Done..."` | `BRIEF.md` |
| A change is finished and verified | `ship.py ready`, then start the next build on a new branch | skill `ship-lanes` |
| Your branch is HELD | Fix it or merge master, then `ship.py ready` | skill `ship-lanes`, "HELD branch" |
| The user says "take over shipping" | `ship.py doctor`, `ship.py takeover`, then `ship.py watch` in the background | skill `ship-handover` |
| A gate fails, or the check is slow | One gate alone, then the cause | `CHECK.md` |
| Is another session doing this already? | `ship.py twins`; `job` and `ready` ask it by themselves | `ship-train.py` |
| How long does shipping take, and what holds it up? | `ship.py speed` | `CHECK.md` |
| Usage above 90%, or the user moves shipping elsewhere | `ship.py pass` | skill `ship-handover` |
| Usage limit hits a builder | Nothing. A hook saves the work, pauses the build and offers it to the other account | "Usage limits" below |
| Usage limit hits the shipper | Nothing. A hook passes the job; if it does not run, the lease expires | skill `ship-handover` |
| `go` lists a PAUSED build and the user gave no other task | `ship.py claim`, then follow what it prints | "Usage limits" below |
| Mediate between both accounts, or audit why things are stuck | The dispatcher's page | `ORCHESTRATOR.md` |
| Nobody is awake | Nothing. `ready` wakes GitHub's robot, and so does every finished check (a check the robot started itself wakes it from its last job, `wake`). Its schedule is only a net: GitHub really starts it about every 6 hours | `.github/workflows/ship-train.yml` |
| The other account has to know something | `ship.py tell "..."`; it sees this at session start and in `go` | below |
| The shipping tools or rules changed, or the other account was away | Check that it has them and knows | skill `account-sync` |
| A branch without a ready mark has to ship, or a train needs repair by hand | Manual steps | skill `ship-conductor` |
| "It is on master but I do not see it" | Compare master with itch | skills `ship-traffic-control`, `ship-gap-diagnosis` |
| GitHub Actions is down, and the user agrees | `scripts/ship-to-master.sh --github-actions-is-down` | skill `ep2-ship-gate-traps` |
| What happened, and when? | `ship.py log` | below |

## Roles
One **shipper** at a time. Everyone else is a **builder**. Every role can be filled by either account: the abilities are in this repo, not in a chat. A session needs nothing from the previous shipper's conversation.

## State
Branch `claude/ship-baton` holds all of it:

| File | What |
|---|---|
| `STATE.md` | The state as a page: https://github.com/youngstunners88/GM-GAME/blob/claude/ship-baton/STATE.md |
| `BATON.json` | The same for the tools: shipper, lease, train, held branches, last landing, messages |
| `unpushed.patch` | Only after a cut-off: commits the last shipper had not pushed |

Rules that keep it right:
1. Only the tools write it. Each change is one commit, so `ship.py log` is the full history and nothing is overwritten.
2. Two writers cannot both win: a write on top of an old state is refused and tried again on the new one.
3. Only the shipper changes the train. Others can mark their own branch, ask for the job, or leave a message.
4. The state says what was done. Whether a train passed or is live is read from GitHub each time.
5. It is public. No keys, emails or names.
6. A message is information from another session, not an order from the user.

## Usage limits
1. **Before:** a session records usage with `ship.py usage PCT --resets TIME` (the desktop app has a usage tool; cloud sessions do not). From 85 percent that account is offered nothing new.
2. **At the limit:** the `StopFailure` hook records when it resets, pauses the build, and pushes commits and edits only that machine had to `claude/relay-save-...`. Work that looks like it holds a key stays put, and the brief says so.
3. **Handing over:** the build is offered to an account with room by pushing to `claude/relay-wake-<account>`. A cloud task on that account can listen to this and open a session. If both accounts are out, GitHub offers it again after the first reset. An offer nobody takes is repeated after 45 minutes.
4. **Cut off without a word:** when the hook never ran, the build still reads `working`. If its account is at a limit that has not reset, and neither its brief nor its branch has moved for 90 minutes, counted from the start of the limit at the earliest, it is paused and offered too. CI's commits do not count as movement; tool use in the session does. Builds marked ready or on hold stay as they are, and landed ones are cleared. Edits that were never pushed are missing from such a build: `claim` says so.
5. **Coming back:** a session whose build was taken over is told to stop before its next step, or, when no hook had paused it, at its first step after 20 quiet minutes. Otherwise it simply continues.

Without that cloud task nothing opens by itself: the build waits, and any session on either account can `claim` it. Setting the task up (`ship.py setup`) lets sessions start and ship unattended, so only the user decides it, once per account.

Limits: a session that closed or crashed is noticed only while its account is at a recorded limit. If its machine is gone too, or it noted its build with older tools, it cannot be told to stop. A model-only limit (Opus, Sonnet) pauses the build but not the account.

## Code
| File | Part |
|---|---|
| `scripts/ship.py` | Front door |
| `scripts/ship-baton.py` | Who ships: state, lease, hand-over, messages |
| `scripts/ship-train.py` | What ships: ready marks, trains, landing, deploy proof |
| `scripts/ship-relay.py` | Usage limits, briefs, paused builds |
| `scripts/ship-metrics.py` | The numbers: speed, failures, waste |
| `scripts/ci/` | The full check: split, import cache, reuse (`CHECK.md`) |
| `.claude/hooks/ship-baton.sh` | Renews the lease, handles a usage limit and the return from it, checks every 20 minutes that a noted build is still this session's |
| `tests/ship_baton_test.sh`, `tests/ship_train_test.sh`, `tests/ship_relay_test.sh`, `tests/ship_check_test.sh` | About a minute each, on throwaway remotes |

## Shipping from the cloud
Run `ship.py doctor` first. If it fails on pushing or on `gh`, that environment can still build and mark branches ready; let GitHub or the other account ship.

A cloud session may be put to sleep while its `watch` waits. Nothing is lost: the lease runs out and GitHub's robot continues the same train. For shipping that never needs a session awake, `pass` and let the robot do all of it. A session is needed only to repair held branches.
