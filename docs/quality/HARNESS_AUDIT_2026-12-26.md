# Harness audit, 2026-12-26: why the checks let freezes through

Skill: `harness-audit`. **Assumptions:** scope is the part of the agent tooling that decides whether an Episode 2 build is good enough to ship: gates
and pack checks in `export-game.yml`, `scripts/ci/`, `.claude/hooks/`, the browser probes and the playtest routine. Target: the Claude
model running the sessions. Model-dispatch scripts (`or-call`, `opus-offload`, `jev`, `kimi-*`) were only searched for settings, not read. Git history
is shallow, so most provenance is "unknown". Env, credential and key files, coding agents' settings files, and MCP server entries were not audited,
and any search match in them was discarded, so check any setting or model ID kept only there.

**Summary.** The gates are many and strict, but almost all run without a browser, and every crash was a browser crash. Nothing read
the crash reports the game was already sending. The tool that proves what players get could not start in a cloud session.
Counts: H1 0, H2 0, H3 0, H4 6, worth adding 1, transcript evidence 0.

This audit did not measure what any change does to the agents' work. Test each change before you rely on it.

| # | Where | What | Tuned for | Confidence | Action |
|---|---|---|---|---|---|
| 1 | `scripts/live-itch-probe.mjs:21` | H4, check broken: it looked for Playwright only in the laptop's npx cache and ended with ERR_MODULE_NOT_FOUND in a cloud container (seen in this session) | one laptop | High | **Applied**: falls back to `scripts/lib/pw.mjs` |
| 2 | Playtest routine, step 1 | Worth adding: no step read real crash reports. Five stops on 2026-12-26 were in Sentry before the founder reported them | a missing piece | High | **Applied**: `scripts/crash-report.py` in `playtest-cycle` step 1 |
| 3 | `.claude/hooks/validate-commit.sh:22`, `validate-push.sh:22` | H4, command-text matching: `^git commit` and `^git push` do not match `cd x && git commit` or `a; git push`, the form most sessions use. Seen 2026-12-27: `cd . && git push --force origin master` passes without a word | unknown | High | **Open**: the edit was refused, see below |
| 4 | `.claude/hooks/session-stop.sh:18-25` | H4, not idempotent: each stop appends the whole of `active.md`, and the last 8 hours of commits, to the log again | unknown, lookup shallow | Medium | **Open**: the edit was refused, see below |
| 5 | `.github/CODEOWNERS` | H4, gates the agent can edit: the named owner was `Donchitos`, not this repository's owner, and the gates had no line of their own | an upstream template | Medium | **Applied** 2026-12-27: owner `youngstunners88`, own lines for the gates. It only asks for a review |
| 6 | GitHub, branch `master` | H4, gates the agent can edit: master has no branch protection, so nothing outside the sessions stops a force-push | unknown | High | `flag`: a GitHub setting, the founder decides. It must still let the train and the export commit push |
| 7 | `tests/ship_{baton,train,relay,check}_test.sh` | H4, a check nobody runs: no workflow names the tests of the shipping tools | unknown | Medium | `flag`: about a minute each |

Kept on purpose: the front-page lock and its CI check, the security sentinel, the five-loop limit of the gauntlet, the retry limits of the
dispatch scripts, one-pass playtests.

## Open: the hooks

The first proposal (a wider pattern at the start of the command) was too weak. It would have changed almost nothing:
- The hook runs before the command. In `git add -A && git commit` nothing is staged yet, so there is still nothing to check.
- `validate-commit.sh` looks at `design/gdd/`, `src/gameplay/` and `assets/data/`. None of them exists here.
- `validate-push.sh` only prints a warning and exits 0, which the agent never sees.

What they should do:
- **Commit:** read the git commands inside the call (chains, `cd`, `git -C`; not quoted text or heredocs). Stop the commit when a `.json` file it is
  about to include is not valid JSON, counting files a `git add` in the same call will stage. All 455 tracked `.json` files are valid today.
- **Push:** exit 2 on a force-push or deletion of master, however it is written. Pushing a branch, with or without force, stays allowed.
- **Stop:** write a log entry only when commits, open changes or `active.md` differ from the last entry.
- **Proof:** a test with these cases that fails on the hooks as they are now, named in the `guards` job.

A session may not change its own guards without being let through: approve the edit when it is asked for, or make it by hand.
