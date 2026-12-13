# Session prompt: FIX THE SHIT 3, round 2 (Waves B and C)

Paste this whole file as the first message of a fresh session. Open the files in the order given; do not search the whole repo.

You continue the founder's **FIX THE SHIT 3** notes (H1-H13) for Lil Blunt Adventure, Episode 2 (Godot 4.3, first-person Western
shooter). Round 1 did Wave A (H8, H3, H6). You do Waves B and C. The founder is angry: three of these were asked for before, so

- **A passing gate is not proof. A capture from the player's eye, on the real session path, on the web renderer, is.**
- **Change nothing he did not ask for.** If a fix touches something visible he did not mention, keep it identical on screen (before/after).
- **Never force a choice on the player** (H6 is now a rule for everything: nothing but his own key changes the gun in his hands).
- **Always commit, push and ship** (`always-ship-live`). Say LIVE only after master's CI deploy to itch is proven.

## Read first (nothing else until an item needs it)
1. `prompts/PROMPT_FIX_THE_SHIT_3_2026-12-12_BUILD_SESSION.md`: the full item list, bars and skills per item. It is still the spec.
2. `docs/founder-feedback/2026-12-12_fix_the_shit_3/FIX_THE_SHIT_3.md` (his words) and the four images in `images/`.
3. `docs/founder-feedback/2026-12-12_fix_the_shit_3/findings/WAVE_A.md` (what round 1 found and how) and `founder_questions.md`.
4. `.claude/context-manifests/default.md`, `STATUS.md` lines 1-8, `.claude/skills/ep2-world-common-sense/SKILL.md`,
   `.claude/skills/ep2-fix-the-shit-1206/SKILL.md` ("The repeat method"), then per item only the skills its row names.

## State at hand-over (verify, do not assume)
- Wave A is commit `ea115cfe` + a test-fixture fix on branch `claude/character-animation-combat-761dd5`. First check whether it
  reached master (`git log origin/master --oneline | head`, STATUS "LIVE"). If not, ship it first (`scripts/ship-to-master.sh`; with
  `--gates` only on a green CI run of your exact head, see `ep2-ship-gate-traps` section 6).
- CI export job cap is 75 min (runs were 56-60 min before the new gates). Watch it; if it creeps up, split long gates, do not delete.
- New pinned gates: `ep2_lake_exits_test` (83 checks), `ep2_no_forced_swap_test` (12 checks, ~4 min). Do not break them.

## Machine (this laptop, not a cloud container)
- Godot: `.godot-cache/Godot_v4.3-stable_linux.x86_64` (symlink to `/home/kofibeatz/GM-GAME/.godot-cache/...`). A new worktree has no
  import cache: copy one with `cp -a --reflink=always <other worktree>/.godot .godot`, then copy the gitignored `*.import` sidecars
  (`git -C <other> ls-files --others --ignored --exclude-standard | grep '\.import$'`) or run one `--import`. Without the sidecars
  every PNG reads as "non-existent resource".
- `/tmp/gm-godot.lock` is shared with other sessions' gate batteries; imports wait behind it.
- **Captures: `xvfb-run -a <godot> --rendering-method gl_compatibility --fixed-fps 30 ...`** (Xvfb is installed now; skill
  `ep2-virtual-display-captures`). Never open Godot windows on the founder's desktop. 7 GB RAM: one heavy Godot at a time.
- Boards: ImageMagick (`magick`, font `/usr/share/fonts/noto/NotoSans-Bold.ttf`), ffmpeg for frame strips. No PIL.
- Vault: `/home/kofibeatz/Documents/GitHub/GM-GAME/GM Game/` (Work Log/<date>.md, Work Log.md, Projects/Fix The Shit 3.md).

## Tools round 1 left you
- `tools/ep2_shots/fts3_capture.gd` (`mode=h3|h8|h6 out= tag=`): the real session hosted in a 1194x596 SubViewport (itch embed
  size, HUD included). Add a mode per item; keep the same pattern (`_session`, `_frame`, `_save`).
- `tests/ep2_ridge_bot.gd`: a scripted ridge player (walks overlook to overlook, launches the Shipment, shoots the nearest live threat
  aimed down the sights with the gun already in hand, `idle = true` never fires). With the Remington it clears all 3 gates in ~240 s.
  `tools/ep2_shots/ridge_bot_probe.tscn -- secs= gun=` prints the run each second. Use it for H12's "scripted shooter wins, idle
  loses" and the threat time-series.
- Drive rooms the way the gates do: `Ep2SessionRoot.new()`, `configure(Episode2Tracks.LEGS, true)`, `start_playtest(...)` or
  `_chain_id` + `_enter_chamber()`, then per frame `s.step(dt)`, `s.world_routes.tick(s, dt)`, `await get_tree().process_frame`,
  and `set_physics_process(false)` on the active room so nothing double-steps. Use a clean armory
  (`armory.restore(Ep2ArmoryState.new().snapshot())`) when a check depends on what is in his hands: CI's shared save is not empty.

## Order of work
**Wave B (repeats): H13, H10, H2. Ship them together as soon as proven.**
**Wave C: H4 + H5 + the Shipment push (one job: the Logan scene), H12, H11, H9, H7, H1.**

## Leads round 1 already has
- **H12 (ridge too cyclic):** the bot's log shows zero threats 75-105 s and 135-180 s of a run, between gates. `river_cover.gd` `WAVES`,
  `_begin_gate`, `_tick_run`. `_resupply` only refills the Sharps: since H6 he may hold any gun there, so resupply what he holds.
- **The Shipment push (H6 + H11):** `logans_lake.gd` `_advance_cargo_shot` locks control 7.5 s (a 1.4 s push in a scripted near-eye
  camera, then a cut-away to the outflow). The founder's "no pause transitions" may mean this (Q-H6). Make it his own eye, his
  arms on the crate (H11), control back when the push ends; the crate drifts on in the world. Keep the H6 gate green.
- **H4/H5:** walking within `GREET_R` of Logan starts `INVESTIGATE` on its own; mounting is refused while he talks. Three LOGAN-only
  lines in `LINES`. The H5 bar: the word "liquidity" only in the last line, still understood; voice every line (no subtitles).
- **H13:** `ep2_hammer_loadout.gd` line ~61: a Winchester man is drawn only if the streamed rifleman is mounted; prove on the web build.
- **H7:** the stray post on the scoped Sharps (image h4) - find the node first, remove it there only.

## Per item, done means
A gate under `tests/` pinned in `.github/workflows/export-game.yml`, mutation-checked; a player's-eye board in
`docs/captures/fix-the-shit-3/<item>/`; a STATUS.md entry (newest first, "not founder-verified"); open questions in
`findings/founder_questions.md`. Gates that pinned old behaviour are moved to the new intent, never deleted.

## Final reply to the founder
Short: one line per H-item (done + board path, or open + the one question), the LIVE build tag, and the model-advice line.
