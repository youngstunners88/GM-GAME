# Measured speedups: how it works here

The founder's method ("Improve Credit Burn"): profile, rank, change one thing, measure the same thing again, log only what was proven.
Skill: `measured-speedup`.

| File | Holds |
|---|---|
| `ranked-bottlenecks.md` | The to-do list, most expensive first, each with a number and where it came from |
| `profiles/` | Where one command spends its time (`perf.py profile`) |
| `benchmarks/` | Before and after, one file per change (`perf.py before` / `after`) |
| `shipped-optimizations.md` | The proven wins. Written by the tool, never by hand |

## The loop
1. **Pick** the top open row of `ranked-bottlenecks.md` that fits the request. None fits: measure first (table below) and add a row.
2. **Profile it.** Read the line that costs the most, not the code that looks slow.
3. **Before:** measure on the untouched code. Without this number nothing can be claimed later.
4. **Look for the big one.** Work from this sentence: "An engineer I trust looked at this and said there is a 10x speedup in here. I just can't
   find it." It is a way to search past the first small gain, not a fact and not a target to report. In order: work whose result is thrown away;
   the same work done twice; a search that reads everything (index it, or filter first); work in one frame that can be spread; only then small syntax.
5. **Change one thing.** One cause, one commit.
6. **After:** the same command, the same machine. `NO GAIN` or `REJECTED` means take the change out or find out why.
7. **Run the tests of what was changed,** update the row, commit the benchmark with the change, `python3 scripts/ship.py ready`.

## What to measure with
| Slow thing | Measure | Number that counts |
|---|---|---|
| A Python or bash script or check | `python3 scripts/perf.py profile NAME -- python3 file.py` | `perf.py before` / `after` |
| A game test or scene, by function | `python3 scripts/perf.py profile NAME -- "$GODOT_BIN" --headless --path . res://tests/x.tscn` | seconds of the test, two runs each side. The profiler slows small functions most: it ranks, it does not measure |
| The full check, by gate | `python3 scripts/perf.py rank` | the gate's own seconds, then `ship.py speed` after it landed |
| Ready to live, wasted runs | `python3 scripts/ship.py speed --days 2` | typical minutes |
| A stall when a room is entered | skill `ep2-prebuild-frame-budget`, `tools/ep2_perf/` | heaviest step in ms |
| Slower the longer he plays, then stops | skill `ep2-browser-memory` | browser heap in MB |
| A freeze that recovers | skill `gm-game-freeze` | longest frame in ms |
| Pack size | `python3 tools/ep2_forge/lossy_textures.py --check` | bytes of `index.pck` and `ep2_extras.pck` |
| Tokens of a session | skill `token-efficiency` | size of what is read |

`perf.py` measures commands. For the game, write both numbers of the probe into the row and the commit message.

## Rules
- The answer stays the same: same output, same check count, same picture. No check dropped, loosened or skipped, no feature cut, no quality
  lowered to go faster. Anything the player can see also needs `ship-visual-proof`.
- A headless or desktop number is not the player's browser. Say which one it is. Never write "the game is faster" from a script's number.
- A founder complaint is closed by the founder or a playtest, not by a benchmark.
- Outside our code (Godot, GitHub's machines, the network): write it in the row with the next measurement, and go on.
- One session takes one row. Use several agents at once only when the founder asks: every one starts by reading everything again.
- What did not work goes in `IMPOSSIBLE.md`.

## Traps
- **The first run reads from disk.** The key scan took over 50 s cold and 12 s warm on the same code. `perf.py` does one run that is not counted.
- **Locale.** In UTF-8 `grep` needs minutes on models and pictures, in `LC_ALL=C` seconds. Python hands UTF-8 to what it starts.
- **A pipe is one line** in a bash profile: its time stands at the command that was started last. Go by the line number.
- **A capture draws frames nobody keeps.** Turn the viewport's drawing off while the picture settles, on for the frame that is saved.
- **Compare a picture run with itself first.** Animals move on their own clock: 80 of 160 town pictures differ between two runs of the same code. `--fixed-fps 60` takes the real clock out: 32 of 32 yard pictures then match to the pixel.
- **Two things at once** on one machine spoil both numbers.
