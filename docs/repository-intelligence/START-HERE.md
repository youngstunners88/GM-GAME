# Repository intelligence: start here

Short maps that save a search. They point at the project's own rules and never replace them.

| You need | Open |
|---|---|
| The files and skills for a request | `python3 scripts/find-route.py <two or three words>` (searches `.claude/ROUTING.md`) |
| Which file owns a system, and its check | `SYSTEM-MAP.md` |
| Where a place stands in the world, and who draws it | `WORLD-LANDMARKS.md` |
| Which model, voice and mouth a character has | `CHARACTER-REGISTRY.md` |
| Whether a fault was already repaired, and what caused it | `ISSUE-REGISTRY.md`, then `docs/founder-feedback/` and `STATUS.md` |
| The rules of an area | `src/episode2/CONTEXT.md`, `src/CONTEXT.md`, `ops/CONTEXT.md` |
| Skills | `.claude/skills/route-*/SKILL.md` list every skill by group; a skill lives at `.claude/skills/<name>/SKILL.md` |
| Assets | Episode 2 art and sound: `src/episode2/extras/` (streamed pack); voice lines and texts: `assets/town-audio.json`, `assets/audio-manifest.json` |

## Verify
- One check as GitHub runs it: `python3 scripts/ci/gates.py run --only <test name>`. The list with the pinned results is `.github/workflows/export-game.yml`.
- Pictures: `xvfb-run -a <godot> --rendering-driver opengl3 --fixed-fps 60 --path . res://tools/ep2_shots/<scene>.tscn -- out=<dir>`. Look at them: a passing check is not a picture.
- Scripts that name each other compile in one load step and freeze the entry: `python3 tools/freeze_sweep/script_order.py --check`.
- Comments in `src/`: `python3 scripts/check-comment-poison.py --diff origin/master`. Hand over: `python3 scripts/ship.py ready`.

## Upkeep
Change the row in the commit that changes the file it names. A row that names a missing file is worse than no row.

## GM-GAME | Episode 2
Lil Blunt Adventure is a Godot 4.3 GDScript game with a web export and optional streamed extras. Start at root AGENTS.md. Run `python3 scripts/repo_locator.py axe` or use hud, auction-house, world-building, lip-sync, npc-dialogue or skills. The curated [system map](SYSTEM-MAP.md) is the index. Edit it when paths change, then run `python3 scripts/repo_locator.py --refresh` to check against the current checkout. Each query rebuilds its inventory locally. Filename candidates are unverified.

Use a checkout with src and tests present. From root with Godot 4.3 on PATH, run `godot --headless --editor --import`, then `godot` for src/ui/main_menu.tscn or `godot src/episode2/ep2_entry.tscn`. Run `godot --headless tests/ep2_repair_test.tscn`. For visual checks see [verification](VERIFICATION.md). Review EXPORT.md and `bash scripts/export-web.sh` for local web export with matching templates. Keep generated web/game, .godot, dependencies and imported caches out of source searches.

Follow [geography](WORLD-LANDMARKS.md), [characters](CHARACTER-REGISTRY.md), [assets](ASSET-INDEX.md), [skills](SKILL-REGISTRY.md) and [issues](ISSUE-REGISTRY.md). This index covers the affected Episode 2 systems. Room coordinates are local, borrowed visuals can outlive a room's active turn, and optional resources can arrive after setup.
