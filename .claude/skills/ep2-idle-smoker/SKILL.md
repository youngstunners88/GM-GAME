---
name: ep2-idle-smoker
description: A man who smokes, slacks off and does not want to be disturbed (the Stockpile's barrow man), and how to put a lit smoke in any Episode 2 man's hand and lips. Use for "he should be smoking", "does not want to work", "leave him alone", smoke that shows as black discs, or a cigarette that floats off the hand.
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# The man who would rather smoke

Code: `src/episode2/extras/stockpile/yard_smoke.gd`; states `park` and `balk` of `_hauler` in `stockpile_workers.gd`.

- **By the barrow (`park`)**: a round of 7.4 s: hand to lips, a draw (the ember brightens), hand down, breath out.
- **Lil Blunt within 2.7 m**: one line (`yard_smoke_0..3`, again after 13 s at the earliest), a wave of the FREE hand, then he turns his
  back until Lil Blunt is 4 m off.
- **The barrow is full (`balk`)**: he waves the loader off with a line (`yard_balk_0..2`), smokes on for 3 s, then puts the smoke
  between his lips and hauls. He must give in, or the ore line stops for good.
- **Shot**: the smoke goes out of sight with him.

## Reuse on another man
`give(man)`, then each step `idle(...)` at rest, `to_lips()` when both hands are needed, and `follow()` after he is posed. The lips come
from the `LipTop` bone.

## Traps
- `CPUParticles3D` with a billboard material needs `billboard_keep_scale = true`; without it unborn particles draw as **black discs**.
- Read the hand from a `BoneAttachment3D`: the bone's own pose is the clip's, before the arm solver.
- Particles age by drawn frames. A shot tool that steps the game without frames shows no smoke: let 4 s of frames run first.
- New lines: `assets/town-audio.json` -> `elevenlabs-town-audio` -> `python3 tools/ep2_lips/tracks.py` -> `--import`; then raise the line
  count in `ep2_stockpile_wounds_test` (`only=voice`) and the `EP2_RESIDUALS_1028` check count pinned in `export-game.yml` (one per line).
- Lil Blunt himself and his leaf stay out of this: the barrow man's is a plain rolled smoke.

Gate: `tests/ep2_stockpile_pick_smoke_test.tscn -- only=smoke`.
