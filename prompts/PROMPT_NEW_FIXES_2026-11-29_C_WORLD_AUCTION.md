# New Fixes 2026-11-29 — Session C of 3: town buildings, routes and the map, the auction

You are fixing part of the founder's "New Fixes" report. Sessions A (rollback, economy, hits, text, audio, video, and
the stats board and wanted-board flicker) and B (characters, rigs, spatial fit) run in parallel on their own
branches. **Do only the items below.**

## Before you start
1. `git fetch origin master && git merge origin/master`. Read `CLAUDE.md`, then
   `.claude/context-manifests/default.md`. Load only what each item names.
2. Read `docs/founder-feedback/2026-11-29_new_fixes.md` and look at the images in
   `docs/founder-feedback/2026-11-29_new_fixes/`. Several of these items are repeats the founder reported "weeks ago".
   Before writing code, find out why the earlier fix did not hold (`git log -S`, old STATUS entries).
3. Skills for every item: `ep2-world-common-sense`, `see-it-yourself`, `ep2-sightline-proof`,
   `ep2-revisit-route-integrity`. Use `ship-visual-proof` for any material or geometry change.
4. **Shipped check (done 2026-11-29):** all branch work up to today is already on master, so these bugs are in master.
   One 2026-11-11 commit, `7e5e9fbb` on `ep2/bugfix-2026-11-10-superagent` (Inferno's return path among other
   things), never merged. Read it for C6, but do not merge it as is.

## Items — town buildings

### C1. Roofs: the treasury, every building, and Rich & Utah's Armory
- Image07: the treasury's roof is open above the doorway, and sky shows through.
- Images 08 and 09: the gables and eaves on many roofs are incomplete or open.
- Rich & Utah's roof is still not fixed after weeks.
- Source: `tools/ep2_blender/build_town_kit.py`. Town layout: `src/episode2/chamber/ep2_gold_town.gd` (`LAYOUT`,
  `Bldg_Treasury` ~L38/48). Armory: `ep2-armory-two-story`.
- Close every roof: gable end walls, ridge cap, eave fascia and soffit, with no open seams.
- Prove it with a ray audit (`ep2-solid-models`, double-sided where needed) and with captures from the street, from
  the side lanes, from inside, and from above.

### C2. Windows look boarded shut (image09, circled)
Some windows read as blank or boarded. Give them glass, frames, curtains or a lit interior behind them. Skills:
`gm-game-episode2-town-windows-doors`, `ep2-doors-windows`. Do not break `ep2_town_glass.gd`: session A is routing
pickaxe hits into it.

### C3. Lil Blunt must be able to walk all the way round the Reserve
Remove or move whatever blocks its back and sides: collision, props or lot fences. The Reserve placement came from
P1-8 (it faces the church). Prove it with a walk-round capture and a path test.

### C4. The Stockpile needs serious work (image10); use CAD
Rebuild it as a believable gold-rush stockpile: ore bins and chutes, a headframe or hoist, a sluice, carts on rails,
graded piles, fencing, a weighing scale, a lean-to. Use CAD for the hard-surface pieces. Skills:
`ep2-town-cad-furniture`, `gm-game-3d-tools-setup` (FreeCAD), `ep2-blender-props`. Keep the wheelbarrow workers
(`extras/stockpile/stockpile_workers.gd`) and the streamed-pack budget (`ep2-streamed-extras-web`).

## Items — routes and the map

### C5. Inferno drives through the Reserve; he must drive round it and cross a bridge
- He currently arrives through the Reserve, and probably leaves through it on his way to Blondie
  (`woods_quad.gd` L21, `gold_town.gd`, `src/episode2/actors/ep2_town_quad.gd`).
- Route him round every building.
- Add a real bridge over the river **and** the railway on his road. It must be built in 3D and drawn on the region
  map: `src/episode2/ui/region_map.gd`, `tools/ep2_map/build_map.py` (it already inks the river).
- Prove it with a top-down route trace that has zero building intersections. Session B's spatial-fit probe is
  available when it lands.

### C6. The shore trail is still missing (images 15 and 16)
The objective says "Follow the shore trail to the river overlook" (`logans_lake.gd` ~L436, `WALK_ON_Z` ~L91), but no
trail can be seen on the grass. Build a visible worn path from the lake shore to the overlook, decal or mesh, that
the player can follow without the HUD. Do the same check on the road to the auction. Skills: `ep2-lake-trail-residuals`,
`ep2-living-woods` (path look). The founder has asked for this many times, so prove it is live on itch after the
deploy.

### C7. The auction appears out of nowhere, and in the wrong direction
- It pops in instead of being seen from a distance. Show it far off with a LOD or impostor, smoke, flags or lights.
- It is not where the map says it is. Make the road (`src/episode2/chamber/auction_road.gd`) arrive from the direction
  the region map shows. Fix whichever is wrong, the map or the world, and keep the two consistent.

### C8. The men asking for papers: spoken dialogue and golden Tommy guns
- They must speak in recorded voices, not text. Use the existing voice pipeline: `ep2-voice-id-lock`,
  `ep2-speech-no-subtitles`, `town_voice_bank.gd` pattern.
- They hold golden Tommy guns. The Golden Thompson model already exists in the armory stock (`ep2-armory-new-stock`),
  with hands gripping it properly.
- Identify the beat first: the claim-wagon clerk (`auction_road.gd` CLAIM, ~L56/539), or the gate men at the
  "AUCTION GROUNDS · NUMBERS TAKEN HERE" arch (image17).

## Items — the auction hall (image18)
Read `prompts/PROMPT_EPISODE2_AUCTION_HEIST_UPGRADE_CLOUD_2026-11-29.md` and today's heist STATUS entries first.
The founder's new note changes that brief: **the theft becomes a film.**

### C9. Stage layout
Put the band on the stage where the XAUt is now, and move the XAUt to the opposite side of the stage. Files:
`src/episode2/chamber/ep2_auction_house.gd`, `extras/auction/band_play.gd`, `spectacle.gd`, `grand_dress.gd`.

### C10. The auctioneer moves erratically; the band holds their instruments badly
Measure the jitter and fix its cause, as in session B's B6 (Rich). Put the band's hands on their instruments with real
contact: fret and strum, bow, keys. Skill: `ep2-prop-contact-animation`. If session B's probe has landed, use its
hand-contact check.

### C11. Fill the hall and seat people
Seat people in the seats, using sit poses from `ep2-saloon-drinkers` and `extras/auction/crowd_*.gd`. Dress the empty
space: lamps, bunting, a lectern, crates of lots, a clerk's table, standing spectators at the back. Stay within the
web frame budget.

### C12. The theft as a Seedance 2.5 film through Muapi, then back into play
Make the theft a film generated with Seedance 2.5 through Muapi. Skills: `ep2-seedance-film`, `ep2-cinematic-cutscene`,
`ep2-film-always-plays`, `ep2-film-loudness`. When the crew bursts out of the door, cut back into the game on that
exact frame and position (`ep2-no-blackouts`, `ep2-seamless-transition`). Lil Blunt can then choose to chase them, so
reuse today's in-engine getaway (surrey, crew, loot) for the chase. The film is paid per call: get the founder's
approval of the shot list before spending.

## Done means
Each item has a before and after capture, from several angles for buildings. Also: STATUS.md entry, vault log entry,
`scripts/ship-to-master.sh`, and a proven master deploy before you say "live". Files you share with A and B:
`ep2_gold_town.gd`, `gold_town.gd`, `woods_quad.gd`. Merge master before shipping, and keep both sides on any conflict.
