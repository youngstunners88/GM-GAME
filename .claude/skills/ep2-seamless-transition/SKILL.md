---
name: ep2-seamless-transition
description: Hand-offs between game modes (boss 3 -> Episode 2, and any future one) must be seamless - no blue wipe, no long freeze. Route them through the TransitionDirector autoload (prewarm early, go() later) and its state machine. TRIGGER on "takes forever to load", "blue screen", "transition", "loading", any new scene hand-off, any SceneRouter.load_scene into Episode 2 or another heavy scene, edits to transition_director.gd, claim_jumper.gd/bandit_boss.gd die(), or ep2_entry.gd access gate.
---
# Why it was broken (founder 2026-10-03)
Boss 3's win called `SceneRouter.load_scene(EPISODE2, DIAMOND)`. On web that is a SYNCHRONOUS `change_scene_to_file` behind the dark-blue DIAMOND wipe: the whole of Episode 2 (scene, ~40 GLBs, textures, audio, ep2_entry.gd compiling the whole runner = 450 ms+) was read and built in front of the player, then the Episode 2 access-code screen appeared.
# The rule
NOTHING HEAVY HAPPENS IN FRONT OF THE PLAYER. Heavy work hides behind a film, a death tween or the loading card.
# The system (`src/autoload/transition_director.gd`, autoload `TransitionDirector`)
States: `IDLE -> WARMING -> READY -> COVERING -> LOADING -> SWAPPING -> REVEALING -> IDLE` (signal `state_changed`, `progress`, `finished`).
1. `TransitionDirector.prewarm(path)` as EARLY as the destination is known (boss `die()`): loads the scene's dependency tree + the preset dirs (`PRESETS`) ONE resource at a time inside `BUDGET_MS` per frame, held in `_hold` (the cache only keeps referenced resources). Scripts/scenes (`gd/tscn/scn`) are held back in `_late` for the card.
2. `TransitionDirector.go(path)`: black-violet loading card (title, bar; never blue) fades in 0.22 s, finishes the warm-up with a moving bar, swaps from the loaded PackedScene (instant), keeps the card over the new scene's `_ready` for 3 settled frames, fades out 0.55 s. `StateMachine`: TRANSITIONING at the cover, PLAYING at the reveal; a failed swap `recover_from_transition()`s instead of soft-locking.
3. Earned entry: `GameManager.ep2_story_unlocked = true` (memory only) skips Episode 2's access-code screen for the story hand-off; the menu entry still asks (switch: `GameManager.EP2_STORY_BYPASSES_CODE`).
# Adding a hand-off
Add the destination to `PRESETS` (dirs, exts, files, title/subtitle), call `prewarm` when known, `go` when the player should leave. Never `SceneRouter.load_scene` into a heavy scene; never a wipe whose colour you have not looked at.
# Gate and proof
`tests/transition_director_test.tscn` (incremental warm, no frame over 250 ms in front of the player, states, StateMachine, card colour not blue, bosses route through the director). Real render: `tools/ep2_shots/transition_shot.tscn` (blue stand-in "level" so a blue flash would show). Measured with software GL: go -> finished 1.9 s, covered frames hide the 600 ms spike.
# Locked file note
`src/ui/main_menu.gd` is founder-locked: its Episode 2 button still uses SceneRouter. Route it through the director only with the founder's say-so.

# Update 2026-10-03 (evening): SEAMLESS MODE - the film's last frame is the cover (founder: "Lil Blunt in the cart in the video, then in the cart in gameplay, not blackness and loading")
**Measured first** (`tools/ep2_sim/handoff_probe.tscn`, software GL, pessimistic but relative): after everything is loaded, entering Episode 2 still costs ~330 ms (`ep2_entry._ready`) + a **~1.1 s first-draw stall** (shader compiles + texture uploads on the main thread; ~2.3 s on a slow run). Loading cannot remove it; drawing early can (draw every warmed model once, one per 0.3 s, in a hidden 64x64 SubViewport during the film: first draw 1.1 s -> 0.65 s, -41%).
**Simulated** (`tools/ep2_sim/simulate.mjs --jev`, record in `docs/ep2_transition_simulation_2026-10-03.txt`): A black card 3.2 s black | B freeze-last-frame + dissolve | C = B + GPU warm | D = C + compile scripts early | E = D + bridge shot. **Jev's choice (numbers only, text-only model): A 0.01, B 0.34, D 0.29, C 0.22, E 0.14, confidence 0.18 = UNCERTAIN**, i.e. "never A; simple B or D". Shipped: B + C + the script compile moved to the boss death tween (the part of D with no visible mid-film blip).
**How it works now:** `die()` -> `TransitionDirector.prewarm(EP2)` (models load and draw-warm during the death tween and the film). Death tween ends -> `await TransitionDirector.compile_with_bar()`: the scripts compile in the steps listed in `src/episode2/ep2_load_steps.gd`, one a frame, with the progress bar over the arena, before the film starts. Film ends -> `Stage3BossDefeatCutscene.make_cover()` (its final frame, which is Lil Blunt in the cart from behind in the tunnel, a match for the runner's first frame) -> `TransitionDirector.go(path, "", "", cover)`: the frame stays up, Episode 2 is swapped in and does its first draw underneath, the director waits until the stall is behind it (2 normal frames after a >250 ms frame, max 3 s), then dissolves cover -> live runner over 0.6 s. No card, no black (`black_frames=0` in `tools/ep2_shots/transition_shot.tscn`, min screen luminance 0.17).
**Never:** build or load anything heavy while the film is moving (one stall is allowed, in the death tween); show the card when a cover exists; free the film before its last frame is copied into the cover.

# MOBILE (2026-10-23) - the phone rules live in `gm-game-mobile-seamless-transitions`
Read that skill before changing anything here; this file stays the mechanism. In short, what changed for a phone player:
- The **menu route is diverted too**: `SceneRouter.load_scene(GameManager.EPISODE2_SCENE)` now hands off to `TransitionDirector.go(path)` (the "Locked file note" above is superseded: `main_menu.gd` is still untouched, the divert lives in the router). Card = dp-sized, wordless on touch (drawn cart + ONE bar >= 8 dp); desktop keeps its words.
- The **old scene is frozen** (tree paused; the director and AudioManager are ALWAYS) from the cover until the reveal, re-asserted after every StateMachine change; a cover that has been up ~1.2 s grows the "alive" bar (`warm_fraction()`).
- A **failed swap** (`change_scene_to_packed` error, unbuildable scene, missing destination) fades and frees the cover, recovers the StateMachine and routes to the menu with a house glyph - no retry-go loop, no frozen frame that eats every touch.
- **Audio**: boss `die()` -> `AudioManager.fade_out_music(0.8)` (no Music-bus mute in the Stage 3 film); the first runner leg holds at distance 0 and starts its music only at REVEALING (1.6 s fade-in). Later legs/retries unchanged.
- The Stage 3 film and its cover follow a rotation (`size_changed`); the film shows ONE wordless SKIP ring on touch (profile `ep2_film`), same hold-JUMP rule.
- `[TD] <from>-><to> t=<ms>` and `[TD] stall <ms> <path>` log lines; public `handoff_holding()`, `is_screen_covered()`, `is_frozen()`, `aborted`, `abort_count`, `home_scene_path`.
- Still MEASURE-FIRST (do not "fix" without a browser number): a mobile warm-list tier, the hideout-cut warm. Gate numbers: `transition_director_test` has a 250 ms limit that the 254 ms `inferno_bull_rigged.glb` warm item sits on (a known flake).
- Probe: `scripts/mobile-transition-probe.mjs` (needs `GM_HARNESS=1 bash scripts/ep2-local-export.sh`); proof recipe `gm-game-touch-flow-verification`; controls in Episode 2: `ep2-mobile-touch`.

## Boss film and skip: what holds the picture
- The Theora decoder blanks its own texture when a film ends, before `finished`: a cover taken from the player is black. The boss film ships its last frame (`stage3_boss_defeat_last.jpg`); re-export it whenever the film changes.
- Episode 2 scripts and models load behind the wipe INTO Stage 3 (`TransitionDirector.warm_behind_wipe`, web only), not at the boss's death.
- A skipped cliff film keeps its picture (`Ep2VideoFilm` `hold_picture`, `show_wait`, `release`) while the room is finished and its looks are drawn.
- Measure with `node scripts/transition-timing-probe.mjs boss|skip <out>`: gaps, frozen and black time. Software GL: compare builds only.
