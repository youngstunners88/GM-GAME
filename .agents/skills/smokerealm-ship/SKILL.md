---
name: smokerealm-ship
description: Complete GM-GAME changes through verified release to SmokeRealm on itch.io. Use when implementing or finishing work in youngstunners88/GM-GAME, or checking whether its changes reached players.
---

# SmokeRealm release contract

The user explicitly instructed on 2026-10-04: completed game work must be committed, pushed, and shipped to https://youngstunners88.itch.io/smokerealm without repeated reminders. Apply this standing instruction to this repository only. A later user request to pause, review without publishing, or change scope takes precedence.

Repository: https://github.com/youngstunners88/GM-GAME. Production branch is `master`; verify the current workflow target `youngstunners88/smokerealm:html5` before release.

Read repository instructions, current STATUS.md, `.claude/skills/always-ship-live/SKILL.md`, and `ops/shipping/README.md`. Use the existing release pipeline; do not create competing deployment automation.

- Work from current master and preserve concurrent changes. Use a `codex/` branch; never force-push production.
- Claude sessions (cloud and laptop) ship here at the same time. Run `bash scripts/ship-radar.sh` before editing and again before publishing (`.claude/skills/ship-traffic-control/SKILL.md`): merge any STRANDED branch in your area first, and coordinate any COLLISION file. Push the WIP `codex/` branch as soon as you start editing; laptop-only work is invisible to the radar and to every other session.
- If a merge train is carrying your branch (`.claude/skills/ship-conductor/SKILL.md`), the conductor ships it: do not start your own ship run. Put `WIP` in the commit subject of work that must not be boarded.
- When the deploy lands, change your STATUS lines from "release candidate / verifying" to "LIVE on itch (master <sha>, deployed <UTC>)". Stale candidate lines made shipped work look unshipped on 2026-12-19.
- Complete appropriate runtime, visual, and regression verification. Preserve the title-screen lock, existing access controls, and non-threaded Compatibility web export. The current PCK gate is 190 MiB; re-read the workflow for the actual limit.
- Update STATUS.md with specific changes and checked/unchecked behavior, then commit and push the scoped work.
- Merge current master, then run `python3 scripts/ship.py ready` and start the next task. GitHub checks and lands ready branches together; never push to master yourself. Resolve conflicts by integrating both sessions' intended behavior.
- When asked whether it is live, run `python3 scripts/ship.py list`, then verify the release workflow whose source SHA contains the change, its successful export and butler deployment, and the actual upload log. A successful step that merely skips upload for missing credentials is not deployment.
- Open the public game, confirm its BUILD tag corresponds to the released source, and exercise the changed flow. Distinguish native tests, local web tests, and public release checks.
- Report the commit, build, live URL, and actual deployment result. Do not label a local artifact, pushed branch, or pending workflow as shipped. If blocked, state the exact failed step and preserve the work for continuation.

Use existing authenticated connectors or credential helpers. Never request secrets in chat, reveal credential values, or commit credentials. Standing shipping authorization does not authorize unrelated releases, new paid services, or weakened checks.
