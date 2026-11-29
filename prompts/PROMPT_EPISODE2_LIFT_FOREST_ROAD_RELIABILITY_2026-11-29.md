# Episode 2: lift → forest → quad exit → road/horses reliability pass (2026-11-29)

You are on GM-GAME, **Episode 2 (3D FPS)**, pinned Godot **4.3**, web export to itch. Main checkout `~/Documents/GitHub/GM-GAME`
(other sessions share it, so work in your own worktree). Standing founder rules apply and are **not** up for discussion:
always ship gate-green work to master without asking; never idle on CI, renders or pods; log to the Obsidian vault as you go;
never claim "fixed" or "live" without proof; no visual change the founder did not ask for.

The sequence: **lift ascent (Lil Blunt + Inferno) → forest entry → forest on foot → forest exit on Inferno's quad → post-forest
road / Dude's horses → optional return to the forest on foot or horseback.**

---

## 0. Session start (do these first, in this order)

1. Read the memory index and `gm-game-auction-heist-1129` (latest build, pack margins, pod state). Run `git fetch` and
   `git log --oneline -5 origin/master`. Baseline: LIVE build `2026-11-29-0cc8152`.
2. Create a worktree from `origin/master`, branch `fix/ep2-lift-forest-road-1129`, path `~/Documents/GitHub/GM-GAME-forest1129`.
   Trap: do **not** `cp -al` the main checkout's `.godot` (shared inodes, stale class cache). Copy it for real or re-import.
3. Make the run doc `docs/episode2-quality/lift-forest-road-20261129/README.md` and today's vault note
   `GM Game/Work Log/2026-11-29.md`. Write to both after every meaningful step.
4. **Runpod gate pod (required, this laptop cannot run the full import + gates):** load the repo skill `ep2-runpod-gate-pod` and
   follow it exactly. In short: load `runpod:runpod-mcp`, then `runpod:pod-deploy`. Run `list-pods` first (`2ctovlhajlrsxm` and
   `xw8jpdvnvbkwr2` are **not ours**, never touch them). Take the cheapest class in stock with at least 8 vCPU, using the skill's image,
   ports, 50 GB `/workspace`, CUDA 12.8, and `env.PUBLIC_KEY` from `~/.ssh/gm_pod_ed25519.pub`. Quote $/h in the same message as the
   create. This prompt counts as the founder's go. **Record the pod id in project memory immediately as OURS, "terminate when done".**
   Point the `gm-pod` Host entry at `ssh.direct` and run `POD=gm-pod tools/ep2_runpod/gate_pod.sh setup origin/master` in the
   background. Also start `runpod-credit-guard` on the pod. Keep working locally while it sets up.

## 1. Inspect and write down ownership (no code yet)

Read `.claude/context-manifests/default.md` + `shooter.md` first (repo rule). Load these repo skills **before touching their area**:
`ep2-interlude-chain` (lift → woods → quad chain), `ep2-living-woods` + `ep2-bear-awareness` (bears; walking behind Inferno must stay
silent, so that test must keep passing), `ep2-revisit-route-integrity` (**any edit to `src/episode2/session/world_routes.gd` or a room
boundary**; item 5 lives here), `ep2-no-blackouts` (chamber swaps), `gm-game-location-continuity` + `gm-game-transition-repair`
(founder's 2026-10-23 forest continuity / quad mount notes), `ep2-world-common-sense` (before calling any route/vehicle/enemy done),
`token-efficiency`, `ship-visual-proof`, `always-ship-live`.

Confirm each owner by reading `grep -n` hits and 40–120 line slices, never whole files. Start from these known owners:

| Concern | Start here |
|---|---|
| Lift ascent + any shrub/prop floating near it | `src/episode2/chamber/mine_lift.gd` / `.tscn`, `src/episode2/assets/mine_lift/`, gate `tests/ep2_lift_landing_test` |
| Forest entry light/env transition | `src/episode2/chamber/woods_quad.gd` (`_env_node`, `Environment` setup ~L340–440) and the lift→woods handoff |
| Rocks, fallen logs, quad vs log on the old logging road | `woods_quad.gd` (`ROCK_MODEL`, log placement, ride path ~L56), `src/episode2/actors/ep2_town_quad.gd` |
| Shrub rustle | whichever of the above spawns shrubs (grep `shrub\|bush\|undergrowth`) |
| Bear AI | `src/episode2/actors/ep2_bear_brain.gd` (already has `Aware { UNAWARE, SUSPICIOUS, INVESTIGATE, ALERT, SEARCH, DEAD }`, sight meter, `hear()`), personalities in `woods_quad.gd`, gates `ep2_bear_attacks_test`, `ep2_protected_woods_test` |
| Room routing, revisits, return to woods | `src/episode2/session/world_routes.gd`, `ep2_session_root.gd`, `docs/episode2-quality/full-audit-2026-11-17/AUDIT.md`, gate `tests/ep2_audit_1117_test` |
| Forest exit → road, horses, mount/dismount, facing | `src/episode2/chamber/ep2_stable_yard.gd` (`HORSE_FORWARD_YAW`, `_ride_from_yaw`, `mount_ready()`), `ep2_lake_road.gd`, `gold_town.gd` / `ep2_gold_town.gd`, gates `ep2_mount_alignment_test`, `ep2_stable_yard_test`, `ep2_horse_and_logan_test` |
| Music/ambience section changes | `src/episode2/audio/`, music handling in `woods_quad.gd` / `mine_lift.gd` / `lake_trail.gd`, gates `ep2_quad_music_test`, `ep2_runner_music_test` |

Items 5, 6 and 7 were specified before and may have regressed or never shipped. **Before re-implementing any of them, find the earlier
work**: `git log --oneline -S <symbol>` / `git log --all --grep` for crossfade, return path, mount yaw/facing; read
`docs/episode2-quality/town-lake-20261031/REVIEW.md` and `fix-pack-1027` notes ("equal-power quad music"). Restore the earlier fix if it
is correct. Otherwise say why it broke.

Write an **Ownership** table into the run doc with each item's file:line, its current behaviour, and its root cause.

## 2. Architecture proposal: write it, then proceed (do not wait)

Put a short proposal (one screen) in the run doc, then start building at once. Fit it to what already exists:

- **No file or folder moves.** Moving scripts breaks `res://` paths, `.import`/`.uid` files, the class cache, `ep2_extras.pck`
  streaming and CI's pinned test names. Add new pieces as small files next to their owners under `src/episode2/...`.
- **Section routing:** extend `world_routes.gd`, which already owns room boundaries and revisits. Do not build a parallel router.
  It should give one thin, data-driven description of sections (lift, woods_foot, woods_quad, road, stable/horses) with
  enter/exit signals. It must allow re-entering woods from the road, on foot or horseback. Mounting a horse or the quad must never
  unload, hide or block the road or return path. Reuse the existing session/save section state (`section.*` in the save) and do not
  add a second one.
- **State:** a small façade (or the existing session root) that holds section progress, vehicle ownership and mount state, per-bear
  awareness (read-only for others) and the current music bed. Systems talk through signals and never touch each other's internals.
- **Separation (hard rules):** collision/nav ≠ perception ≠ decision/movement; music/ambience is its own system; mount/dismount is its
  own state machine.
- Components + Resources + signals. No new inheritance trees and no god objects. Comment only where a comment prevents future damage.

## 3. Fix list (priority order, fix all seven)

1. **Lift: floating shrub.** Find the exact node. Parent it to the lift environment, ground it, or hide it for the ascent. Prove it with
   a capture from the ascent camera. Nothing may float.
2. **Forest entry lighting.** Replace the sliding/abrupt change with one continuous, grounded blend (Environment/fog/ambient/sun
   tween over a fixed time or distance, never per-frame snapping). It must look right in **gl_compatibility** (the web renderer).
3. **Rocks and fallen logs are solid.** Lil Blunt can't walk through them but can jump onto or over them. Same for logs. The quad
   must not pass through the log on the road: give it solid collision plus a natural drive-around, or a contact-gated "move the log" beat
   (see `ep2-contact-gated-prop-motion`). Use consistent collision layers/masks and nav obstacles, and check that no NPC, bear or
   scripted ride route now clips or gets stuck.
4. **Shrub rustle → bears, smarter bears.** Rustle volume and intensity scale with how fast Lil Blunt passes (walk < run < sprint;
   crouch quieter). Every rustle raises a `hear(at, radius, "rustle")` event through the existing bear hearing. **Extend
   `Ep2BearBrain`, do not replace it:**
   - add **smell** (wind/direction-aware, slow to build, leads to INVESTIGATE, never straight to ALERT),
   - peripheral or distant sight → SUSPICIOUS/INVESTIGATE only,
   - ALERT ("see and lock") only inside a close, frontal cone with line of sight,
   - footsteps and rustle → INVESTIGATE before chase.
   Keep the cost low: reuse `BEAR_ACTIVE_R` sleeping and throttle perception ticks. Rustle SFX: reuse existing woods audio or make one
   with `ep2-earshot-sfx`. **No paid generations** (Tripo/ElevenLabs/Meshy) in this pass.
5. **Return path + any horse.** After the quad exit, the player can go back into the woods on foot or on any horse. The road stays
   loaded and walkable after mounting Dude's horse, and Lil Blunt can mount whichever horse he picks. Restore the earlier solution if it
   existed. No one-off flag.
6. **Mount facing.** On mount, the rider's yaw equals the horse's yaw at that moment, with no forced turn (today it snaps ~180°; check
   `HORSE_FORWARD_YAW` / `_ride_from_yaw` and the mesh-forward vs logic-forward mismatch first). Mount/dismount animation and state must
   be solid, and dismount must leave the player beside the horse facing the same way.
7. **Music crossfade.** On section change, the new bed fades in slowly while the old one fades out slowly (equal-power, about 3–6 s),
   driven by the routing signal. No hard cuts, no double-start on re-entry, and it respects cutscene mute (`cutscene_music_mute_test`).

## 4. Proof and gates

- Every fix gets a headless check in the owning test, or a new `tests/ep2_lift_forest_road_test`: no floating node, rock/log
  blocks the capsule and the quad, rustle loudness ∝ speed, bear state transitions for each sense, road still present + traversable
  after mount, mount yaw delta < 2°, crossfade has overlap and no zero-gap. **If you add checks to a pinned test, bump its pin in
  `.github/workflows/export-game.yml` in the same commit.** Fix code, never loosen a gate.
- Run gates on the pod: `tools/ep2_runpod/gate_pod.sh test <names>` while you iterate, `tools/ep2_runpod/gate_pod.sh ci` before shipping.
  Read **every** `GATE_MISSING` / `GATE_ERRORS` / `GODOT_EXIT` line. "Not declared in the current scope" after a new `class_name`
  means `gate_pod.sh import`, not a code bug.
- Visual proof with `ship-visual-proof`: before/after shots through `gate_pod.sh shot` (gl_compatibility) for items 1, 2, 3 and 6, on
  one contact sheet per round. Anything else that changes on screen is a regression.
- Pack budget: extras pck had **~861 KB** left and main ~2.9 MB. Measure before adding audio or meshes, and trim only with proof that
  nothing visible changes.
- Token burn: work inline (no subagents), use sliced reads, and print filtered output (PASS/FAIL lines only). Background long runs and
  move to the next item.

## 5. Ship (no asking)

Update `STATUS.md`, run `bash scripts/ship-check.sh`, commit and push the branch, then `bash scripts/ship-to-master.sh` from the worktree (it runs `ci-gates-local.sh`) → `gh run watch` the master run for that SHA →
butler "Pushed to" line → `CHROMIUM_BIN=/usr/bin/chromium node scripts/live-itch-probe.mjs` reads the new build id (rc=2 = itch still
extracting, so wait). CI commits the build to master: merge before re-pushing and keep `--ours` on `web/game/index.html`. If a
classifier blocks the push, cite the standing "always ship" rule. If it still blocks, give the founder the exact `! ...` command.

Then **terminate the pod** (`delete-pod`, confirm 404 with `get-pod`), delete the `gm-pod` Host entry, read billing, and update memory
plus the vault.

## 6. Final report (only this, short)

1. Architecture added or changed (routing, state, separation), in one line each.
2. Files touched (paths).
3. Items 1–7: the exact change and the gate check or shot that proves it, one short paragraph each.
4. Risks and follow-ups, including anything not done and why.
5. Live build id, CI run id, pod minutes and $, and "NOT founder-verified".
6. **Founder hard-refresh steps** (Ctrl+Shift+R on the itch page, check the build id in the corner). Give one numbered route
   through the whole sequence, saying what to look at for each item. For 5/6 add the shortcut: F3 then F8 (Dude playtest preset spawns at
   the stables).

Ask a question only if the code leaves something truly ambiguous (for example, which horses count as "Dude's"). Otherwise decide, write
the decision in the run doc, and keep going.
