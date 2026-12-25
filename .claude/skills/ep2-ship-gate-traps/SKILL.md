---
name: ep2-ship-gate-traps
description: What goes wrong between "the change works" and "master is live" in a cloud session, and how to get through it honestly - bootstrapping Godot for the local gates, .import churn, the cargo-hill frame-time gate failing only on a loaded container, old gates pinning the behaviour you were asked to change, the audio generator filling other sessions' missing lines, and shipping on a green CI run with ship-to-master --gates. Use before running scripts/ship-to-master.sh in a cloud container, and whenever a local gate fails that you did not touch.
argument-hint: "bootstrap | triage <gate> | ship"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Ship-gate traps (learned shipping F14, 2026-12-06)

## 1. Godot is not in the container
`scripts/ship-to-master.sh` needs `.godot-cache/Godot_v4.3-stable_linux.x86_64` (gitignored). Without it the script
refuses to ship. Bootstrap (about 50 MB):

    mkdir -p .godot-cache && cd .godot-cache && curl -sSL -o g.zip https://github.com/godotengine/godot-builds/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip && unzip -q -o g.zip && rm g.zip

Then one `--headless --import` (about 10 min the first time). Run long things with `run_in_background`; the full local
gate battery takes over 40 min here and the ship script's own run was cut off by a 2400 s `timeout`.

## 2. `.import` churn is not your change
Godot 4.3 rewrites `.import` files another session wrote with a newer Godot (e.g. `src/episode2/extras/auction/*.import`
loses `uastc_level`, `channel_remap`). Never commit that. `git checkout -- <those files>` after any local Godot run;
while a gate run is still going, `git update-index --assume-unchanged <files>` keeps the Stop hook quiet; undo it with
`--no-assume-unchanged` before shipping. New audio/texture files you add DO need their `.import` force-added
(`git add -f x.mp3.import`): the repo tracks them although `.gitignore` matches them.

## 3. `cargo-hill` fails locally, passes in CI
`tests/ep2_cargo_hill_test.tscn` "no frame of the walk builds anything" measures wall-clock frame time (limit
`MAX_FRAME_MS`). On a 4-core container under load it reads about 75 ms and fails, run after run; on GitHub's runner the
same commit passes. Do not loosen it and do not skip it. Show it is environmental: it passes in the PR's CI run on your
head, and your diff does not touch the walk. Anything else that fails locally is yours until proven otherwise.

## 4. Old gates that pin the behaviour you were asked to change
F14 broke two gates that asserted the old behaviour exactly: `ep2_tabs_ledger_test` wanted `ep2_vo_bear_down_1`,
`ep2_lake_trail_test` wanted the toast text "LIL BLUNT — GOT HIM!". Before shipping a behaviour change,
`grep -rn '<old id or string>' tests/` and update each check to assert the **intent** (one voiced kill line from the
category), never delete it. Say so in the commit message.

## 5. `scripts/generate_audio.py` generates every missing id, not just yours
Even with `--force <ids>`, it also fills any other manifest entry that has no file (another session's film lines, an
ambience). Afterwards `git status`, and delete the takes you did not mean to make. Pass only your ids, and record the
cost in the vault log.

## 6. Shipping on CI when only the container is the problem
The usual route is now `python3 scripts/ship-train.py ready`: the train lands on GitHub's checks and needs no local gates. The rest of this section is for `ship-to-master.sh`.

`ship-to-master.sh --github-actions-is-down --gates '<cmd>'` replaces the local battery. Use it only when the PR's CI `export` check is green on
your exact head and the only local failure is §3. The gate command must prove that:

    c=$(gh api repos/youngstunners88/GM-GAME/commits/<HEAD_SHA>/check-runs --jq '[.check_runs[]|select(.name=="export")][0].conclusion'); [ "$c" = success ] || exit 1
    extra=$(git diff --name-only <HEAD_SHA> HEAD | grep -v '^web/game/' || true); [ -z "$extra" ] || exit 1
    bash scripts/security-sentinel.sh

(the merge step pulls CI's own `web/game/` export commit in, which is why that path is allowed). Then follow
`always-ship-live`: wait for master's export run, check the step "Deploy to itch.io via butler" is success and the log
says `Pushed to https://youngstunners88.itch.io/smokerealm`, and only then write LIVE in STATUS.md.

## 7. Watching runs
Poll a specific run id (`gh api repos/.../actions/runs/<id> --jq .status`), not "the latest run on master": CI's own
export commit starts a second run and a loose poll stops on the wrong one.
