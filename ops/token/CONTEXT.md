# Token burn: what happens here

Keeping each session's context small. Good looks like: a session finds the right skill with one command,
and command output is verdicts rather than logs.

## Finding things
`python3 scripts/find-route.py <two or three words>` prints the best skills and `.claude/ROUTING.md` rows.

## Where skills are listed
| Piece | Holds |
|---|---|
| `.claude/routes/routes.json` | The source: core skills (always listed), name-only skills, and the router groups |
| `.claude/routes/route-*.md` | Generated index, one line per skill |
| `.claude/skills/route-*/SKILL.md` | Generated router skill, one per group |
| `.claude/settings.json` `skillOverrides` | Generated: skills that are not listed to the model |

A skill that is not listed is still on disk: Read `.claude/skills/<name>/SKILL.md`. The Skill tool refuses it;
a person can still type `/<name>`. Skill folders stay flat, because nested category folders are not discovered.

After adding, renaming or removing a skill: `python3 scripts/build-routes.py`, and commit what it changes.
On a merge conflict in a generated file, keep both skills and run it again. `--check` reports drift.

## Quiet commands
`bash scripts/quiet.sh <command>` keeps the full output in a log and prints only verdict lines and the tail.

## Code Mode
Claude writes one program that runs several tools and reads back only its result. It is experimental and works
only in an interactive terminal session: not in cloud, Desktop or VS Code sessions
(https://code.claude.com/docs/en/code-mode). On your own computer:

```bash
bash ops/token/enable-code-mode.sh
```

`--off` turns it off. Subagents with a `tools:` list need `REPL` in it to use Code Mode.
