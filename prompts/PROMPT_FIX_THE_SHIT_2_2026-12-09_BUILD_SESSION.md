# Session prompt: FIX THE SHIT 2 (founder notes 2026-12-09)

Paste this whole file as the first message of the new session. Everything it names is already in the repo: you do not
need to search for where things are. Open the files it points to, in the order it gives.

---

You are fixing the founder's **FIX THE SHIT 2** notes (G1-G10) for Lil Blunt Adventure, Episode 2 (Godot 4.3, a
first-person Western shooter). He is angry because six of these ten were called LIVE before and he still sees them.
**A passing gate is not proof; a capture from the player's eye on the real play path is.**

## Out of scope (hard)
- The heist film (the founder is doing it himself): `src/episode2/cinematic/ep2_heist_film.gd`, `film/ep2_heist_film.ogv`,
  `tools/ep2_film/heist_film.json`, `auction_road.gd` `_tick_film` / `_on_heist_film_done`.
- The title screen (founder-locked). Every F-item from FIX THE SHIT 1 not reopened below.

## His words
`docs/founder-feedback/2026-12-09_fix_the_shit_2/FIX_THE_SHIT_2.md` (verbatim, 15 lines). Open
`docs/founder-feedback/2026-12-09_fix_the_shit_2/images/image1.png` before G3.

## Read first, in this order (and nothing else until an item needs it)
1. `.claude/context-manifests/default.md` (and `STATUS.md` lines 1-40 only).
2. `.claude/skills/ep2-fix-the-shit-2-1209/SKILL.md`: **the router for this job.** Item table, files with line
   numbers, leads, a delusional bar per item, the done rule.
3. `.claude/skills/be-delusional/SKILL.md`: how the bars were written. Hold them. If an item's bar reads tame, run
   `/be-delusional G<n>` before you start it.
4. `.claude/skills/ep2-fix-the-shit-1206/SKILL.md` "The repeat method" (G2, G4, G5, G7 are repeats of F4, F10, F9, F7).
5. Only when you reach the item: `ep2-shot-truth` (G8, G10), `ep2-one-horse-one-world` (G5-G7), `ep2-vicious-bears`
   (G9), `ep2-hammer-pursuit` (G10). They live in `.claude/skills/<name>/SKILL.md`.
6. Before shipping: `ep2-ship-gate-traps`, then `always-ship-live`.

## Start of session
- `git fetch origin master && git merge origin/master` on your branch. One branch per job if you split the work
  (`parallel-session-build`).
- Godot: `.godot-cache/Godot_v4.3-stable_linux.x86_64` (bootstrap per `ep2-ship-gate-traps` §1 if missing). Never commit
  `.import` churn from an `--import`.
- Captures: `xvfb-run -a ... --rendering-method gl_compatibility --fixed-fps 30` (the web renderer). Never `--headless`
  for anything that reads MultiMesh instances. CI runs `--headless`: gates test functions and plain nodes.
- Reproduce on the real session path: `Ep2SessionRoot.new()`, `configure(Episode2Tracks.LEGS, true)`,
  `start_playtest(Ep2Playtest.<SECTION>)`, then drive the rooms' own `step()`; let `world_routes.gd` do every hand-over.
  Pattern: `tools/ep2_shots/auction_handover_shot.gd`, `tools/ep2_shots/f9_session_ride.gd`.

## The ten items (detail and line numbers: the router skill)

| # | His point | Start in |
|---|---|---|
| G1 | Inferno's gun stays behind when he leaves Lil Blunt at the Sheriff | `ep2_bull_hero.gd` 112-133 (`top_level` rifle), `gold_town.gd` 2382 / 2416 / 2924 |
| G2 | Rich is still spastic | `tests/ep2_rich_jitter_test.gd`, `ep2_arm_ik.gd`, `river_cover.gd` carry/walk, `gold_town.gd` 759, 874-891 |
| G3 | Borchardt: "I want the real version" (image1, a cylinder on a C93) | `ep2_armory_gun_view.gd` `HELD` 53, 147-181; `extras/armory/showcase/borchardt.glb` (his) vs `borchardt_c93.glb` (Tripo) |
| G4 | Rich + Utah speak as soon as they hold the Shipment | `river_cover.gd` 143-153, `_tick_dock` 2868, `line_after_carry`; `tests/ep2_day88_dock_test.gd` |
| G5 | After mounting, the road to the auction is not the same; can't reach it | `ep2-one-horse-one-world` + `ep2-auction-road-f9` (F9 shipped today) |
| G6 | First mount morphs the topography (Dude -> forest road) | `gold_town.gd` 1751 `_resolve` -> `lake_trail.gd` 255-275 own floor, `world_routes.gd` `travel` |
| G7 | Picking a horse swaps it; mounting turns it brown; just mount | `ep2_stable_yard.gd` 121-126, 754-800 (`try_choose`, `_bring_to_rail`), 845 `"brown"` |
| G8 | A far bear only dies when you get closer | `ep2-shot-truth`; `woods_quad.gd` `_bear_hit_on_ray` 2650 |
| G9 | Bears: grass noise = instant alert; more vicious; real movement | `ep2_bear_brain.gd` `hear()` 189; `woods_quad.gd` `_tick_rustle` 2045 (ferns only) |
| G10 | Hammer's men: through rock, one rider, ridge Winchesters + Sharps, checkpoints, Day-88 pursuit | `ep2_hammer_loadout.gd` (`RIDGE` all WIN), `lake_trail.gd` 46-85, 467, 587; `river_cover.gd` 58-93, 1790-1860 |

## Order
1. G8 + G10's rock: one cause family (analytic hits with no solids; `intersect_ray` is used nowhere in `src/episode2`).
2. G7 -> G6 -> G5: the horse, the world at the mount, then the road after it.
3. G1, G4, G2: small, one gate each.
4. G3: his file, an A/B board, his choice if none of the three is a real C93.
5. G9, then the rest of G10: the AI work.

Ship each item when it is done; do not hold ten items for one push.

## Per item, every time
1. **Reproduce** on the real path. Capture or probe number in `docs/founder-feedback/2026-12-09_fix_the_shit_2/findings/G<n>.md`.
2. For a repeat, **trace why the last fix did not hold** (`git log -S`, the STATUS entry that called it LIVE).
3. **Fix the cause** at the writer, never the symptom.
4. **Gate** it (`tests/ep2_<name>_test.gd` + `.tscn`), pin `EP2_<NAME>: N checks, 0 FAIL` in
   `.github/workflows/export-game.yml`, **mutation-check** (revert the fix, watch it fail, restore). When an old gate
   pinned the behaviour he now overrules (G4 vs `ep2_day88_dock_test`), change it to assert the new intent and say so
   in the commit. Never delete a check.
5. **Prove** it: before/after at his view, JPG in `findings/` (never PNGs Godot would import).
6. **Ship**: `ep2-ship-gate-traps`, `always-ship-live`. Say "live" only after master's "Deploy to itch.io via butler"
   step is green and its log shows `Pushed to https://youngstunners88.itch.io/smokerealm`. Then STATUS.md (top, "not
   founder-verified", what he should now see and where), the router's state table, the vault log
   `GM Game/Work Log/<date>.md`.

## Questions for him
Only where his words leave a real choice (G3 if no file is a real C93; G7 if "a select feature" was meant literally;
G10 if "check points" means something other than the river gates and the trail ambushes): write them in
`findings/founder_questions.md` and carry on with the reading the router gives. Do not stop the session to ask.

## Rules that bite
- COMMON-SENSE (`ep2-world-common-sense`): a rock stops a bullet; a bear that is shot reacts; a horse does not change
  colour; the ground does not change when you sit on a horse.
- One world: no new teleports, no camera resets, no terrain swap at a hand-over.
- Streamed extras (`src/episode2/extras/*`) stay out of the main pack; the pack stays under 190 MiB; web export stays
  non-threaded.
- Every new or moved line is voiced; no subtitles (`ep2-speech-no-subtitles`).
- Do not put model IDs in commits or PRs. End every reply to the client with a one-line model recommendation.

Recommended model: Opus tier. Ten items across shot resolution, room hand-overs, AI and animation, six of them repeats
whose last fix has to be traced first.
