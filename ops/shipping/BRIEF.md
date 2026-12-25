# How to write a brief

A brief is what another session needs to finish the work without your chat. Use it for `ship.py job`, for a new session, and for any prompt the user will paste. Five parts; leave one out only when the files already say it.

| Part | Question | Already covered by |
|---|---|---|
| Identity | Who is Claude here? | `CLAUDE.md` ("Who you are here"); `ORCHESTRATOR.md` for the shipping role |
| Task | One clear thing: verb, scope, which files | Always write it |
| Context | What would a stranger not know? Decisions made, what is finished, where the reference is | `.claude/ROUTING.md` row for the topic; write only what is new |
| Constraints | What must not change or happen? | `CLAUDE.md` rules; write only the ones special to this task |
| Output | How do we know it is done? The test, the picture, the number | Always write it |

Rules: one brief, one thing. A big request becomes several briefs, each reviewed before the next. If a stranger would ask five questions, it is too vague. The repo is public: no chat text, keys, names or emails.

```bash
python3 scripts/ship.py job "Task: replace the saloon bar counter model in gold_town.gd. Context: new model is in extras, old one still placed; hands already fixed. Constraints: keep the drink trigger and the bartender's spot. Done: ep2_gold_town_test passes and one picture from the player's camera."
```

A fault from a playtest: `python3 scripts/live-playtest.py brief <plan>` writes the five parts for you.

Update it when the plan changes or usage passes 85 percent: say what is finished and what is left.
