# Operations workspace

Here finished work travels to players and comes back as findings. Nothing in the game is built here.
Your role comes from `python3 scripts/ship.py go`. This page says which room to enter; open that room's page and no other.

| You want to | Room | Skill, only then |
|---|---|---|
| Ship a finished change | `ops/shipping/README.md`: `ship.py ready` and nothing else | `ship-lanes` |
| Fix a HELD branch, or a gate that fails | `ops/shipping/CHECK.md` | `ship-lanes` ("HELD branch"), `ep2-ship-gate-traps` for a gate you did not touch |
| Know why shipping is slow, what fails most | `python3 scripts/ship.py speed`, `ops/shipping/CHECK.md` | |
| Make a check, script or build step faster | `docs/performance/OPTIMIZATION.md` | `measured-speedup` |
| Change the check or the train itself | `ops/shipping/CHECK.md`, then the code it names | `be-superintelligent` for a big change |
| Add or repair a gate, hook or probe; "all checks passed and it still broke" | `docs/quality/HARNESS_AUDIT_2026-12-26.md` | `check-that-bites` |
| Mediate between the accounts, take over shipping | `ops/shipping/ORCHESTRATOR.md` | `ship-handover`, `account-shift` |
| Make sure the other account knows about a new tool or rule | | `account-sync` |
| "It is on master but I do not see it" | | `ship-gap-diagnosis` |
| Play the live build and judge it | `ops/playtest/CONTEXT.md` | `playtest-cycle` |
| Fix one fault from a playtest | `ops/playtest/FIX.md` | `quality-adjust` |
| Write a brief for another session | `ops/shipping/BRIEF.md` | |
| Ask another model | `ops/MODELS.md` | `ep2-model-routing` |

## The loop
build -> `ready` -> train -> check -> master -> itch -> playtest -> a brief per fault -> build.
Every finished check adds its time and its failures to the shared state. `ship.py go` names the slowest and the most often failing gate:
that is the next thing worth improving here.

## Good work here
- A number from real runs, before and after, for every claim about speed.
- The cause is fixed at its owner: the test that is wrong, the tool that let it through. No second script beside the first.
- No check is dropped, loosened or skipped to go faster.
- An attempt that failed is in `IMPOSSIBLE.md`, so nobody pays for it twice.
