---
name: no-comment-poisoning
description: Code comments state CURRENT intent only - never history, justification, dates, model names, founder residuals, PR/task numbers or "what was tried and reverted". TRIGGER before writing or editing any comment in src/ (GDScript, shaders, scripts), when finishing any bug fix or residual (the moment a story comment is most tempting), when a file reads like a post-mortem, and whenever scripts/check-comment-poison.py fails. Also use to sweep a directory clean.
---

# The rule

A comment says what the code does now, or why a non-obvious line is the way it is now.
Nothing else. The story of how the code got here belongs in the commit message, STATUS.md
or the vault log - never in the file.

**Forbidden in code comments:**
- dates, founder residuals, prompt file names, founder quotes ("Founder: ...")
- model or tool names (Kimi, DeepSeek, Grok, Fable, Opus, Claude, GPT, Astra, Qwen, Gemini, Codex, Jev)
- PR, task, issue or session numbers
- what a previous version did, what was tried, what was reverted ("used to", "the old code", "no longer", "root cause was")
- test results, probe measurements and frame counts offered as justification
- tribal warnings ("do not raise this without running both gates") - write a test instead
- pointers to narrative docs ("see LAYER_SHIFT.md", "see the residual")
- comment blocks longer than 3 lines

**Allowed:**
- 1-3 lines on genuinely non-obvious current intent ("Set in _enter_tree because subclasses skip super()._ready().")
- section headers that name what a block does (`# --- HOARD GRAVITY ---`)
- doc comments (`##`) describing a public API in present tense

# Why it matters

Agents read long justification comments as the canonical way things are done here and
reproduce the hacks they describe. They also bury the real invariants, make deletion feel
dangerous ("this was measured and reverted three times"), and double file size. In the
boss AI, comments were over half of every line before the sweep.

# How to write the comment you were about to write

| Tempted to write | Write instead |
|---|---|
| `# Founder 2026-08-19: "boss 2 too loud". The shared gain fix quietened the others...` | `## Per-boss trim on top of PLAYER_VOLUME_DB, in dB.` |
| `# Root cause (model X): old code awaited physics_frame, so the query was empty...` | `# Synchronous query: a fresh Area2D reports no overlaps until a tick later.` |
| `# He was braking to a dead stop here, which is why he never felt like a threat.` | `# Keeps closing while he throws, just slower.` |
| `# 120, not 100: at 100 the lower edge only reached ... read as "no damage".` | `## The blast centre sits 80px above the player; the radius must still reach the feet.` |
| `# DO NOT set X here; that was the double-offset bug.` | nothing, plus a test that fails if X is set |

If a line needs a paragraph to defend it, the code is wrong or under-factored: rename,
extract a function, or add a test that encodes the constraint.

# Workflow

1. **Before committing:** `python3 scripts/check-comment-poison.py --diff origin/master`
   flags poisoned comments on lines you added anywhere in `src/`.
2. **Enforced directories** (`ENFORCED` in the script, currently all of `src/`) must be fully
   clean: `python3 scripts/check-comment-poison.py`. CI runs this ("Comment-poison gate")
   and `scripts/ship-check.sh` runs both modes.
3. **Put the story where it belongs:** the commit message (what changed and why),
   STATUS.md, the vault log. Never the file.

# Sweeping a directory

1. `python3 scripts/check-comment-poison.py --list <dir>` to see the scale.
2. Delete every block that fails; do not "improve" a story into a shorter story.
3. Re-read the file and add back a 1-line note only where the current intent is
   genuinely non-obvious. Most stripped blocks need nothing.
4. Prove the code is unchanged: strip comments from `git show HEAD:<file>` and the new
   file and compare the remaining lines (they must be identical). Check tests that read
   source text (`grep -rn "get_file_as_string" tests/`) still find what they look for;
   tests must assert on code, never on comments.
5. Add the directory to `ENFORCED` in the same commit.
6. Never touch founder-locked files (`scripts/front-page-lock.sh list`), not even their comments:
   the checker skips them, and `bash scripts/front-page-lock.sh check` must still pass.

# Never

- Never "fix" the checker by widening an allow-list or weakening a pattern to let a
  story through.
- Never write a comment whose audience is "a future agent who needs the backstory".

## The founder-locked title screen

The files in `scripts/front-page-lock.sh list` are never edited, not even to strip comments: the gate skips them. If a sweep touched one, restore it from the commit whose hash matches `.claude/locks/front-page.lock`.
