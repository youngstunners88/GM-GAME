# GM-GAME working agreement

For Logan's Lake or the installed Blender toolkit, start with `.claude/skills/ep2-logans-lake/SKILL.md` and `gm-blender-godot`. The founder's 2026-10-18 lake lock supersedes the older fishing/vesting wire spec. See `design/ep2/lake/IMPLEMENTATION.md` and the pinned all-file audit in `docs/research/blender-skills/`. RunPod GPU spending for this lake task is explicitly authorized (2026-10-19); use the configured `RUNPOD` binding, verify availability, record cost and clean up only task-owned resources.

On startup and after rate-limit gaps, use `.agents/skills/smokerealm-resume/SKILL.md` and `.agents/resume-checkpoint.json` to inspect intervening Claude/Codex commits before editing. Preserve concurrent work, load only relevant deltas, and save compact evidence with exact SHAs. Refresh master again before publishing.

Several builders push here at once (Claude in the cloud, Claude on the laptop, Codex). Before editing and again before publishing, run `bash scripts/ship-radar.sh` (read-only; see `.claude/skills/ship-traffic-control/SKILL.md`): it shows what itch serves, branches holding work missing from master, file collisions with your branch, and stale STATUS lines. Push a WIP `codex/<topic>` branch as soon as you start editing and at every milestone: laptop-only work is invisible to every other session. When a deploy lands, change your STATUS lines from "release candidate/verifying" to "LIVE on itch (master <sha>, deployed <UTC>)".

When several branches are ready together, one session acts as conductor and ships them as a single merge train (`.claude/skills/ship-conductor/SKILL.md`). If the owner or the conductor says a train is carrying your branch, do not run `scripts/ship-to-master.sh` for it: keep building, push to your own branch, and newer commits board the next train. Write `WIP` in the commit subject of anything that must not be boarded.

Read `CLAUDE.md` and `.claude/context-manifests/default.md` before changing this game, and find the task's row in `.claude/ROUTING.md` (search it with words from the request; new rows go there, not in `CLAUDE.md`). Preserve its existing gameplay contracts, title-screen lock, access controls and nonthreaded Godot 4.3 web export.

The owner reaffirmed standing push/master/deployment permission directly on 2026-10-23; do not ask again for normal GM-GAME releases. Platform approval review must still be respected and may be retried with that explicit authorization.

The owner explicitly authorizes completing GM-GAME work through commit, push and verified deployment to https://youngstunners88.itch.io/smokerealm. Use `.agents/skills/smokerealm-ship/SKILL.md`; do not stop at a local asset or pushed branch. A later instruction to pause or review takes precedence. Preserve concurrent master changes and never force-push production.

For Episode 2 Bull/hideout work, use `.agents/skills/smokerealm-episode2-art/SKILL.md`. Blender on the owner's PC is authorized. Verify actual gameplay-camera renders against the supplied references, including animation and hand props. Use Jev for difficult measured tradeoffs when configured; document unavailability and continue useful work if it is not. Never invent a Jev response or request secrets in chat.

For the personal armory, bear routines/awareness, corpse loot/arrows, Inferno stealth/panic, surface checkpoint, or mountain quad escape, start with `.claude/skills/ep2-living-woods/SKILL.md` and `design/ep2/LIVING_WOODS_CONTRACT.md`. Preserve Claude's current world foundations. Both Jev and Microsoft Decision are requested for convention/tuning advice; record returned evidence or actual unavailability. Skills-only preparation does not claim implemented gameplay or require a new game export.

For stiff/static Bull or bear movement, mismatched clips, rifle/bow/book/quad grip, or the founder's guided-video transcript, start with `.claude/skills/ep2-character-performance/SKILL.md`. Its component skills separate guide/appearance planning, rest-aware retargeting, independent prop contacts and whole-clip Godot evidence. The archived transcript and adaptation live in `design/ep2/motion/`. A video character swap does not supply a game skeleton or prove a grip.

For Jev / TypeSafe / Jev 1.14 image reviews and efficient decision routing, use `.agents/skills/smokerealm-jev/SKILL.md`. The user-selected default is direct TypeSafe with its configured key; OpenRouter remains an explicit compatibility route with its own credential. Historical 1.13 text-only tests do not define newer capabilities. Preserve explicit transport/control evidence boundaries.

Owner reaffirmation (2026-10-28): always commit, push and ship completed game changes in the same session, then verify the public BUILD. This supersedes the earlier draft-only publishing hold in this chat. A future explicit hold still takes precedence.

## Shipping (Codex, Claude and opencode alike)
When a change is finished and verified: commit, then `python3 scripts/ship.py ready`. That pushes your branch and marks it. Start the next build straight away; do not run `scripts/ship-to-master.sh`. New commits on the branch need a new mark, `hold` takes the mark off, and a HELD branch is yours to fix. Unsure what to do: `python3 scripts/ship.py go`. Start each build with `python3 scripts/ship.py job "..."` (`ops/shipping/BRIEF.md`) so another account can finish it after a usage limit. Map: `ops/shipping/README.md`.

## Episode 2 navigation
After reading applicable instructions, open [START-HERE](docs/repository-intelligence/START-HERE.md) and run `python3 scripts/repo_locator.py TOPIC`. Trace only the relevant runtime callers, assets and skill. Make a focused change, run the affected scenes, check that play remains possible and update the issue, verification and system records when behavior or paths change.
