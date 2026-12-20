---
paths:
  - "src/**"
  - "scripts/**"
  - "tools/**"
---

# Code Comment Rules (no poisoning)

- Comments state current intent only, in 1-3 lines. No narrative, history or justification.
- Never mention dates, founder residuals, prompt files, model names, PR/task/session numbers,
  or what a previous version did / what was tried and reverted.
- Section headers name what a block does, not its history.
- If a line needs a long defence, fix the code (names, smaller functions) or add a test.
- The story goes in the commit message, STATUS.md or the vault log.
- Gate: `python3 scripts/check-comment-poison.py --diff origin/master` before committing.
- Skill: `.claude/skills/no-comment-poisoning/SKILL.md`.
