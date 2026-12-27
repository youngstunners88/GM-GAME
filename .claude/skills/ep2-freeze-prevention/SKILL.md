---
name: ep2-freeze-prevention
description: Stop Episode 2 freezes and browser crashes before they reach a player. Use BEFORE adding or changing a room, a model or texture under src/episode2/extras/, a repeating sound, a loading or Continue path, or anything drawn for the first time during play; before marking an Episode 2 branch ready; and first of all whenever anyone says "freezing", "froze", "glitching", "pausing", "crashed", "had to restart".
---
# Freeze prevention

A browser build stops in four ways. Each has a cause that keeps coming back, a check that blocks it, and a skill for the repair.

| What the player sees | Cause | Blocked by | Repair |
|---|---|---|---|
| Dies as Episode 2 opens | A file from `src/episode2/extras/` is used before the streamed pack has arrived | `tools/ep2_extras/early_start_check.sh <index.pck>` (CI, on the pack that ships) | Main pack, or `Ep2Extras.has(path)` first; `ep2-streamed-extras-web` |
| Slower, then dead after 15-40 min | The browser's 2 GB engine memory is full | `tools/ep2_audio/oneshots_to_wav.py --check` (CI); `scripts/ep2-heap-probe.mjs --no-draw` | `ep2-browser-memory` |
| One long freeze after Continue, a retry or a reload | The shaders were not prepared behind the loading bar | `tests/ep2_look_warm_test.tscn` (CI): "every look shown behind the bar is drawn there" | section 2 |
| Short stops while playing | A long build step, a first read, a first draw | `tools/freeze_sweep/` | `gm-game-freeze` |

If the engine still stops, `src/autoload/web_crash_guard.gd` shows a panel with a reload button, and reports once when the memory
passes 1,500 MB. CI tries the panel in a real browser (`scripts/ep2-crash-guard-probe.mjs`). It is the last net, never a reason to skip a check.

# 1. A report comes in: read what happened before touching code

```bash
python3 scripts/crash-report.py --hours 24
```

It lists every real stop with its build, cause and minutes played. Compare that build with master first: the fault may be fixed already.
Exit 2 means it could not read the reports: that is not a clean result. No stop listed for the time he played: it was a stall, not a crash,
so go to `gm-game-freeze`. Asked whether it was his computer: these reports name the cause, so answer from them.

# 2. Rules while building

- **Extras:** the cart run, the hideout and the lift are played while the second pack may still be downloading. Lil Blunt's own arms, hands and
  first gun belong in the main pack.
- **Loading paths:** a hidden room is drawn only when someone asks for that draw. Two callers drive a build in one frame (`_process` and the
  loading bar), so a call with nothing new must never switch the draw off.
- **First draw:** give materials, lights and shadows to a room in a build step, not in `_on_setup`. An outdoor room answers `_gun_in_the_sun()`
  with true.
- **Sounds that repeat** are WAV. Songs, loops and spoken lines stay OGG or MP3.
- **Lists that outlive a room** (static arrays) test `is_instance_valid(entry)` before they put it in a typed variable.

# 3. Before `ship.py ready`

```bash
bash scripts/run-gate-tests.sh /tmp/gates ep2_look_warm_test ep2_build_slice_test ep2_opening_test
GM_HARNESS=1 bash scripts/ep2-local-export.sh       # never ship this build
bash tools/ep2_extras/early_start_check.sh web_verify/game/index.pck
node scripts/ep2-heap-probe.mjs 'http://localhost:8899/game/index.html?ep2gate=skip&debug=beacon&playtest=dude' 90
node scripts/ep2-heap-probe.mjs 'http://localhost:8899/game/index.html?ep2gate=skip&debug=beacon&playtest=dude' 600 --no-draw
```

Presets: `dude` (town), `auction` (lake), `day88_ridge`.
- **Memory:** `used` stays level once the next room is built. Town and lake end ten minutes at 388 and 317 MB. Skipping the picture runs the
  engine at full speed on a machine without a graphics card; at 2 frames a second a leak stays hidden.
- **Long frames:** leave `--no-draw` out. Read the third number, shaders linked in that frame, against "in his hands from". Dozens in one frame
  at or after that moment is a freeze for him. Milliseconds from a machine without a graphics card are not his milliseconds.
- `PROBE_SHADERS=<file>` lists each shader with its switches; `PROBE_LOG=<words>` prints matching console lines.
- After changing a check: run it on the broken code once and see it fail.

# 4. After it is live

Run `crash-report.py --build <build tag>` the next day. A stop on that build is a new fault: find its row above, or add one with its check.
