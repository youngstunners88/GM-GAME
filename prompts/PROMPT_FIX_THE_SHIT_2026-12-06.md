# FIX THE SHIT 1 (founder playtest, 2026-12-06): thirteen items, one build session

The founder played the live build (`2026-12-06-a08b62f`) end to end and wrote
`docs/founder-feedback/2026-12-06_fix_the_shit/FIX_THE_SHIT_1.md`. His six screenshots are in
`docs/founder-feedback/2026-12-06_fix_the_shit/images/` (image1-image6). **Open and look at every image yourself before
touching the item it belongs to.**

Many of these items were already "fixed and LIVE" in New Fixes A/B/C (2026-11-29 to 2026-12-03). The code shipped, but
**the founder still sees the problem in play**. So a passing gate is not proof here, and neither is a probe number on its
own. For each item:
- a capture of the same moment from the player's eye, graded against his screenshot;
- the actual play path he took to get there;
- a check he would make himself.

He is angry because of repeats: Rich "still spastic", the road "I don't know how many times I've voiced this", subtitles
removed twice already. **A repeat that comes back a third time is the worst outcome of this session.**

---

## 0. Before any code

1. `git fetch origin master && git merge origin/master` into your branch. Read `CLAUDE.md`, then
   `.claude/context-manifests/default.md` (and `shooter.md`). Load only what each item names. Never read the whole repo.
2. Ship-gap sweep (2026-12-06, the session before this one): **nothing from Parts A/B/C is stranded on a branch.** Every
   A/B/C commit is on master and live. These bugs are in master as it stands. Don't go looking for a lost branch to merge.
3. **Every repeat item gets the root-cause method** (it shipped all of Part B without a revert):
   1. **Reproduce** in a capture or a probe number, along the real play path, not a warp that skips the setup.
   2. **Trace** why the earlier fix did not hold (`git log -S '<symbol>'`, `git log -L`, the STATUS entry that called it LIVE).
   3. **Fix the cause.**
   4. **Add a gate** for that exact regression.
   5. Re-run the proof that showed the bug, and see it gone.

   Write one line per repeat item in the vault log: "what the last fix missed".
4. Skills that apply to every item: `ep2-world-common-sense` (the founder's COMMON-SENSE RULE), `see-it-yourself`,
   `ep2-reference-match-loop` (his screenshot and your capture on one board), `ship-visual-proof` for any material,
   geometry or lighting change, and `checkpoint-rollback` if you touch a combat room.
5. **Budget the streamed extras pack before adding bytes** (`ep2-streamed-extras-web`, `tools/ep2_forge/pck_report.py`;
   gate 199,229,440 B). F5, F8, F11 and F13 all want new assets: reuse kits, share trim sheets, instance, and add no new
   2K textures.
6. **Paid calls need the founder's yes first:** a new Seedance film (F11), Tripo/Meshy, Runpod. ElevenLabs voice lines
   (F1, F12) are small and already part of the pipeline: generate them, and record the cost in the vault log.
7. **Ship each item as soon as it is verified** (`scripts/ship-to-master.sh`, skill `always-ship-live`): one branch per
   item or per small group, `claude/fix-the-shit-f<N>-<slug>`. Don't hold everything back for one big merge. Say
   "live" only after master's CI deploy plus butler "Pushed to ...", and write every STATUS entry as "not
   founder-verified".

### Ask the founder up front (one message; then work on the items that don't depend on the answers)
- **F9 (mountains):** keep the mountain and cut a **tunnel** through it, or **re-route the road** round it? Send a
  top-down picture of the road against the landform, with a recommendation.
- **F11 (auction film):** a re-shot film costs money. Send a shot list (beats, duration, calls, estimated cost), or
  propose doing the theft **in-engine** instead (no film). Recommend one.
- **F13 (golden Tommy guns):** confirm the carry he wants for the gate guards: port arms (muzzle up across the chest)
  or low ready. B1 used port arms for Inferno's Winchester.

---

## Order of work

Do them in this order. It front-loads the items that are cheap, certain and visible on every screen.

| # | Item | Size | Repeat? |
|---|---|---|---|
| F1 | The "numbers" in the text (image3) | S | yes |
| F2 | All subtitles gone; every character actually speaks (including the auction Clerk) | M | yes (twice) |
| F3 | Back-lot miners' argument: louder voices, better tool handling, digging marks the ground (image1) | M | partly |
| F4 | Rich faces Lil Blunt when he shows the rifle; no more "spastic" motion (image2) | M | yes |
| F5 | The Stockpile building rebuilt or retextured to match the C4 works beside it | M | yes |
| F6 | A patched horse goes and drinks | S | no |
| F7 | After the river battle the horse walks to Lil Blunt to be mounted; no reversing | S | partly (B8) |
| F8 | The road on the way to the ridge (image4) | M | **yes, many times** |
| F9 | The road to the auction: trees half appearing (image6), riding through mountains | L | partly |
| F10 | Day-88 dock cutscene: Rich & Utah, the GM logo flag; the Sharps riflemen fire at range and can be hit at range | L | yes |
| F11 | The auction hall: the people, the auctioneer, the band, Jack Hammer, the heist film | XL | yes |
| F12 | Auction signage fits the world, not "plastic" (image5) | M | yes |
| F13 | Gate guards hold their golden Thompsons correctly | S | yes (C8) |
| F14 | Lil Blunt says varied lines when he shoots the ridge bears and Hammer's men | S | no (added by the founder after the brief) |

---

## F1. The "numbers" that keep appearing (image3)

**Root cause already found:** in image3 the circled "numbers" are **missing-glyph boxes** (tofu with the hex code drawn
inside). The line is `gold_town.gd:1747`:
`"Mount your horse at Dude’s stables. Logan’s Lake is marked on your map."`. It uses a curly apostrophe `’` (U+2019).
The HUD font `src/episode2/assets/weapons/armory/western_bookman.otf` (`Ep2WeaponSelector.FONT`, used by
`ep2_fps_hud.gd`) has **only 98 glyphs**, with no `’`. A scan of string literals in `src/**/*.gd` finds these characters
missing from that font: `…` (11 uses), `’` (4), `×` (4), `✓`, `•`, `▸`, `→`, `⛶`, `★`, `◂`, `✕`, `▲`, `▼`. The
heaviest files are `ep2_entry.gd`, `region_map.gd`, `pause_menu.gd`, `runner_view.gd`, `ep2_armory_shop.gd`, `hud.gd`,
`companion_panel.gd` and `gold_town.gd`. Strings that come from JSON, `.tscn` or dialogue data have not been scanned yet:
scan them too.

Fix it in two layers. Doing only one of them is how this comes back.
1. **Font:** give the Bookman a fallback (`FontVariation` / `Font.fallbacks` with a face that covers General Punctuation,
   Latin-1, Arrows and Geometric Shapes, with a licence on file), **or** extend the face with the missing glyphs.
   Check the result with fontTools (`getBestCmap()`), not by eye.
2. **Text:** use straight ASCII apostrophes and `...` in HUD strings where the meaning doesn't change.
3. **Gate:** a test that walks every user-facing string literal (gd, json, tscn) through every UI font in use, and fails
   on any codepoint the font can't draw. Pin it in CI. Also capture image3's moment (Dude's stables objective) before
   and after.

## F2. Remove all subtitles; the characters must actually speak

The founder has asked for this on 2026-11-01, on 2026-11-22, and now again. Read `ep2-speech-no-subtitles`,
`ep2-voice-duck`, `ep2-voice-id-lock`. **Why it keeps coming back:**
- `Ep2FpsHud.speech()` (`ep2_fps_hud.gd` ~L428) still draws a **toast whenever `voiced == false`**.
- The town rooms pass `Ep2Speech.hide_caption(id)`, but `auction_road.gd`, `lake_trail.gd` and `river_cover.gd` (x2)
  pass `Ep2Speech.voiced(id)`, so a line with no take is drawn as text.
- `auction_road.gd:1102` `_caption()` **always passes `false`**. Every line that goes through it is text, never a
  voice. That includes the claim **CLERK** (`auction_road.gd` L54-57: "Hold up, rider. Claim office business...",
  "You're in order. Ride on...") and Lil Blunt's "Easy now. Wait here with the others." (L991). This is the founder's
  "The Clerk needs to actually speak!!!".
- Speaker-prefixed toasts still exist: `toast("WHO: ...")` in `gold_town.gd` (2), `smelting_facility.gd` (1),
  `woods_quad.gd` (1).

Do this:
1. **Inventory every spoken line in Episode 2** with an id, its speaker, and whether a take exists
   (`Ep2TownVoiceBank.LINES`, `assets/town-audio.json`, Logan's bank, the runner `VoiceBank`). Put it in the vault and
   in `docs/founder-feedback/2026-12-06_fix_the_shit/voice_inventory.md`.
2. **Record every missing line** in the speaker's locked voice (`scripts/generate-town-audio.mjs --generate --speakers ...`,
   entries in `assets/town-audio.json`). The Clerk needs a voice of his own: pick one, lock it, and record the line ids.
   Trap: the ElevenLabs voices are split across two keys (memory `gm-game-touchups-1116`). Find which key owns a voice
   before generating with it. Match the loudness of the existing bank. Spoken lines play from the speaker's mouth
   (`Ep2Speech.play_3d`, an AudioStreamPlayer3D on the character) and duck the music.
3. **Delete the text fallback for speech in release builds.** `speech()` never draws. A line with no take is a
   **test failure**, not a caption. Route `_caption()` and the speaker toasts through `pace()` / `play_3d` with real ids.
   Objectives and prompts ("Trade with Rich [E]", objective lines) are UI, not subtitles: keep them, but check whether
   the founder also counts the big gold objective banner in image3 as a "subtitle". Ask him if unsure.
4. **Gate:** every id passed to `speech()` / `pace()` resolves to a take in the packs, and a playthrough's
   `drawn_texts` never contains a `"WHO: "` line.

## F3. The back-lot miners' argument (image1)

The founder loves the argument, but:
- **The voices are too low:** "subside the music slightly, then increase the volume of the vocals".
  `ep2_back_lot_miners.gd`: `VOICE_DB := -3.0`, `TALK_REACH := 16.0`. `Ep2Speech.play_3d` ducks only within
  `HEARD_M := 12.0`, so between 12 and 16 m the talk plays under full music. Make the duck reach match the talk reach,
  raise the take level (or the player's `unit_size` / `max_db`), and ease the duck in and out (`ep2-voice-duck`).
  Measure it: the speech-to-music loudness ratio at the player at 6, 12 and 16 m, before and after.
- **Movement and tool grip:** the handles must sit in both hands along the swing (`grip: "two"`). Image1 shows a raised
  tool held by one hand with the shaft floating. Use `ep2-character-performance` / `ep2-prop-contact-animation` and the
  B-pack `src/debug/ep2_spatial_fit.gd` probe: wrist-to-grip distance under 2 cm across the whole clip, for every miner.
- **Digging marks the ground:** when the pick or shovel strikes, the ground reacts: a dirt puff, clods, and a hole or
  heap that grows (heap mesh scaling, a decal, or vertex-displaced dirt), and resets on a checkpoint rollback.
  Image1 shows two flat dark discs under them: they read as stains, not dug earth. Replace them with real worked ground.

## F4. Rich: face Lil Blunt with the rifle; no spastic motion (image2)

This is a repeat of B6 (`ep2_armory_intro.gd`, `ep2_rich_joint.gd`, `ep2_sharps_case.gd`, `ep2_armory_pose.gd`). In
image2 Rich stands behind the counter **side-on to Lil Blunt**, holding the rifle across his body. When he presents the
rifle he must **square up to Lil Blunt**: chest, head and the gun's display face toward the player. The turn must be
a smooth ease (no snap). The `face_point(case_point ...)` / `FACE_CASE_*` timing in `ep2_armory_intro.gd` ~L160-195
decides where he faces: trace it on the real path (walk in, "Trade with Rich [E]").

For "spastic": capture 10 s of Rich at 30 fps along the real play path and measure **per-frame bone jumps** (hands, head,
spine, root yaw). Find every pop or jitter: a clip loop seam, two systems writing the same bone (IK + clip + face_point),
an LOD or animation-tree blend, a `_physics_process` vs `_process` mismatch. Fix the writer, not the symptom. Gate it
with a max per-frame angular and positional delta, and make the gate **fail on the old build** before trusting it
(mutation check).

## F5. The Stockpile building looks trash next to the C4 works

The C4 works (`stockpile_works.glb`, CAD headframe, ore bin and chute, rails, sluice, lean-to) look good. The **depot
building itself** does not: `stockpile.glb` (the founder's Tripo model) with `stockpile_stockpile_warehouse_basecolor.jpg`,
built in `src/episode2/extras/stockpile/stockpile_site.gd`. Either:
- **retexture it** (baked timber and stone trim sheet in the same materials as the works and the town kit:
  `Ep2GoldTown.TIMBER_TEX` / `PLANK_TEX`, `tex_fortstone.jpg`), or
- **rebuild it in CAD** (`tools/ep2_cad/stockpile_works_cad.py` style, `ep2-town-cad-furniture`), keeping the open
  west front, the STOCKPILE header above the door, the gold, the scale, and the wheelbarrow loop
  (`stockpile_workers.gd`).

Recommend one to yourself from a before board (the depot and the works in one frame, from the street gap after
Bldg_F), then do it. Prove it with `ship-visual-proof` and a board from 3 angles. Remember that the Stockpile is
"atmosphere only: no numbers".

## F6. A patched horse doesn't go and drink

"When the horse gets shot and Lil Blunt patches it, it doesn't go drink water." There are several patch paths. Reproduce
**each one**:
- `logans_lake.gd` `_tick_salve()` ~L1315: Logan's salve sets `_horse_state = "drink"`, but does the horse **walk** to
  the water, or just lower its neck where it stands?
- `lake_trail.gd` `_dude_treats_horse()` ~L969: Dude patches it, and the player is put back in the saddle.
- `armory.treat_horse()` from the session or the retry path (`lake_trail.gd` ~L1755, ~L2016).
- Any place where Lil Blunt himself patches the horse (find it: `treat_horse`, `horse_is_sound`, a Chill Bud on the horse).

Expected (common sense): once patched and not being ridden, the horse walks at a calm gait to the water's edge, stands
forefeet in the shallows, and drinks (`ep2_horse_drink_neck.gd`, B8's drink pose). It stays mountable, as in the 11-01
residuals. A gate: patched → within N s its muzzle is at the water surface (the B8 spatial-fit measure).

## F7. Mounting after the river battle: the horse walks to Lil Blunt; no reversing

**Root cause found:** after Day-88 the lake hand-off (`river_cover.gd` `get_handoff()` ~L3185, `after_day88`) puts the
horse **at the water**. Pressing E then runs `logans_lake.gd` `_mount()` ~L1104, which slides the horse **backwards**
out of the shallows to the bank (`HORSE_BACK_SPEED := 4.0`, duration clamped 0.6-1.6 s by B8). That's the "reverse".
Replace it: when Lil Blunt calls or approaches, the horse **turns and walks forward** at a walk gait (real hoof
animation, no sliding) to stand beside him, side-on with the stirrup toward him, then he mounts. Keep B8's
"forefeet in the water while drinking" and the `ep2_playtest_dude_test` mount checks; update them to the new motion.
Add a gate: during the approach the horse's velocity is never opposite its facing (no backward travel).

## F8. The road on the way to the ridge (image4), **asked for many times**

Image4: a grassy hillside, the river on the left, a tiny dirt patch under the player, and **no road**. History:
- C6 (`3f036f19`, `966099ec`) added `src/episode2/art/ep2_lake_shore_path.gd`: a trodden-earth ribbon
  (`HALF := 0.95`, so about 1.9 m plus verges) from Logan's mark (`Z_FROM -2`) to the overlook top (`Z_TO 64`,
  `WALK_ON_Z 63.4`).
- **Past the overlook, the ridge in `river_cover.gd` is skinned with `_plain_ridge_mat()`** (`_build_ridge` ~L552-621,
  `RIDGE_POINTS`, `RIDGE_HALF := 3.0`). So the moment the ridge takes over, the path stops being a visible road.

Find out exactly where image4 was taken: match the river bend and hills against captures along Logan → overlook →
ridge. Then make **one continuous, unmistakable road** from the lake all the way along the ridge path to the cover
position:
- a worn dirt road wide enough to read from the saddle and from 50 m away;
- wheel ruts or a trampled centre, edges that blend into the grass, and no grass or fern instances growing on it;
- the same material at the lake-to-ridge seam, with no visible break.

Prove it with a flythrough (ffmpeg MP4) and stills at 5 points, including image4's exact view, with the HUD hidden.
Gate it: sample the albedo along the route centreline and fail if any 10 m stretch reads as grass.

## F9. The road to the auction: half-appearing trees (image6) and riding through mountains

**Trees (image6):** the big oak at the gates is drawn as dark, flat, half-transparent cards: the crown is missing its
middle and lower leaves. Suspects: `src/episode2/extras/auction/oak/auction_oak.gd` (`LOD_FAR := 60.0` hands over to "a
trunk and a few big cards"; the U5 LOD from `c308e0a5`), the leaf card alpha (scissor vs blend, mip bleed on
`oak_leaves.png`), and the auction road's other trees popping in by `visibility_range`. Capture the approach every
10 m from 150 m down to the gate. The crown must read as a full, solid oak at every distance, with no
pop-in or hand-over the eye can catch (cross-fade the LOD with `visibility_range_fade_mode`, or move the hand-over
further out). Same check for every tree along the auction road.

**Mountains:** "The player is actually going through mountains to get there." C7 (`cae62c31`, `4b382c7b`) moved the
auction off the lake trail's fork (`auction_road.gd` `ROAD_YAW := PI * 0.25`, `Ep2LakeLandform.ROAD_FROM/ROAD_YAW`). The
road now probably cuts through the landscape's mountain or hill instances (`src/episode2/art/ep2_lake_landscape.gd`
"ShoreAndMountain" scatter, or the river-cover hills). Do a top-down trace of the road against every mountain and hill
mesh, with the intersection length in metres. Then, per the founder's answer from §0: **tunnel** (portal, timber
supports, lantern light, walls and ceiling, collision, sound) or **re-route** (move the scatter off the road corridor,
or bend the road round the mountain, and keep the map in `tools/ep2_map/build_map.py` true). Also "the road to the
auction ground is a complete fuck up": drive it yourself on horseback end to end, and list every visual or physical
fault you find (seams, floating props, road edges, the claim wagon, the ambush cover) before you fix any of them.

## F10. Day-88: the dock cutscene, the flag, and the Sharps riflemen

All in `src/episode2/chamber/river_cover.gd` (`ep2-fort-knox-arc` for the downstream locks).

**The dock beat ("the video"):** it's an in-engine scripted beat, not a film. `RICH_*` ~L110-119, `UTAH_*` ~L107-136,
`_rich_state`, `_utah_state`, `_ik_carry`. The founder wants it coherent:
1. **Rich and Utah are both on the dock, waiting together** from the start (not Rich walking out of the warehouse while
   Utah works the crane).
2. Each one **faces the shipment** as it arrives, so the grab lines up with it.
3. They **carry it together**: two hands each on the crate, real hand contact (the spatial-fit probe under 2 cm), and a
   matched walking pace.
4. **Then** they say their lines (`RICH_LINE`, `UTAH_LINE`), voiced (F2), facing Lil Blunt or each other.
5. **Rich's walk isn't spastic** (same per-frame bone-jump measurement as F4).

**The flag:** the red pennant on the crate (`river_cover.gd` ~L1126, `_mat(Color(0.78, 0.13, 0.08))`, "Pennant") becomes
the **GM logo flag**. "I told you that the red flag should rather be the GM logo flag." Use the project's GM logo art
(for example `src/episode2/extras/auction/gm_logo_disc.png`, or the founder logos used on the vault floor and the
weapons). A cloth-like flag with the logo on both sides, readable from the ridge through the Sharps scope. Check
`ep2_shipment_crate.gd` too (Tabs spins the same crate).

**The riflemen:** "The men who have Sharps rifles aren't shooting Lil Blunt in the distance!!! ... And Lil Blunt is
hardly able to shoot them until he is up front!!!"
- The ridge watchers (`WATCH_POSTS`, ~L1708-1849): `WATCH_RANGE := 34.0`, so they only engage within 34 m, and they
  carry **Winchesters** (`Ep2HammerLoadout.RIDGE = [WIN, WIN, WIN]`). Also check the raft riflemen (`MAN_RANGE := 90.0`,
  `MAN_HIT_CHANCE 0.2`). Identify exactly which men the founder means, and check whether their model visibly holds a
  long rifle.
- Give the long-gun men **real Sharps-range engagement**: they spot, tell (the muzzle glint), and fire from long range,
  with a fair hit chance that falls off with distance and cover (the barracks wall). The audio and the tracer or dust
  puff must make it obvious where the shot came from. Keep it survivable (3-heart cap; `ep2-gunplay-feel`).
- **Player hits at range:** measure why distant men can't be hit. Hit capsule radius 0.42 (`_watcher_on_ray`), ray cap
  260 m, and the gun's spread (`ep2_winchester.gd` `HIP_SPREAD_DEG 2.6`, `ADS_SPREAD_DEG 0.62`, scope 0.05). At 100 m
  a 0.62° sigma is about 1.1 m, so ADS Winchester shots mostly miss a 0.42 m capsule. Also check whether the ray
  starts from the camera, and whether any LOD or occluder mesh blocks it. Make the Sharps (scope) and an aimed rifle
  reliably hit what the reticle covers at range, and make the hipfire spread honest. Gate: scripted aimed shots at
  50 / 100 / 150 m hit a stationary man at least 90% of the time with the Sharps scope.

## F11. The auction hall: people, auctioneer, band, Jack Hammer, the heist film

"The auction house is improved, but everyone in it is a complete failure, including the auctioneer. The band is hideous
and incoherent. Everything has actually become worse. Jack Hammer is just standing there." And: "The auction video is
absolute incoherent trash".

Files: `src/episode2/chamber/ep2_auction_house.gd`, `src/episode2/extras/auction/` (`band_play.gd`, `crowd_extras.gd`,
`crowd_more.gd`, `seated.gd`, `spectacle.gd`, `heist.gd`, `grand_dress.gd`), the film
`src/episode2/cinematic/ep2_heist_film.gd` with `film/ep2_heist_film.ogv` and `tools/ep2_film/heist_film.json`
(C12 Seedance 2.5, `e6a43678`). Prior work: C9 (band moved), C10 (gestures), C11 (seated crowd), C12 (film),
`9b3dfb81` (back-door panic).

1. **Capture the whole auction as the player sees it** (enter, sit or stand, bidding, the heist, the panic) as a video,
   and write a beat-by-beat list of what is wrong: who pops, slides, clips, T-poses, faces the wrong way, stands
   idle, or holds an instrument wrong.
2. **The auctioneer:** at the block, facing the room, with a gavel or a gesture per lot, voiced lot calls (F2), and he
   reacts to bids and to Hammer.
3. **The crowd:** seated people sit properly (hips on seats, feet on the floor: B5/C11 measures), react to bids
   (paddles, heads turning), and react to the robbery (stand, duck, flee out the back door, as in `9b3dfb81`).
4. **The band:** coherent and believable, or cut. Every player's hands on the instrument (under 2 cm), motion matched
   to the music, nothing interpenetrating. If it can't be made good with the rigs we have, recommend a smaller band
   (one fiddle and one piano player done well) instead of a "hideous" large one.
5. **Jack Hammer acts:** he enters, bids, and makes the steal (`STEAL_LINE` "Change of plan, auctioneer. The pot rides
   with me.", `BOARD_LINE`) **in-engine**, with his crew moving on his cue. He must never stand idle through his own
   heist (`ep2-jack-hammer-character`, `ep2-promised-actor-beat`).
6. **The film:** the current Seedance film is "incoherent". Per §0, either re-shoot it with a coherent shot list
   approved by the founder (cost first), or replace it with the in-engine heist from point 5 and cut the film. Recommend
   in-engine: it can't drift from the hall the player is standing in.

## F12. Auction signage fits the world (image5)

Image5 (circled): "AUCTION HOUSE" plus a second sign below it, both flat **Label3D** text (`ep2_auction_house.gd:354`
`_label("AUCTION HOUSE", ...)`, `auction_road.gd` ~L559 and ~L795, `heist.gd` `_make_pot_sign()` ~L1318). They read
as plastic game text floating on the facade. Replace every auction sign with **painted-board signage in the town's
style**: weathered timber boards with hand-painted serif lettering, nailed or hung from brackets and chains, matching
the town signs (`ep2-gold-rush-town`, `ep2-town-facades`, and the Stockpile header in `stockpile_site.gd` ~L128). Bake
the lettering into a texture, or use a mesh with proper material and lighting, never an unlit Label3D. Also review the
"plastic" look of the hall and its grounds: PBR roughness, too-saturated or flat colours, missing wear and grime,
uniform lighting. Use `ep2-hyperreal-scene-pipeline` with the town as the reference, and grade the result
(`art-direction-fidelity-check`).

## F13. Gate guards hold the golden Thompsons correctly

C8 (`fdce3228`): `auction_road.gd` `GATE_GUARDS` ~L123-131, `TOMMY_GLB thompson_gold.glb`, ~L571-610. The founder
says they are "not holding them correctly". Measure with the spatial-fit probe:
- the right hand on the pistol grip, trigger finger along the guard;
- the left hand on the fore-grip or under the barrel (not on the drum);
- the stock against the body;
- the carry the founder confirms in §0.

Hands within 2 cm of their grip points at every frame of the idle and the talk gesture. Compare against B1's Inferno
grip fix (`10355a22`, `d5164f76`) and reuse its IK approach.

---

## F14. More variety in what Lil Blunt says when he shoots bears and Hammer's men

The founder, after writing the brief: "little blunt needs to have more variation of phrases that he says when he shoots
the bears on the ridge and Hammer's men".

**What it was:** `interlude_base.gd` `_pay_combat_kill` (every FPS room: the woods, the lake trail ambush, the day-88
ridge) played the same take `ep2_vo_bear_down_1` ("Gotcha, bear!") for every bear, and for a man only drew a silent
"LIL BLUNT — GOT HIM!" text toast (also an F2 subtitle).

**Done in session `peaceful-johnson` (2026-12-06), before this build session:**
- `assets/ep2-voice-bank.json`: `bear_down` grew from 12 to 18 lines; a new `man_down` category of 14 lines for Hammer's
  men. Recorded in Lil Blunt's locked voice (`HMGfKwZCRujgXyRDUW0b`) through `tools/ep2_voice/build_bank.py` +
  `scripts/generate_audio.py`, loudness matched to the existing bank.
- `Ep2Interlude.next_kill_line(bear)`: a static shuffle bag per category. Every line plays once before any repeats, the bag
  carries across rooms, and a round never opens with the line just heard. The kill reaction is voiced, never a toast.
- Gate: `tests/ep2_kill_bark_variety_test.tscn`.

**Still for this session:** hear it in play on the real ridge path (bear, watcher, raft rifleman), and check the lines
don't step on Rich/Utah/the trail lines (they stay quiet while `_hold > 0`). If the founder wants lines specific to the
place (the Shipment, the river, "man overboard" for a raft rifleman), add a category per context rather than mixing
them into the shared pool. Keep his character: chill, friendly, never cruel.

## Done means

For **every** item:
- a before/after board next to his screenshot (where there is one), taken from the player's eye on the real play path;
- a gate that **fails on the old build** (mutation-checked) and passes now, pinned in CI;
- shipped to master with the CI deploy and butler "Pushed to ..." proven;
- STATUS.md and the vault log updated (SHA, build tag, "not founder-verified", and "what the last fix missed" for
  repeats).

At the end, give the founder a **short** hard-refresh checklist in play order: the stables text (F1), the miners (F3),
Rich (F4), the Stockpile (F5), the lake mount and the patched horse (F6/F7), the ridge road (F8), Day-88 (F10), the
auction road (F9), the hall (F11-F13), and the kill lines anywhere he shoots (F14). Each line says where to go and what he should now see.

Recommended model for this session: Opus tier (claude-opus-4-8 or better). Most items are repeats with hidden causes,
and they need debugging across several systems.
