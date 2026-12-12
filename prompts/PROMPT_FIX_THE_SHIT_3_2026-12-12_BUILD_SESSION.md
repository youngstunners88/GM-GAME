# Session prompt: FIX THE SHIT 3 (founder notes 2026-12-12)

Paste this whole file as the first message of a fresh session. Every file it names is already in the repo on master;
open them in the order given. Do not search the whole repo.

---

You are fixing the founder's **FIX THE SHIT 3** notes (H1-H13) for Lil Blunt Adventure, Episode 2 (Godot 4.3, a
first-person Western shooter). He is furious, and he has reason to be: three of these were asked for before (H2 one world,
H10 Rich's rifle, H13 Winchesters on the ridge), and two were **caused by our last round** (H3 we swapped the Borchardt
while his pick was still an open question; H8 the lake exit broke). So:

- **A passing gate is not proof. A capture from the player's eye, on the real session path, on the web renderer, is.**
- **Change nothing he did not ask for.** If a fix needs to touch something he can see that he did not mention, say so
  in the report and keep it identical on screen (before/after capture).
- **Never force a choice on the player** (H6 is a rule for every item, not just one).

## His words (read before anything else)
`docs/founder-feedback/2026-12-12_fix_the_shit_3/FIX_THE_SHIT_3.md` (verbatim doc + his chat message, item table).
Images: `docs/founder-feedback/2026-12-12_fix_the_shit_3/images/h1_dude_face.png`, `h2_forest_path_missing.png`,
`h3_borchardt_changed.png`, `h4_sharps_stray_part.png`. Open each image before its item.

## Out of scope (hard)
- The heist film (the founder does it himself) and the title screen (founder-locked: `scripts/front-page-lock.sh list`).
- Every G-item from FIX THE SHIT 2 that is not reopened below. Keep the 2026-12-10/11 work: Rich turned to face Lil
  Blunt, the Sharps never sweeps past his face, one ground at the lake -> ridge hand-over, the UFO cow.

## Read first, in this order (nothing else until an item needs it)
1. `.claude/context-manifests/default.md`, then `STATUS.md` lines 1-15 only.
2. `.claude/skills/ep2-world-common-sense/SKILL.md` (the founder's 2026-11-05 rule: never make him spell out common sense).
3. `.claude/skills/ep2-fix-the-shit-1206/SKILL.md` section "The repeat method" (H2, H10, H13 are repeats).
4. `.claude/skills/be-delusional/SKILL.md`: hold every item to the bar written below; if a bar reads tame, raise it.
5. Per item, only when you reach it: the skills named in the table.
6. Before shipping: `ep2-ship-gate-traps`, then `always-ship-live`.

## Start of session
- `git fetch origin master && git merge origin/master` on your branch first. If you split work across sessions, one
  branch and worktree per job (`parallel-session-build`); never two writers on one file.
- Godot: `.godot-cache/Godot_v4.3-stable_linux.x86_64` (bootstrap per `ep2-ship-gate-traps` section 1 if missing). Never
  commit `.import` churn from an `--import`.
- Captures: `xvfb-run -a <godot> --rendering-method gl_compatibility --fixed-fps 30` (what the web build renders). Never
  `--headless` for anything that reads MultiMesh instances or pixels. CI runs `--headless`: gates test functions and nodes.
- Reproduce on the real session path: `Ep2SessionRoot.new()`, `configure(Episode2Tracks.LEGS, true)`,
  `start_playtest(Ep2Playtest.<SECTION>)`, drive the rooms' own `step()`, and let `src/episode2/session/world_routes.gd`
  do every hand-over. Patterns: `tools/ep2_shots/auction_handover_shot.gd`, `tools/ep2_shots/f9_session_ride.gd`.
- The Mixamo token is at `~/.mixamo_mcp_token` (present, checked 2026-12-12) for the `mixamo` MCP if a clip is needed
  for H9-H11. Read it from the file; never print, log or commit it. Runpod (`ep2-runpod-gate-pod`) for heavy gates.

## Order of work (breakages first, then repeats, then new)
**Wave A, things we broke (ship these first, alone, as soon as each is proven):** H8, H3, H6.
**Wave B, repeats:** H13, H10, H2.
**Wave C, the rest:** H4 + H5 (one job: the Logan scene), H12, H11, H9, H7, H1.

## The thirteen items

### H8. He cannot leave Logan's Lake after mounting  [skills: ep2-revisit-route-integrity, ep2-one-horse-one-world]
- Lead (verify, do not assume): `src/episode2/chamber/logans_lake.gd:1385` `_can_leave_for_auction()` returns `false`
  whenever the room has meta `road_parked`, and `world_routes.gd:144` sets that meta on EVERY return from the auction
  road. Once he has been to the auction road and come back, mounting at the lake no longer offers the way out. Also check
  the plain first visit: mount -> ride to the auction sign -> leave, and the ridge exit (lake -> river cover).
- Fix so that from the lake, mounted (and on foot when the horse is dead), he can always ride out by every route the
  world has (auction road, ridge road, back up the trail), on first visit and every revisit, in any order.
- Bar: a gate that walks EVERY lake entry (from the trail, from the auction road mounted / on foot, from the ridge) x
  EVERY exit, mounted and on foot, and asserts he leaves within 60 s of input with no dead state. Mutation-check it:
  re-add the `road_parked` early return and the gate must fail.

### H3. "Why did you change the Borchardt"  [skills: ep2-armory-new-stock, ep2-armory-guns]
- Our commit `0b55aa41` (2026-12-09, "G3 first-person Borchardt is the founder's own held C93") changed the held
  Borchardt while `docs/founder-feedback/2026-12-09_fix_the_shit_2/findings/founder_questions.md` (Q-G3 round 2) still
  said "Nothing changes until he picks". That broke our own rule.
- Restore the first-person Borchardt to exactly what it was before `0b55aa41` (`git show 0b55aa41 --stat`; revert only
  the Borchardt parts, keep anything else that commit fixed). Before/after board from the same pose against
  `images/h3_borchardt_changed.png`, plus the old capture. Keep its size consistent with
  `design/ep2/armory/WEAPON_CONSISTENCY.md` and `tests/ep2_weapon_consistency_test.gd`.
- Leave Q-G3 open in `founder_questions.md` with the board `g3_which_borchardt.jpg`; do not change the gun again until
  he answers.

### H6. No pausing transitions, no automatic weapon changes  [skills: ep2-no-blackouts, ep2-instant-transition, ep2-personal-armory]
- His words: "there must be no pause transitions ... and no changing of weaponary. The player has to make that decision
  on their own!!!"
- Known forced switches (audit ALL of `armory.select(` / `select_weapon(` outside the player's input handler in
  `ep2_session_root.gd:1008-1024`):
  - `src/episode2/chamber/river_cover.gd:1595`: the ridge forces the Sharps on arrival ("the Sharps up: the mountain cover
    weapon (founder lock)"). His new note overrides that old lock: remove it. He keeps whatever he held.
  - `src/episode2/session/ep2_session_root.gd:213`: the runner leg selects the Remington. Check whether that leg is a
    legitimate armed-runner start or a forced swap mid-world; if it swaps a weapon he chose, remove it.
  - `src/episode2/chamber/smelting_facility.gd:391`: the hideout's first Winchester (his very first gun, the initial
    default per CLAUDE.md) may stay ONLY if he holds nothing else at that moment.
  - Also any viewmodel hide/stow on a room hand-over, and any auto-equip on pickup.
- Pauses: list every hand-over on the ridge / lake / auction road path that stops input, fades, freezes the camera or
  shows a card, and make it continuous (`ep2-no-blackouts`). Ask in the report what "to the f... and" meant if the
  capture shows nothing pausing.
- Bar: a gate that plays the whole lake -> ridge -> river -> dock -> auction path with a scripted player who never presses
  a weapon key and asserts the held weapon id never changes, and that input is never locked for more than one frame at
  any hand-over.

### H13. Winchesters among Hammer's men on top of the ridge  [skills: ep2-hammer-drops-ammo, ep2-ridge-barrack-cover]
- Asked 2026-12-09 ("Some of hammer's men on the top of the ridge should have winchesters in conjunction with those who
  have Sharps"). Code says it is there: `src/episode2/actors/ep2_hammer_loadout.gd:27` `RIDGE` = BUFF/WIN alternating,
  spawned by `river_cover.gd:1920` `_spawn_watchers()`. BUT line 61: "A Winchester man can be drawn only when the streamed
  rifleman is mounted; otherwise he is a pistol man". On the web build the streamed rifleman may not be mounted when the
  ridge builds, so the founder sees pistols.
- Prove it the way he sees it: web export (or the live itch build), ridge reached by playing, captures of each ridge man
  through the Sharps scope showing a lever-action rifle in his hands, and his shots sounding/acting as a Winchester.
  If the stream is the cause, make the Winchester men not depend on it (preload the rifleman for the ridge, or build the
  rifle from the armory kit).
- Bar: at least half the ridge-top men visibly carry Winchesters on the live build, every run, first visit and retry.

### H10. Rich is still spastic holding the rifle  [skills: ep2-armory-two-story, ep2-rich-model-swap, ep2-character-motion-qa, ep2-prop-contact-animation]
- Fourth+ time. Recent work: STATUS 2026-12-09/10/11 (twitch on the case, model turned to face him, no sweep past the
  face). Files: `src/episode2/actors/ep2_armory_intro.gd`, `ep2_armory_pose.gd`, `ep2_sharps_case.gd`, `ep2_arm_ik.gd`;
  also wherever Rich holds a rifle outside the Armory (the Shipment carry, the dock) - find every Rich rifle pose.
- Film every second Rich holds a rifle at 30 fps from the player's eye; measure per-frame hand-to-rifle distance, rifle
  angular jitter and wrist/elbow angle jumps. "Spastic" = any visible jitter, pop, snap or unnatural angle.
- Bar: zero frames with hand off the rifle > 2 cm, zero frame-to-frame rifle rotation > 4 deg outside a deliberate move,
  elbows never bend backwards; and a frame strip the founder can scan in 5 seconds.

### H2. One world: the path back to the forest stays visible and rideable after mounting  [skills: ep2-one-horse-one-world, ep2-one-world-no-e-teleport, ep2-revisit-route-integrity]
- Image h2: at Dude's stables after mounting, looking where he came from with Inferno (behind the stables, right of
  "DUDE'S PATCH"), there is flat empty desert. The road he quad-rode in on, and the forest edge, must be there, visible,
  and he must be able to ride back along it into the woods.
- Start: `src/episode2/chamber/ep2_stable_yard.gd` (has `FOREST_KIT`), the town -> stables route in `world_routes.gd`,
  the woods/quad road. Find what gets freed or hidden when he mounts.
- Bar: a 360 deg panorama from the saddle at the stables matches one taken on foot before mounting (the forest and road
  in the same place), and a gate rides from the stables back into the woods and out again.

### H4 + H5. The Logan scene: dismount glitch, Lil Blunt speaks, liquidity comes out of the talk  [skills: ep2-logans-lake, ep2-logan-character, ep2-logan-performance, ep2-voice-barks, ep2-speech-no-subtitles]
- H4: film dismount at the lake while Logan starts talking (`logans_lake.gd:1179` `_dismount()`, greeting radius
  `GREET_R` near line 37, `_tick_logan_draw` 896). Find the glitch (camera pop, horse/rider overlap, Logan snapping,
  double line) frame by frame; fix the cause.
- H5: `logans_lake.gd:28` `LINES` is three LOGAN-only lines that lecture ("This lake is a liquidity pool ..."). Rewrite as a
  real two-way conversation: Lil Blunt asks and reacts in his chill, friendly voice; Logan answers in his own terms (still
  water, pouring coins in, fees on every trade, never emptying the lake) so the player WORKS OUT that this is liquidity
  providing, without anyone reciting a definition. 6-10 exchanges max; the session already parses `LOGAN:` / Lil Blunt
  speaker ids at line ~447. Voice every line with the locked voices (ElevenLabs, as in STATUS 2026-12-07 F2), no
  subtitle where a line is recorded, music ducked (`ep2-voice-duck`). Keep `ep2-narrative-canon` consistent.
- Bar: the founder can play it twice and not hear the word "liquidity" until the last line, and still understand it.

### H12. The ridge fight is too cyclic: it must persist throughout  [skills: ep2-ridge-barrack-cover, ep2-encounter-checkpoints, ep2-vicious-bears]
- Now: `river_cover.gd:62` `WAVES := [4, 7, 6]` swimmers per gate; each gate spawns its wave and is a checkpoint
  (`_checkpoint_take` ~1737, `_retry_gate` 2990); between gates nothing comes. The watchers on the ridge "are not part of a
  gate's count".
- Make the pressure continuous from launch to the dock: bears and Hammer's men keep arriving between gates too (a
  director that tops up threats by time and distance, not by gate), ridge watchers that keep firing and get replaced,
  flanking from the far bank, rafts that come mid-stretch. Checkpoints stay for retries only: they must not be where the
  fighting happens.
- Bar: in a 60 s window anywhere in the run there is never more than 8 s with no live threat on screen or shooting at
  him; a time-series plot of live threats over the whole run, committed next to the gate.
- Keep it fair: the crate's tip timer, his 3 hearts and ammo resupply (`river_cover.gd:2211`) are rebalanced so it stays
  winnable; one headless run with a scripted shooter must win, one idle run must lose.

### H11. Lil Blunt's arms: no poles, on the bow and when he pushes the Shipment  [skills: ep2-founder-bow, ep2-prop-contact-animation, ep2-fps-shooter-feel]
- Bow: `src/episode2/chamber/ep2_bow_view.gd:182` `_founder_forearm`, `:197` `_founder_bow_sleeve` (built on top of
  `tools/ep2_blender/build_founder_bow.py`'s "pole" sleeves; founder said "plastic pole" 2026-11-07 and "still looks
  terrible" 2026-11-14). Shipment push: `logans_lake.gd:534` `_build_cargo_hands()` (the hands that push the cargo into
  the water). Shared sleeve code: `ep2_view_hands.gd:83`, `ep2_armory_gun_view.gd:288` `_add_sleeve`.
- "Make his arms the way they're supposed to be": real arms, the same as the gun views (green Lil Blunt skin/sleeve,
  wrist, forearm tapering to an elbow, bracer), coming in from the bottom corners of the screen at a believable angle,
  both hands on the cargo while pushing. Ideally one arm builder used by every view. If needed, a proper skinned FP arm
  rig in Blender (`blender-character-rigging`) with a push clip (Mixamo).
- Bar: side-by-side board of bow (carry, draw, loose), push (start, mid, end) and the Winchester view; the arms read as
  the same arms in all of them, no cylinder silhouettes, no floating hands.

### H9. Inferno's shoulders  [skills: ep2-bull-rest-pose, ep2-bull-repose-hero, ep2-rest-aware-retargeting, ep2-character-motion-qa]
- Model `src/episode2/assets/inferno_bull_rigged.glb` (T-pose ref `inferno_bull_rigged_tpose_ref.jpg`), driver
  `src/episode2/actors/ep2_bull_hero.gd`. Capture him idle, walking, with the rifle, riding the quad and hip-firing
  (`ep2_bull_hip_fire.gd`), front, side and three-quarter. Name the actual defect from the captures (collapsing deltoids,
  shoulders popping up, skin tearing, clavicle not following the arm) before touching anything, and ask the founder via
  the report only if you cannot see it.
- Fix at the source (weights/rest pose in Blender, or the retarget) rather than by clamping in code.
- Bar: every pose above with the shoulder line continuous and the mesh not intersecting; before/after board.

### H7. Remove the stray upright part on top of the Sharps  [skills: ep2-armory-guns, ep2-weapon-realism-pass]
- Image h4: a small upright post/blade (and a little flat piece) on top of the barrel just behind the scope's front ring,
  in the first-person scoped Sharps. Find which node/mesh it is (`sharps_scoped.glb`, `sharps_1874.glb`, or the scope
  built in `ep2_armory_gun_view.gd`). Probably the iron rear sight left standing under the scope, or a mount part.
- Remove it there only. Everywhere else the Sharps appears (Rich's case, ridge watchers, icons) keep the same rule.
- Bar: same-pose before/after crop; scope zoom (`tools/ep2_shots/sharps_scope_shot.tscn`) still lines up.

### H1. Dude's face  [skills: see-it-yourself, ep2-solid-models]
- Image h1: Dude (`src/episode2/assets/town/dude_stable_owner.glb`, placed by `ep2_stable_yard.gd:14`) has a broken face
  close up: smeared/distorted skin under the sunglasses, odd mouth. History: sunglasses work 2026-11-11
  (`docs/episode2-quality/dude-sunglasses-2026-11-11/`). Compare with the 11-11 "after" bust to see whether we regressed it.
- Fix the face mesh/texture in Blender (headless), keep his look (long hair, sunglasses, scarf, vest), check his
  expression/blink shape keys and the lip-sync.
- Bar: 1 m close-up in daylight at the stables that reads as a natural, friendly face; before/after board.

## Proof and reporting (for every item)
- Each item gets: a gate under `tests/` (pinned in CI like `ep2_ufo_cow_test`), mutation-checked (break the fix, gate
  fails), and a player's-eye capture board in `docs/captures/fix-the-shit-3/<item>/`.
- Ship each wave as soon as its items are proven: commit with the item ids, push, `scripts/ship-to-master.sh`, then prove
  master CI deployed to https://youngstunners88.itch.io/smokerealm (run success, "Deploy to itch.io via butler" success,
  log "Pushed to ..."). Say LIVE only after that, with the BUILD tag; otherwise "pushed / deploying".
- Update `STATUS.md` (one entry per item, newest first, "not founder-verified"), the vault log
  `GM Game/Work Log/<date>.md` (+ link from `GM Game/Work Log.md`), and record open questions in
  `docs/founder-feedback/2026-12-12_fix_the_shit_3/findings/founder_questions.md`.
- Final reply to the founder: short, one line per H-item (done + capture path / open + the one question), the LIVE build
  tag, and the model advice line.
