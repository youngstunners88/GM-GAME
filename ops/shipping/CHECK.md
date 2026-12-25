# The full check

Everything that must pass before a change reaches players, and how it is kept fast without losing any of it.

`.github/workflows/parallel-check.yml` runs the same split on an older commit when asked (start it with `commit`), to compare a change of the
check itself with verdicts that are already known.

## How a run flows
| Job | Does | Blocks the ship |
|---|---|---|
| `plan` | audits the gate list; asks whether this exact content already passed | yes |
| `guards` | secret scan, security sentinel, front-page lock, comment gate, art gates. Always runs | yes |
| `prepare` | Godot's import: takes master's cached import, redoes what changed | yes |
| `clean-import` | the same import without any cache, and compares. Skipped only when no imported source changed since master proved it | yes |
| `part` 1..N | the gates, split over machines | yes |
| `verdict` | every gate of the list ran, once, and passed | yes |
| `export` | builds the game, pack checks, security audit. On master skipped when the run that passed this content still has its build | yes |
| `ship` | saves the export; on master, itch | |

## Rules that keep it honest
1. **One list.** The gates are the shell in the `serial` job of `.github/workflows/export-game.yml`. `scripts/ci/gates.py` splits that text; nothing
   is copied. Add a gate there, as three lines like its neighbours, and it runs.
2. **Nothing gets lost.** `gates.py audit` fails when a line is in no part. `gates.py verdict` fails when a gate did not report.
3. **A pass is reused only for equal content**: the same git tree, leaving out `web/game/`, which CI writes. Doubt means the check runs.
   Master then also takes that run's build, so the build tag in the game names the train's commit, not always master's newest one.
4. **An import is reused per file, only for equal content.** Every other file is imported again.
5. **A gate that reads the clock runs alone** on its machine. The tool sees that in the test's code.
6. **Pictures for people do not belong in Godot's import.** `docs/`, `artifacts/`, `design/` and `work-notes/` carry a `.gdignore`.

## Fast, focused, full
```bash
python3 scripts/ci/gates.py run --only ep2_lake_trail_test
```
One gate, exactly as GitHub runs it (needs `GODOT_BIN`; `bash scripts/bootstrap-godot.sh` prints it). Give `--only` more than once for a few.
The full check is GitHub's: `ship.py ready` starts it. Do not run it on your own machine.

## A gate failed
1. The run's summary names it ("Gate failed: ..."). Run that one gate. Fix the cause, in the code or in the test that is wrong.
2. `expected N checks` while the log says 0 failed: the branch added checks; raise the number in `export-game.yml`.
3. It passes when run again: say so with both results and look for the clock or a race. Do not loosen it.

## What is slow, what fails
`python3 scripts/ship.py speed --days 2` measures from GitHub's runs: ready to live, the check, the first failure, waste.
`ship.py go` prints the short version. Seconds per gate: `python3 scripts/ship-metrics.py gates <run id> --write` refreshes `gate-times.json`,
which balances the parts. A wrong or missing number only makes a part uneven.

## Way back
Set `"mode": "serial"` in `ops/shipping/check.json`: the same gates in order on one machine. For a single run: start the workflow with `serial` on.
