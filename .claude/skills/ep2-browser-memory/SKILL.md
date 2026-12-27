---
name: ep2-browser-memory
description: Episode 2 slows down, stutters, then freezes for good in the browser after 15-40 minutes (Logan's Lake, the town, the trail), while every desktop test is green. Find out what fills the browser's 2 GB engine heap, prove it, fix it. Use for "stuck at Logan's lake", "freezing a lot", "it gets slower the longer I play", "Cannot enlarge memory", "Out of memory", "memory access out of bounds", "Stack overflow", and before adding any short sound that plays often.
---
# Browser memory

The web engine has 2 GB and no more. When it is full the engine dies: the picture stands still, keys do nothing, only a reload helps.
A freeze of a second or two that recovers is another fault: `gm-game-freeze`.

## 1. Read what really happened
`python3 scripts/crash-report.py` lists the stops. The game reports its own crashes to Sentry (project in `config.json`, `SENTRY_TOKEN` in the environment; read only). Look at the last
issues with their breadcrumbs: `Cannot enlarge memory ... limit is 2147483648` is this skill; `No loader found` just before the crash is a
file missing from a pack (`ep2-streamed-extras-web`). The last lines before it say how long he had played.

## 2. Measure the heap, never only the engine's counter
```bash
GM_HARNESS=1 bash scripts/ep2-local-export.sh        # never ship this build
node scripts/ep2-heap-probe.mjs 'http://localhost:8899/game/index.html?ep2gate=skip&debug=beacon&playtest=dude' 120
```
`used` moves long before the heap does: judge a leak by it, and add `--no-draw` on a machine without a graphics card (there a picture costs
half a second and hides a leak).
It prints the heap every 5 s, each growth, each long recording decoded and which sounds started how often. `MEMORY_STATIC` does not see
what the OGG decoder allocates, and a desktop or headless run plays no browser samples: both looked healthy while the heap filled up.
Healthy: town about 360-390 MB, flat while he stands or rides. After every room of Episode 2 about 700 MB.
`tools/freeze_sweep/ep2_memory.tscn` (headless) finds the other kind, a room that keeps making nodes or resources.

## 3. Known causes
| What | Costs | Rule |
|---|---|---|
| Every play of an OGG in a browser (Godot 4.3 keeps the playback for good) | 127 KB | a short sound that repeats is a WAV |
| Every play of an MP3 | 85 KB | same |
| WAV stored as QOA (`compress/mode=2`) | 12 KB | store IMA ADPCM, `compress/mode=1`: under 1 KB |
| First play of a song: decoded whole, twice over, in one frame | about 0.7 MB a second of music, for a moment | long songs start behind a wipe or in a build step |

`python3 tools/ep2_audio/oneshots_to_wav.py --check` (CI runs it) fails on a short OGG/MP3 effect in the Episode 2 sound folders and on a
WAV whose setting is not tracked. `--apply` converts, then `--import`, then `git add -f` the `.wav.import` files: `*.import` is ignored by
git, and without them a clean build stores raw sound, eight times the size.
Loops, songs and spoken lines stay OGG/MP3: they start rarely. A new sound folder with repeated effects goes into `FOLDERS` of that tool.
A town effect's path comes from `Ep2TownSoundscape.file(id)`, never from a hand-written extension.

## 4. A new suspect
Make a tiny Godot project with nothing but the suspect, export it with the same web template and compare its heap after some thousand
repeats. One afternoon of guessing in the full game is one minute there. Then switch the same thing off in the game and measure again.

## 5. Proof
Before and after on the same route for the same time, both heaps in the report. A local Chromium run is not the founder's machine: say
"live" only after the deploy proof, and look at Sentry again the next day for `Cannot enlarge memory`.

## Still open
- The engine itself still loses a little on every physics step and spoken line. The cure is a patched web template.
- A song's first play still costs one long frame (0.3-0.7 s) unless its room decodes it early (`GoldTownChamber._decode_opening_sound`).
