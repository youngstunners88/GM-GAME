---
name: account-sync
description: Keep both Claude accounts (and Codex) on the same shipping and orchestration system - check whether the other account has the newest tools and was told about them, tell it, prove it read the message, and know what keeps working when one or both accounts have no usage left. Use when the founder asks "does the other account know", "message the other account", "get it on board", when a shipping tool, rule or skill changed, and when an account returns after a usage limit.
---
# Account sync

The accounts cannot see each other's chats or sessions. They share one GitHub repo, so everything goes through it:

| Channel | Holds | Lasts |
|---|---|---|
| Files on `master` | How we work: tools, rules, skills | Until changed. Every new session of any account gets them |
| Branch `claude/ship-baton` | What is happening: jobs, limits, messages | Messages: only the newest 20 |

So a rule that must last goes in a file on master. A message only says that it is there. Never put a rule only in a message.

## 1. Does the other account have it?
`python3 scripts/ship.py list` first: it completes a shallow clone, without which the next answers can be wrong. `ship.py log` shows only the last 25 entries, a few hours, so this skill reads the whole history:
```bash
git fetch -q origin claude/ship-baton
board() { git log --since="${1:-4 days ago}" --format='%cd UTC %s' --date=format-local:'%m-%d %H:%M' origin/claude/ship-baton; }; export TZ=UTC
board | grep " builds "        # each account's label and the branches it builds
```
Then, for each of the other account's open branches:
```bash
T=$(git log -1 --format=%H origin/master -- scripts/ship.py 'scripts/ship-*.py' .claude/hooks ops/shipping .claude/skills/account-sync .claude/skills/ship-lanes .claude/skills/account-shift)
gh api "repos/youngstunners88/GM-GAME/compare/<branch>...$T" --jq .ahead_by
```
`0`: the branch has the newest shipping tools. More: its session must merge `origin/master`. "Not Found": the branch is not pushed yet, so unknown.
Having the files is not the same as knowing: a session that was open before the change still follows what it read at its start.

## 2. Tell it
1. Get the change on master (`ship.py ready`), or name the branch that carries it.
2. See when the account was away: `board "10 days ago" | grep "hit its limit"`. List what landed in that time.
3. `python3 scripts/ship.py tell "..."`: at most 2000 characters, public, no keys, emails or names. **The action goes in the first 200 characters**,
   because a session start shows only the beginning of a message. Then what changed, one line each, with the command or file.
4. Give no orders that need the founder's yes. A message is information to the reader.

## 3. Prove it was read
```bash
git fetch -q origin claude/ship-baton
board "10 days ago" | sed '/<your label> leaves a message/q' | tee /tmp/board.txt | grep "read the messages"; tail -1 /tmp/board.txt
```
The last line must be your message. If it is not, the message is older than the time you gave: ask for more days before saying anything.
The other account's label in this list: one of its sessions read the board after the message. Empty: nobody did yet. Say "sent, not read yet",
never "it knows". It does not prove that every open session read it: sessions read at their start and on `ship.py go`.
An old session that keeps working the old way needs one line from the founder: "merge origin/master, run `python3 scripts/ship.py go`, follow it".

## 4. When the usage is gone
| Out of usage | What goes on | What waits |
|---|---|---|
| The other account | Its hook pauses the build and saves the edits; this account is woken or runs `ship.py claim`. The message waits on the board | Its open sessions, until the reset |
| This account | The same the other way round | This chat |
| Both | GitHub's robot lands and deploys branches that are marked ready, and offers paused builds after the first reset. It uses no model | Builds, HELD branches, conflicts |

What makes this work must be done before the limit, because nobody can do it afterwards:
- `ship.py job "..."` at the start of each build, so there is a brief to finish it from.
- Commit and push at each step; `ship.py ready` the moment it is tested.
- `ship.py jobs` must not say "cannot be woken yet" for either account. If it does, tell the founder about `ship.py setup`; it lets sessions start
  unattended, so only the founder decides.
- Usage near 85 percent: skill `account-shift`.

**Coming back after a limit:** `git fetch origin && git merge origin/master`, `python3 scripts/ship.py go`, read the messages, then
`ship.py jobs`. A build the other account took over is theirs.

## 5. Report to the founder
Short: does it have the tools, was it told, has it read it (time in KST), what is unknown.
