# Session prompt: FIX THE SHIT 4 (founder notes 2026-12-14), cloud session

Paste this whole file as the first message of a fresh **cloud** session on `youngstunners88/GM-GAME`. It starts from `master`;
every file named here is on master. Open them in the order given. Do not read the whole repo.

---

You are fixing the founder's **FIX THE SHIT 4** notes (J1-J16) for Lil Blunt Adventure, Episode 2 (Godot 4.3, a first-person
Western shooter). He is the angriest he has been, and the record says why: **nine of the sixteen items are things he already
asked for**. The intake (2026-12-14) found three ways we failed him:

1. **Fixed, never shipped.** His sleeveless arms (J16) were built on 12-13 on a branch that never reached master (a second
   branch, the push itself, reached master only on 12-14).
2. **Shipped, gate green, still wrong on his screen.** J6, J9, J10, J13, J14, J15: our gates proved that *something* happened
   (a room changed, a part was removed, bears spawned between gates), not that *his* fault is gone.
3. **Never built.** J1 (Inferno's shoulders, H9) sat in a handoff prompt.

So, for every item, the bar is: **his moment, from his eye, on the real session path, on the web renderer, side by side with his
image, fixed.** A passing gate is not proof; a gate that fails on today's build for the reason he gave, and passes after, plus a
before/after board, is.

## His words (read first, every word)
`docs/founder-feedback/2026-12-14_fix_the_shit_4/FIX_THE_SHIT_4.md` - verbatim notes, his eleven images (in `images/`, one per
item, named `j<NN>_...`), and the intake's table of what was already addressed and where it stopped. Open each image before its
item. Where he circled something in blue, that exact thing is the subject.

## Rules that bind every item
- `CLAUDE.md` top to bottom (Common-sense rule, Parallel-session rule, Always-ship, Never ask to ship, Front-page lock, Security
  gate, Global rules: no weed-themed enemies, nothing aggressive about weed).
- **Change nothing he did not ask for.** If a fix must touch something visible he did not mention, keep it identical on screen
  (before/after capture) and say so in the report.
- **Never force a choice on the player** (no automatic weapon change, no pausing transitions, no cut-aways that take control: H6).
- **Speech has no subtitles**, and nothing he says to the founder in STATUS uses jargon (the founder reads STATUS).
- J4 tone: lively, flirty, period Western showgirls - wild in attitude, never explicit (rules in `ep2-reserve-hotel`).

## Read first, in this order (nothing else until an item needs it)
1. `.claude/context-manifests/default.md`, then `STATUS.md` lines 1-15 only (`sed -n 1,15p STATUS.md`).
2. `.claude/skills/ep2-fix-the-shit-4-1214/SKILL.md` - the router: each J-item's skill, file lead and order.
3. `.claude/skills/ep2-stranded-fix-audit/SKILL.md` - run it before each repeat item.
4. `.claude/skills/ep2-world-is-one-place/SKILL.md` - the skill he demanded; it governs J7, J13, J14, J15 and every hand-over you touch.
5. `.claude/skills/ep2-world-common-sense/SKILL.md`, `.claude/skills/be-delusional/SKILL.md` (if a bar below reads tame, raise it).
6. Per item, only when you reach it: the skills the router names (`ep2-reserve-hotel`, `ep2-river-run-escort`,
   `ep2-corpses-lie-down`, `ep2-lil-blunt-hands-arms` once merged, ...).
7. Before shipping: `ep2-ship-gate-traps`, then `always-ship-live`.

## Cloud environment setup (do this first; the laptop's tools are not here)
- Branch: `claude/fix-the-shit-4-<short>` from master. `git fetch origin --prune` first.
- Godot 4.3: bootstrap per `.claude/skills/ep2-ship-gate-traps/SKILL.md` section 1 into `.godot-cache/` (official
  `Godot_v4.3-stable_linux.x86_64` + export templates). Run one `--import` under `flock /tmp/gm-godot.lock`; never commit the
  `.import` churn it produces.
- Captures need a display: install `xvfb` (and `mesa-utils`/`libgl1-mesa-dri` if missing) and use
  `xvfb-run -a <godot> --rendering-method gl_compatibility --fixed-fps 30` (what the web build renders). Never `--headless` for
  anything that reads pixels or MultiMesh instances; CI runs `--headless` and only gates logic.
- Blender (J1, J6, J8, J16 model work): `bash scripts/install-blender.sh` (pinned 5.2.5), headless only
  (`blender-headless-render-safety`).
- Not available in the cloud: the founder's Obsidian vault (skip the vault log; write a short "Vault note" section in your final
  report for the laptop session to paste), the laptop Mixamo token file (if a clip is needed, say which clip and stop that item;
  do not invent one), Runpod (gates run here; if a gate is too slow, run the item's gates only, CI runs the full set).
- Secrets: `OPENROUTER_API_KEY` etc. only from the environment, never printed, logged or committed.
- Reproduce on the real session path: `Ep2SessionRoot.new()`, `configure(Episode2Tracks.LEGS, true)`,
  `start_playtest(Ep2Playtest.<SECTION>)`, drive the rooms' own `step()`, let `src/episode2/session/world_routes.gd` do every
  hand-over. Patterns: `tools/ep2_shots/auction_handover_shot.gd`, `tools/ep2_shots/f9_session_ride.gd`.

## Wave A - ship what was already built (do this first, alone)
**J16, Lil Blunt's arms: no sleeves, no poles, on the bow and on the Shipment push.**
1. `git merge origin/claude/bold-allen-bs4cyp` (12-13: `929f008c` the lock skill `ep2-lil-blunt-hands-arms` + design doc
   `design/ep2/lil_blunt/HANDS_AND_ARMS_design.md` + his refs; `202dfa83` one pair of gloves and bare leafy forearms on the bow and
   the push; `dab983a4` WIP incl. H9 measurements; `d0b7af99`/`d09b133c` a bow-hold prompt). Keep both sides on conflicts.
2. `claude/shipment-push-arms` (`b105c42a` he pushes the Shipment himself, `0a1e2825`) is ALREADY on master (`d8375ab5`, 12-14).
   The merge in step 1 will conflict with it in `src/episode2/chamber/logans_lake.gd`: integrate into ONE push (his own push from
   his eye, control kept, the lock's gloves and bare forearms). Do not drop either side's work.
3. Reconcile with master's `ffb6d8ab` (bow arms bend at the elbow, **still sleeves**): the lock wins - bare leafy forearm past the
   bracer, the one pair of gloves from `lil_blunt_gun_hand.glb`, no `sleeve_mesh` / `ForearmCloth` anywhere on his arms.
4. Read the merged `ep2-lil-blunt-hands-arms` skill and its "Known violators" list; fix every violator it names that the founder
   can see in J16 (the bow and the push), and list the others in the report.
5. Gates: the merged branches' gates + `ep2_bow_test`, `ep2_weapon_icons_test`, `ep2_lake_art_test`, `ep2_logan_scene_test`,
   `ep2_river_cover_test`; capture board (bow hip / draw / loose; push start / mid / release) beside his references in the design
   doc. Ship. In STATUS say plainly that this was built on 12-13 and only now reached the game.

## Wave B - repeats that shipped and are still wrong (one at a time, ship each)
Order: **J13, J15, J9, J6, J14, J7, J10, J1.** For each: `ep2-stranded-fix-audit` verdict -> reproduce his image -> gate that
fails today -> fix -> board -> ship.
- **J13 world shifts after mounting** - build the `ep2-world-is-one-place` probe first and run it on every mount point and every
  `world_routes.gd` hand-over; fix all the failures it finds, not only the trail fork. Logan's state (sitting in the skiff,
  fishing) must be owned in one place and read by every room that shows him.
- **J15 duplicated auction hall** - count instances per character at runtime in the auction hall (`ep2_auction_house.gd`,
  `extras/auction/grand_dress.gd`); every person exists once; gate the count.
- **J9 floating corpses** - `ep2-corpses-lie-down`: one settle helper for every death; blood; gate on all creature/man types.
- **J6 the Sharps part** - H7 removed the rear sight; find the part he circled at the scope's front ring and remove only it.
- **J14 the mountain in the road** - sweep the auction road centreline against every rock collider: 0 hits, or a real tunnel.
- **J7 Logan's Lake arrival** - the probe + frame-time across the arrival hand-overs (trail -> lake, ridge -> lake).
- **J10 the continuous ridge** - `ep2-river-run-escort`: threat driven by the Shipment, never by his position; shootable river
  boulders; one log jam.
- **J1 Inferno's side delts** - texture and shape: start from the H9 section of
  `prompts/PROMPT_AUDIT_H9_H11_HANDOFF_2026-12-13.md` and the merged `dab983a4` measurements; check the deltoid's UVs/texture in
  Blender before any pose change; captures at his two angles (range, lift).

## Wave C - new
Order: **J11, J12, J3, J2, J5, J8, J4.**
- **J11** Logan's speech on the return pauses the game: frame-time probe at his first line; preload/decode before the approach.
- **J12** [E] to mount: Lil Blunt whistles, the drinking horse lifts its head and turns to him, then he mounts; every mount point.
- **J3** the Sheriff turns and speaks within ~0.5 s of Lil Blunt reaching him in the office doorway.
- **J2** Inferno never stands in the fire bowl before the hop (overlap check over his whole approach).
- **J5** the parked donkey keeps drinking at the trough (head down, muzzle in the water, up, look, down again).
- **J8** the Sharps card shows the gun only, framed like the Winchester card (default for Q-J8).
- **J4** the RESERVE becomes the HOTEL - `ep2-reserve-hotel` end to end; 2 BTC per night from the purse, always optional.

## Report (end of session; the founder reads only the STATUS lines)
- Per item: state found (NEVER BUILT / STRANDED / NOT LIVE / WRONG THING / REGRESSED / NEW), the fix in one plain sentence,
  master SHA, gate, board path, and "not founder-verified".
- Open questions with the default you built (Q-J4, Q-J8, Q-J10 in the doc, plus any you hit).
- Anything you could not do in the cloud (Mixamo clip, vault note) so the laptop session can finish it.
- Say "live" for an item only after master CI for its SHA succeeded and its "Deploy to itch.io via butler" step ran.
</content>
</invoke>
