# New Fixes 2026-11-29 — Session A of 3: rollback, economy, hits, text, audio, video

You are fixing part of the founder's "New Fixes" report. Sessions B (characters, rigs, spatial fit) and C (town
buildings, routes, auction) run in parallel on their own branches. **Do only the items below.**

## Before you start
1. `git fetch origin master && git merge origin/master` (parallel-session rule). Read `CLAUDE.md`, then
   `.claude/context-manifests/default.md`. Load only what each item names.
2. Read the founder's report and look at his screenshots: `docs/founder-feedback/2026-11-29_new_fixes.md`
   (images in `docs/founder-feedback/2026-11-29_new_fixes/image01..18.jpg`).
3. Apply `.claude/skills/ep2-world-common-sense/SKILL.md` and `see-it-yourself` to every item: capture it
   broken first, fix it, capture it fixed. Do not call an item done from reading code.
4. **Shipped check (done 2026-11-29):** all branch work up to today is already on master. Only one 2026-11-11 commit
   (`7e5e9fbb`, `ep2/bugfix-2026-11-10-superagent`) never merged. Nothing in this session's list is sitting unshipped
   on a branch. These bugs are in master.

## Items

### A1. Dying rolls back everything to the checkpoint, in both episodes (founder: "create skills for this")
Founder: dying on Inferno's quad must bring back the forest music, not keep the driving music. Points and BTC earned
since the checkpoint must go back to what they were. Blood and bodies must reset too. This applies to every part of
Episode 1 and Episode 2.
- Evidence: `src/episode2/chamber/woods_quad.gd` `_retry_from_surface()` (~L2923) restores the armory snapshot, bears,
  arrows and the quad. It does **not** restore the music: `Ep2SectionMusic.enter(self, MUSIC, QUAD_MUSIC_FADE)` at
  ~L1534 switches to Deep Mining 3 on mounting, and nothing switches it back. It does not restore the purse either
  (`GameManager.tally_bear` ~L2747, and the 0.5 BTC per bear kill reward from 2026-11-25). Blood from
  `src/episode2/fx/ep2_blood_fx.gd` (`stain`, `pool`) is left behind.
- Other retry and checkpoint sites to cover: `river_cover.gd`, `gold_town.gd`, `lake_trail.gd`,
  `ep2_session_root.gd`, `logans_lake.gd`. For Episode 1, cover `src/level/level_base.gd` and
  `src/autoload/game_manager.gd` (checkpoint, coins, score).
- Build: one checkpoint snapshot taken when the checkpoint is reached. It holds the purse for every token, score,
  coins, kill tallies, hearts, ammo, and the music section and track. Every retry restores the whole snapshot at once.
  Put blood, corpses, decals and shell casings under one attempt-scoped node that is freed on retry.
- Skill: create `.claude/skills/checkpoint-rollback/SKILL.md` covering both episodes, the snapshot contract and the
  trap list. Extend `ep2-encounter-checkpoints` to point at it.
- Gate: a headless test that earns BTC, kills a bear, mounts the quad and dies, then asserts that the purse, tallies,
  music track, blood count and corpses match the checkpoint. Add one more case for Episode 1.

### A2. Automatic Dude buds at the lake
When the lake bears or the men take all of Lil Blunt's health and he holds Dude's buds, one bud is used automatically
(full heal, with a cue) instead of a death. Today the bud is manual only: `ep2_fps_hud.gd`
`chill_bud_requested`, `GameManager.chill_buds_unlocked`, skill `ep2-tabs-healing` and
`ep2-world-presence-and-consumables`. Put this in the shared heart-loss path so that it covers the lake, the ridge and
the river men, not only one room. Write a test for it.

### A3. Price the weapons properly in ETH
ETH is not worth the same as BTC. `Ep2ArmoryState.SHOP` (`src/episode2/chamber/ep2_armory_state.gd` ~L68-88) has one
integer `price`. `ep2_armory_shop.gd` (L557, L567, L604, L852) compares that same number against whichever token is
tendered, so 3 BTC and 3 ETH buy the same gun.
- Add per-token pricing from one exchange-rate table. Use fixed game rates, documented, roughly the real BTC:ETH
  ratio. No live price feeds. Never hardcode addresses (`config.json` rule). Show the right figure on every tender
  button.
- Follow `goldmine-economy-invariants` and `ep2-crypto-purse`. Check that the ETH Lil Blunt can earn by that point
  still buys what the story needs; the gate items (`river_gear`, the Sharps) must stay affordable.

### A4. Rich must not repeat "It never comes cheap…"
`town_trade_06` (`src/episode2/audio/town_voice_bank.gd:319`) is queued by `gold_town.gd:1237` after every non-gun
purchase, and the founder hears it again when Lil Blunt steps off the Gatling. Trace every path that queues it. It
should play at most once per visit, or rotate with other recorded lines, and it should never play on leaving the
Gatling.

### A5. The ground shows damage when shot, for every weapon, especially the Gatling
`gold_town.gd` `_on_gatling_trace` (~L1004) only forwards to `_law.gatling_round`; there is no ground response.
`src/episode2` has no shared impact system (only blood fx and the runner).
- Build `Ep2Impacts`: a dust or splinter puff for each surface (sand, dirt, wood, stone, water, metal) plus a lasting
  bullet hole or scuff decal. Pool and cap them for web performance.
- Hook it into the one shot and trace path of every weapon: viewmodel guns, the Gatling, arrows, the Sharps. Cover
  every Episode 2 chamber. The decals belong to the A1 attempt node, so they reset on retry.

### A6. The pickaxe ("the axe") damages whatever it hits (founder: build or upgrade the logic skill)
The pickaxe is the always-available melee (`ep2_armory_state.gd:13`). Today only gunfire breaks glass
(`ep2_town_law.gd:435` -> `ep2_town_glass.gd break_pane`).
- Route melee hits through the same damage logic as bullets. Windows shatter. Bottles, lamps and crates break.
  Planks and posts take gouge decals. Signs and posters tear. People and animals react as they would to gunfire.
- Skill: create `.claude/skills/ep2-hit-reaction-logic/SKILL.md`. It holds one table of material × weapon -> response,
  and the rule "whatever is struck reacts as in the real world". Link it from `ep2-world-common-sense`.
- Test: a pickaxe swing at a town window breaks the pane; a swing at a bottle breaks it.

### A7. Wanted board posters flicker on and off (founder asked for this fix builds ago)
Likely root cause, found by measuring: `src/episode2/extras/town/posters/town_posters_builder.gd` `_notice_board`.
The plank box is centred at z = 0.04 with depth 0.06, so its front face is at **z = 0.07**. `BOARD_BILLS`
(`ep2_town_posters.gd` ~L56-58) sit at z = 0.07 / 0.075 / 0.08. The 0.07 bills are exactly coplanar with the board
(z-fighting), and the others are 5-10 mm in front, which shimmers at 15-30 m. Alpha scissor with mipmaps can also eat
the torn edges at distance.
- Fix: put the bills at least 1.5-2 cm in front of the board, or give them a sorting offset. Audit `WALL` (z 0.02-0.04
  against the facades), the Armory backing and the jail board for the same problem.
- Prove it: take a slow dolly capture at 5, 15 and 30 m and check frame-to-frame differences on the poster pixels
  (images 05 and 06).

### A8. The stats board goes against the building wall, in the wanted board's materials
`src/episode2/chamber/ep2_stats_board.gd` stands free at saloon-local `AT (-8, 0, 2.6)` with its own look (image04).
- Mount it flat on the saloon's (or the nearest) wall. Build it from the same timber, plank and shingle-cap materials
  as `_notice_board`; share one builder function so the two cannot drift apart.
- Keep the "View live stats [E]" prompt reachable. Keep its collision circles correct.

### A9. On-screen text must be readable, fit the screen, and use a Western font
Image11: the "RESERVE. Stone and iron, sealed shut..." placard text runs off both edges of the screen.
- Make one Episode 2 theme. Use a display face for titles and a readable Western serif for body text. Fonts already
  in the repo: `src/episode2/assets/weapons/armory/western_bookman.otf`, `tools/ep2_forge/fonts/Rye-Regular.ttf`,
  `HoltwoodOneSC-Regular.ttf`, `OldStandard-*.ttf`. Check each font's licence before shipping it.
- Every Episode 2 HUD label (objective line, toasts, placard reads, prompts, shop) must autowrap, have a max width,
  and stay inside the safe area.
- Prove it with captures at 1280x720, 1920x1080 and 540x900 portrait.
- **Do not touch the locked title-screen files** (`scripts/front-page-lock.sh list`).

### A10. "Take the crank" lingers on screen
Image13: the prompt stays after Lil Blunt leaves the Gatling. Make each prompt owned by its source, so it clears when
he leaves range or the beat changes. Look for the same bug on other `[E]` prompts.

### A11. The cheering still sounds robotic (founder has asked many times)
Files: `src/episode2/extras/audio/town/crowd_cheer.ogg`, the auction crowd in `extras/auction/spectacle.gd` and
`heist.gd`, and the post-draw celebration in `ep2_town_people.gd`.
- First run `git log` on these files and on `tools/ep2_audio` to see what was tried before and why it still sounds
  synthetic.
- Replace it with real recorded crowd audio (CC0 or properly licensed), or with layered individual human recordings
  with varied timing and pitch. No TTS and no synthesis.
- Before replacing anything, listen to it: render a spectrogram and compare it with a real crowd recording.

### A12. Episode 1 videos: Smoke Lounge pixelated, boss-defeat videos soft
Measured: `src/assets/video/smoke_lounge.ogv` is 1280x720 at about **1.1 Mbps** Theora. It was shrunk in `6df635c0`
(2026-09-06) to get the pack under itch's 200 MB limit. `cutscenes/stage{1,2,3}_boss_defeat.ogv` are 1280x720 at
1.5-2.0 Mbps.
- Find the founder's originals. Check git history before `6df635c0`, and `4114f89f` for the lounge video.
- Re-encode at high quality and serve the videos from a streamed pack if size is the limit (the ADR-0005 extras
  pattern).
- Check that the VideoStreamPlayer scales without a blurry filter.
- Skill: `smoke-lounge-video-replace`. Do not regress the itch pack-size gate.

## Done means
Each item has a before and after capture or a test, a STATUS.md entry, a vault log entry (`GM Game/Work Log/`), and
has gone through `scripts/ship-to-master.sh`. Say "live" only after the master CI deploy is proven (`always-ship-live`).
Files you share with sessions B and C: `gold_town.gd`, `woods_quad.gd`, `ep2_gold_town.gd`. Merge master again before
shipping, and keep both sides on any conflict.
