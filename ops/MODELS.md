# Which model does what (cost-aware)

Claude owns the repo, the commits, STATUS.md and every gate. Other models
produce **advice that must be verified**, never changes that land unreviewed.

| Model | OpenRouter ID | Use it for | Rate |
|---|---|---|---|
| **GPT-6 Astra** | `openai/gpt-6-astra` | **Art-direction fidelity review only** — grading a REAL screenshot against the founder references — plus world-building brainstorming where a second creative opinion earns its cost. Accepts image input. | **$10 / $50** per 1M |
| **DeepSeek V4.1 Flash** | `deepseek/deepseek-v4.1-flash` | **Cheap first-pass diagnosis/triage** — combing long logs, big diffs, or a stack of screenshots for candidates before Claude spends its own context verifying them; rubber-duck audits of a script Claude already wrote. Its output is a lead, not a fact — Claude re-derives and confirms every claim against the real files/live build before it informs any commit or STATUS entry. Verified live 2026-09-19 (real dispatch through `scripts/or-call.mjs`, real OpenRouter catalog entry, not assumed). | **$0.15 / $0.60** per 1M |
| **claude-sonnet-5** | — | Pipeline scaffolding, skill authoring, headless scripts (bpy/trimesh), Godot integration, test gates. Most of the asset-pipeline work. | — |
| **claude-opus-4-8 / Opus tier** | — | Asset-pipeline debugging with hidden coupling: a GLB importing with flipped normals, a rig deforming wrong, an API returning malformed data. | — |

**Astra is 5-10x Sonnet per token. Do not use it for routine code, tests, or
mechanical plumbing.** A four-image fidelity review costs ~$0.14-0.20; that is
worth it, and a code review at those rates is not.

**DeepSeek V4.1 Flash is ~65x cheaper than Astra and has a 1M-token context** —
reach for it whenever a task is mostly *volume* (scan every frame, every log
line, every diff hunk) rather than judgment. It never touches the repo and
never gets the final word: Claude still owns the diagnosis, the fix, the
commit, and every "FIXED" claim, per the rule at the top of this section. This
does not relax `live-build-proof` — a DeepSeek read of a screenshot is not a
substitute for Claude's own live-itch verification.

| **Jev (TypeSafe)** | `jev-1.14` direct TypeSafe; `typesafe/jev-1.14` on explicit OpenRouter | **Ship/block DECISIONS on numbers.** Not a chat model — it answers structured questions and defaults to `POST https://api.typesafe.ai/v1/systemone`; explicit OpenRouter uses `/api/alpha/decisions`. Question types: `noul` (0-1 likelihood), `choice` (+`criteria`), `score`. Every question needs `instructions`. Record actual returned usage/cost; 1.14 pricing is unverified here. | verify current pricing |

**CORRECTION (2026-09-20).** A previous version of this file stated that no
"typesafe"/"jev" model existed, on the strength of a `GET /v1/models` grep. That
was WRONG and it cost the founder real time. Decisions models are NOT listed in
`/v1/models`. The catalog is not proof of absence — only a real HTTP call to the
right endpoint is. Verified working; a 400 from that endpoint is a SCHEMA error
(it names the missing field), never "model does not exist".

**Jev 1.14 routing (founder, 2026-10-15):** read `.claude/skills/jev-1-14-routing/SKILL.md`. Keep deterministic checks local; use small batched typed decisions via direct TypeSafe, as the user explicitly selected after adding TYPESAFE. OpenRouter is an explicit compatibility option with its own key. The old 1.13 base64-as-text experiment is historical, not a ban on the new image feature. Proper image bytes use the upstream documented asset encoding; A live API response and paired image controls must succeed before claiming vision verification; OpenRouter image forwarding needs separate proof. Current provider access/context docs are blocked; do not invent limits or verdicts.

Dispatch with `scripts/or-call.mjs`, which carries every guard that matters —
`@include` file inlining, abort-before-spending on a missing path, live `/models`
pricing with `--dry-run`, HTTPS_PROXY handling, and an input-modality check so an
image never gets silently dropped by a text-only model:

```bash
node scripts/or-call.mjs openai/gpt-6-astra <prompt.md> <out.md> --image <shot.png> --image <ref.jpg>
```

`OPENROUTER_API_KEY` lives in the environment's **Environment Variables** field.
Never inline a key in a script, a committed file, or a log line.

Full workflow: the `art-direction-fidelity-check` skill.
