# Harness audit, 2026-12-26: why the checks let freezes through

Skill: `harness-audit`. **Assumptions:** scope is the part of the agent tooling that decides whether an Episode 2 build is good enough to ship: gates
and pack checks in `export-game.yml`, `scripts/ci/`, `.claude/hooks/`, the browser probes and the playtest routine. Target: the Claude
model running the sessions. Model-dispatch scripts (`or-call`, `opus-offload`, `jev`, `kimi-*`) were only searched for settings, not read. Git history
is shallow, so most provenance is "unknown". Env, credential and key files, coding agents' settings files, and MCP server entries were not audited,
and any search match in them was discarded, so check any setting or model ID kept only there.

**Summary.** The gates are many and strict, but almost all run without a browser, and every crash was a browser crash. Nothing read
the crash reports the game was already sending. The tool that proves what players get could not start in a cloud session.
Counts: H1 0, H2 0, H3 0, H4 4, worth adding 1, transcript evidence 0.

This audit did not measure what any change does to the agents' work. Test each change before you rely on it.

| # | Where | What | Tuned for | Confidence | Action |
|---|---|---|---|---|---|
| 1 | `scripts/live-itch-probe.mjs:21` | H4, check broken: it looked for Playwright only in the laptop's npx cache and ended with ERR_MODULE_NOT_FOUND in a cloud container (seen in this session) | one laptop | High | **Applied**: falls back to `scripts/lib/pw.mjs` |
| 2 | Playtest routine, step 1 | Worth adding: no step read real crash reports. Five stops on 2026-12-26 were in Sentry before the founder reported them | a missing piece | High | **Applied**: `scripts/crash-report.py` in `playtest-cycle` step 1 |
| 3 | `.claude/hooks/validate-commit.sh:22`, `validate-push.sh:22` | H4, command-text matching: `^git commit` and `^git push` do not match `cd x && git commit` or `a; git push`, the form most sessions use. The checks then silently do nothing | unknown | High | **Proposed** below |
| 4 | `.claude/hooks/session-stop.sh:18-25` | H4, not idempotent: each stop appends the whole of `active.md` to the log again | unknown, lookup shallow | Medium | **Proposed** below |
| 5 | `.github/CODEOWNERS:6-15` | H4, gates the agent can edit: the named owner is `Donchitos`, not this repository's owner, and `.github/workflows/`, `scripts/ci/` and `tests/` have no owner line of their own | an upstream template | Medium | `flag`: the founder decides who owns the gates |

Kept on purpose: the front-page lock and its CI check, the security sentinel, the five-loop limit of the gauntlet, the retry limits of the
dispatch scripts, one-pass playtests.

## Proposed, not applied

```diff
--- a/.claude/hooks/validate-commit.sh   (behavioural)
-if ! echo "$COMMAND" | grep -qE '^git[[:space:]]+commit'; then
+if ! echo "$COMMAND" | grep -qE '(^|[;&|(]|&&)[[:space:]]*git[[:space:]]+commit'; then
--- a/.claude/hooks/validate-push.sh     (behavioural)
-if ! echo "$COMMAND" | grep -qE '^git[[:space:]]+push'; then
+if ! echo "$COMMAND" | grep -qE '(^|[;&|(]|&&)[[:space:]]*git[[:space:]]+push'; then
--- a/.claude/hooks/session-stop.sh      (mechanical)
-if [ -f "$STATE_FILE" ]; then
+SEEN="$SESSION_LOG_DIR/.active.sha"
+NOW=$(sha256sum "$STATE_FILE" 2>/dev/null | cut -c1-64)
+if [ -f "$STATE_FILE" ] && [ "$NOW" != "$(cat "$SEEN" 2>/dev/null)" ]; then
+    echo "$NOW" > "$SEEN"
```

**To verify:** commit a broken JSON under `assets/data/` with `cd . && git commit` in a scratch clone: blocked after the change, not before. Stop a session
twice without touching `active.md`: one entry. Try one change at a time.
