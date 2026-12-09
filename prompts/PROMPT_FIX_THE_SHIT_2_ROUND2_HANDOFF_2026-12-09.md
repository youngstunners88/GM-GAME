# FIX THE SHIT 2, round 2: session handoff (2026-12-09)

Paste this whole file as the first message of the new session. It replaces nothing. The round-1 entry
`prompts/PROMPT_FIX_THE_SHIT_2_2026-12-09_BUILD_SESSION.md` and its router skill
`.claude/skills/ep2-fix-the-shit-2-1209/SKILL.md` still hold every rule. Read both first, then
`.claude/context-manifests/default.md`.

## Where things stand
- **Round 1 is LIVE** in build `2026-12-09-0bcece1` (master `0bcece15`; itch deploy 2026-12-09 20:01 UTC; butler logged
  "Pushed to https://youngstunners88.itch.io/smokerealm"). STATUS.md marks it LIVE, not founder-verified.
- Per-item findings, before/after boards and gates are in `docs/founder-feedback/2026-12-09_fix_the_shit_2/findings/`.
  Read `G<n>.md` before touching an item.
- Start: branch from current master, `git merge origin/master`, one worktree per job (`parallel-session-build`).

## Founder answers received after round 1 (2026-12-09, verbatim)
> "G7 horses, yes no selection just mount the on the player chooses. Any horse can get mounted. Borchardt is "the real
> version"? Don't know what that means. the Armory, the Sharps lesson Was never fixed."

### G7 horses: CONFIRMED. Nothing to build.
- No selection screen. Lil Blunt mounts whichever horse he walks up to. Any horse can be mounted, and it keeps its own coat.
- Round 1 already does this. Gates:
  - `tests/ep2_one_horse_one_world_test` (22 checks)
  - `tests/ep2_lift_forest_road_test` ("mount_candidate works for any horse")
- Close Q-G7/Q-G6 in `findings/founder_questions.md` as answered, and keep both gates.

### G3 Borchardt: the founder does not recognise the phrase. Show, do not guess again.
- The phrase "I want the fucking real version" is from the playtest notes in
  `docs/founder-feedback/2026-12-09_fix_the_shit_2/FIX_THE_SHIT_2.md`, under image1.
- Round 1 read it as "the founder's own model, not the Tripo improved one":
  - First person now uses `showcase/borchardt_held.glb`, the founder's C93 closed in Lil Blunt's glove.
  - It is set to the Remington's first-person length.
  - Board: `findings/g3_borchardt_ab.jpg`.
- Next step: send the founder that board, image1 and a fresh in-game capture side by side
  (`tools/ep2_shots/weapon_consistency_shot.tscn`). Ask one plain question: "Which of these do you want in Lil Blunt's
  hand?" List the four files we have:
  - `borchardt_c93.glb` (Tripo)
  - `showcase/borchardt.glb`
  - `showcase/borchardt_held.glb` (now in game)
  - `meshy/borchardt.glb`
- Change nothing until he picks. If he says the gun looked fine and the hand was the problem, the round-1 fix stands.

### THE PRIORITY: the Armory Sharps lesson. "Was never fixed."
This is G2 ("Rich is still spastic") in the one scene the founder plays: Rich & Utah's Armory, when Rich introduces the
Sharps (`src/episode2/actors/ep2_armory_intro.gd`). Round 1 fixed a different twitch (Rich flashing Greet/Counter for one
frame at waypoints in his free walk, `ep2_armory_brain.gd::_walk_leg`). It did **not** fix the lesson.

What we know:
- `tests/ep2_rich_everywhere_test` records the intro phase but exempts it (`F4_OWNED := ["intro"]`, printed as `[INFO]`).
  Two defects print on every run, on master:
  - a **4.6 cm arm step at `Stage.SHARPS_SETDOWN`**;
  - **one head reversal at `Stage.SHARPS_BACK`**.
- F4's own gate `tests/ep2_rich_jitter_test` passes. **It is too lax, or it measures the wrong thing**: the founder still
  sees it. Treat that green as worthless until it fails on the founder's twitch.
- `Ep2SharpsCase._install_ik` installs `Ep2PoseInertia` and a 200 deg/s turn cap on Rich when the shop is built. Lead:
  the IK/inertia fighting the clip at the set-down and the turn-back.
- Round 1 tried these and measured no gain (do not repeat without a new reason):
  - skipping the Counter clip start;
  - a longer Counter blend;
  - a 180 deg/s town cap;
  - pose inertia at town build.

How to do it (skills: `ep2-bone-jitter-probe`, `ep2-spatial-fit-proof`, `see-it-yourself`, `ep2-armory-guns`,
`ep2-character-performance`):
1. **See it first.**
   - Capture the whole lesson through the player camera at 30 fps, frame by frame. Start from
     `tools/ep2_shots/g2_clip_seam_probe.tscn` and the armory shots.
   - Make a contact sheet around SHARPS_SETDOWN, SHARPS_REACH and SHARPS_BACK.
   - Find every frame where his arm, head or body steps. Write each with its frame number in `findings/G2_round2.md`.
2. **Trace the writers.**
   - Log, per frame, which code sets each of these: clip / `play_clip` / `hold_clip` / `direct_here("Counter")`, the IK
     targets, `Ep2PoseInertia`, and the facing/turn cap.
   - The round-1 Greet bug was a one-frame clip flash, so look for the same pattern here first.
3. **Fix at the writer**, then make the intro phase of `ep2_rich_everywhere_test` strict:
   - remove the `F4_OWNED` exemption;
   - per-frame bone step and head-reversal limits that fail on today's master.
   - Mutation-check: the gate must fail on master and pass on the fix.
4. Before/after board (the same frames) in `findings/`, then ship.
5. The founder said "never fixed", so the done bar is frame-level: no arm step, no head reversal, nothing that reads as a
   twitch in a capture. "Tests green" is not enough.

## Still open from round 1
- **G9, bears "movements are trash".**
  - Round 1 fixed alert (grass rustle -> ALERT, a sleeper wakes and attacks) and viciousness (charge, faster swipes),
    gate `ep2_vicious_bears_test`.
  - Movement is untouched: Q-G9 asks whether it is the run (feet sliding, stiff), the turning, or straight-line pathing.
  - If no answer comes, capture a charging bear frame by frame and fix what you can see (`ep2-character-performance`,
    `ep2-vicious-bears`).
- **G10, pressure level** (Q-G10): three ridge guns at once at the last gate. Wait for the founder.
- **G5**: not reproduced (every route reaches the auction gate). Q-G5 asks for a clip.

## Traps learned this round (each one cost a CI cycle, about 40 min)
- **Pack headroom is about 0.6 MB.**
  - `index.pck` is 198,620,816 B against the 199,229,440 B gate. Master had been within 19 KB.
  - Measure locally, with no export templates needed (about 80 s):
    1. copy the preset heredoc out of `.github/workflows/export-game.yml` into an untracked `export_presets.cfg`;
    2. run `godot --headless --path . --export-pack "Web" <scratch>/index.pck`;
    3. run `python3 tools/ep2_forge/pck_report.py <pck>`.
  - Any trim goes through `ship-visual-proof`, including the texture probe.
- **One frame of a room's walk-in must stay under 60 ms** (`ep2_cargo_hill_test`).
  - Never load a GLB or cut a mesh in a room's `setup()`.
  - Add it to `_build_steps()` instead (see `Ep2HammerLoadout.warm_sharps`).
- **The lake trail has 4 riders now** (`LakeTrailChamber.RIDER_SPECS`, indices 18+).
  - Never pick bandits by `i % 5`; use `b["role"]` / `b["rider"]`.
  - Crew = `BANDIT_SPECS.size() + RIDER_SPECS.size()`.
- **Some tests need CI's exact flags.**
  - `ep2_day88_dock_test` and `ep2_rich_everywhere_test` use `--fixed-fps 30`.
  - Without it, or run 4-wide, they fail spuriously.
  - Read the test's line in `export-game.yml` before calling a red real.
- **`Ep2TownFolk.set_pose` now switches pose meshes only.** A mesh parented under a pose mesh, like a held prop, follows
  its pose's visibility.
- **Sweep before pushing.** Run every test that greps the systems you touched, locally, solo or 4-wide with the CI flags.
- **Shipping.** When CI is green on the exact head, use `scripts/ship-to-master.sh --gates '<ep2-ship-gate-traps §6>'`.
  Say "live" only after butler's "Pushed to" line.
