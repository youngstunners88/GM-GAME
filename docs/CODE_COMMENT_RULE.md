# Code Comment Rule (no poisoning)

**Do not leave narrative, history, or justification comments in code.**

## Forbidden
- Mentions of founder residuals, dates, model names (Kimi, DeepSeek, Grok, Fable…), PR numbers, session names
- Explanations of *why a previous version was wrong* or *what was tried and reverted*
- Long blocks that document the process of arriving at the current code
- Comments that exist mainly so a future agent will “know the story”

## Allowed
- Very short comments for genuinely non-obvious *current* intent (1–3 lines max)
- Section headers that name what a block does, not its history

If the logic needs a long explanation, the code is probably wrong or under-factored. Prefer clearer names, smaller functions, and tests over storytelling comments.

This rule exists because long justification comments poison the repo: later agents treat them as the canonical way things are done and reproduce the same hacks.

## First cleanup targets
The highest-signal offenders were `src/boss/auditor.gd` and `src/boss/claim_jumper.gd`.
Cleaned versions (behavior unchanged, narrative blocks removed) are in the artifacts of the session that opened this PR and should be applied in a follow-up commit once reviewed.
