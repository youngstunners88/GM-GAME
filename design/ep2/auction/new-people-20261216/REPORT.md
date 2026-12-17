# Episode 2 — Auction hall: the new rich crowd (2026-12-16)

Worktree: `/home/kofibeatz/.cache/gm-auction-new-people-20261216` (branch `feat/ep2-auction-new-people`, off `origin/master` fd92b8db).
Status: built and validated locally on 2026-12-17; **not founder-verified** (deployment proof in the ship section below).


> **2026-12-17 (Claude, after the founder chose "fix and ship"):** the 7 created characters were first held (13 shipped in
> `082180d3`), then repaired and put back. Fixes in `tools/ep2_motion/rig_onto_town_skeleton.py`, both opt-in:
> `GOWN=1` binds everything below the crotch to Hips with a 0.35→0.15 same-side thigh share, so the 4 gowns sway instead of
> splitting/skewing with each leg; `CLAP_AS=Cheer` swaps the women's Clap (it splayed both arms) for their own Cheer;
> `ARM_TAIL=1` counts everything past the hand joint as arm, which removed the **magnate's right hand stretching into a long
> slab** in every clip (that was the "slab across the baron"). The banker's wife and widow overskirts were also 8 mm from the
> skirt and the skirt poked through in patches: the overskirt is now 3 cm clear (`build_auction_rich.py` profile + their source
> GLBs). Gates after the fix: new people 29/0 (20 rows), road 145/0, residuals 312/0, hall people 6/0, extras pack
> 188,245,440 B (gate 199,229,440), presence gate 33 named + 436 shipped. The created people are still simpler (MPFB2) than the
> Tripo founder models.
>
> The founder's `New Auction people/` folder holds exactly the 13 supplied GLBs (same names and bytes as the intake) plus 16
> reference sheets; all 13 GLBs are in the hall. The 3 sheets without a GLB (extra gunman/enforcer, top-hat gunman, bowler
> satchel man) were not modelled.

## What was delivered

- **13 of 13 supplied founder GLBs kept** (8 men, 5 women); **0 rejected** — every supplied GLB is a distinct, complete, period-appropriate person and none duplicates another supplied GLB, an existing Episode 2 person (incl. the 3 Tommy gangsters, the band, checkers, hotel Scarlett/Daisy, MPFB extras, town roster) or a created character. Final model table below.
- **7 created characters**: exactly **3 gold-jewellery men** (`auction_baron`, `auction_banker`, `auction_magnate`) and **4 high-class women** (`auction_dowager`, `auction_heiress`, `auction_bankerwife`, `auction_widow`), built with **MPFB2 (MakeHuman CC0 assets) + Blender-authored 1880s outfits and gold jewellery** (Tripo credits spent: **0**; Tripo API balance 10.0 before and after; the Tripo web app is signed out and could not be driven).
- **20 unique new GLBs** in `src/episode2/extras/people/auction_*.glb` (13 kept + 7 created), each its own file, on the shared 24-bone town skeleton, 9 clips (`Idle, Walk, Talk, Greet, Observe, Rest, Alert, Cheer, Clap`), **12,002–15,862 tris**, **505,716–992,124 B** (hard cap ≤ 1,000,000 B), textures max 1K JPEG (skin 1024; hair cut-out 256 PNG; cloth/shoes smaller; gold is an untextured gold-colour material that reads bright under the hall's lamps in the Compatibility renderer).
- **7 new recorded voice slots / 56 lines** (`auction_<slot>_<nn>`), 18 goldmine-bucketed (32.1 %) and 38 period generic, premade ElevenLabs voices on the free-plan key, 16 kHz q1 Oggs in `src/episode2/extras/audio/town/` totaling **832,637 B** (mean 3.41 s, range 3.14–5.51 s).
- **Autonomous rich-crowd chatter**: `src/episode2/extras/auction/auction_chatter.gd` — one positional `AudioStreamPlayer3D` on every new person, one ambient line at a time, seeded per-knot exchanges, shuffle bags, 30 % goldmine bucket deck with no consecutive goldmine lines, 18 s speaker-repeat guard, scripted-line ducking/far-from-stage rule, no captions/subtitles.
- **Placement**: `src/episode2/extras/auction/new_people.gd` with 20 rows in 8 conversational knots, wired in `ep2_auction_house.gd` right after `CROWD_MORE`; `ep2_extras.gd` carries 20 `AUCTION_*` constants + `AUCTION_CAST`. `BUILD_CALLS` stays 64; the hall builds in **60 calls** (measured by the new test and the Logan stall gate).
- **Pack**: streamed extras pack **188,271,456 B** (gate 199,229,440 B; **10,957,984-byte headroom** after all new art/audio). Main pack measured fresh below. Sources of existing extras art were **not deleted**; 20 existing extras textures were switched from lossless (mode 0) to lossy WebP q0.72 imports (the 2026-12-15 Tommy precedent) and the 33 loose textures Godot extracted from the new GLBs use lossy q0.72 imports — this is what made the room.

## Workstream A — supplied GLBs: intake, fingerprints, keep/reject

Raw inputs were copied read-only to `.farm/auction-people/src/` (raw 150–165 MB files are never committed). Pre-shrink: `.farm/auction-people/step/*` for the smaller `auction1.glb` / `auction chick5.glb`, `step2/*_s8.glb` for the 11 heavy raw GLBs (`gltfpack -noq -kn -km -si 0.008 -sv`). Contact pairs (full body + 85 mm head) were rendered headless for all 13 at `.farm/auction-people/contact` and copied to [`contact/`](contact/) (31 files incl. `sheet_1..4.jpg`, `refs_sheet.jpg`).

Fingerprint audit (`tools/ep2_forge/glb_fingerprint.py`): 13 supplied GLBs → **13 distinct mesh SHA-256 and 13 distinct texture SHA-256**; the 30 existing `src/episode2/extras/people/*.glb` → 30 distinct hashes; **overlap 0**. Fingerprints: `.farm/auction-people/fingerprint_step.json`, `fingerprint_existing.json`.

All 13 references mapped to a supplied GLB were matched (13 of 16 sheets); the three unsupplied reference sheets are: reference row 2 col 2 (extra gunman/enforcer), row 2 col 4 (top-hat star gunman), row 3 col 2 (bowler satchel man). They were not supplied and were not recreated (the supplied set is taken as given).

| Supplied file | Source tris / bytes | Identity (contact boards) | Matched reference | Decision | Final id / GLB |
|---|---|---|---|---|---|
| `auctio4.glb` | 4,958,646 / 162.1 MB | black frock coat + hat, moustache, gold watch chain | row 1 col 3 | KEEP | `auction_frock.glb` |
| `auction1.glb` | 51,917 / 19.7 MB | black hat, brown velvet vest, green trousers, curls + goatee | row 3 col 1 | KEEP | `auction_brownvest.glb` |
| `auction2.glb` | 4,882,970 / 146.9 MB | tan hat, red vest, grey trousers | row 2 col 3 | KEEP | `auction_tanhat.glb` |
| `auction3.glb` | 4,962,050 / 162.2 MB | brown bowler, dark plain coat | row 2 col 1 | KEEP | `auction_bowler.glb` |
| `auction5.glb` | 4,993,346 / 163.3 MB | older grey-haired man, black hat/vest, gold chain + trim, white shirt | row 1 col 1 | KEEP | `auction_greywatch.glb` |
| `auction6.glb` | 4,993,442 / 164.5 MB | black hat w/ gold band, black frock coat, green waistcoat w/ gold trim/buttons/watch chain, gold-trimmed boots | row 1 col 4 | KEEP | `auction_goldwaistcoat.glb` |
| `auction7.glb` | 4,998,504 / 164.8 MB | older grey-bearded top-hat gent, grey coat | row 1 col 2 | KEEP | `auction_tophat.glb` |
| `auction attendee 1.glb` | 4,957,328 / 162.8 MB | black hat/vest, white sleeves, moustache | row 3 col 3 | KEEP | `auction_attendee.glb` |
| `auction chick.glb` | 4,998,976 / 161.9 MB | black high-neck dress, bonnet, gold pendant | row 4 col 4 | KEEP | `auction_blackdress.glb` |
| `auction chick2.glb` | 4,991,702 / 160.7 MB | blue dress + blue hat, gold brooch | row 3 col 4 | KEEP | `auction_bluedress.glb` |
| `auction chick3.glb` | 4,845,324 / 153.5 MB | older brown dress/hat, cameo brooch | row 4 col 2 | KEEP | `auction_browndress.glb` |
| `auctionchick4.glb` | 4,938,684 / 162.3 MB | grey skirt suit, white hat, gold locket | row 4 col 3 | KEEP | `auction_greysuit.glb` |
| `auction chick5.glb` | 48,937 / 4.4 MB | black gothic tiered dress, feathered veiled hat | row 4 col 1 | KEEP | `auction_gothic.glb` |

No supplied GLB was rejected: no two supplied GLBs are the same person (distinct faces/builds/clothes and distinct texture/mesh hashes), none matches an existing Episode 2 person, and none is incomplete/out-of-period/broken. All 13 are in the hall and in `_crowd`/`_folk`.

## Workstream B — the 7 created characters

**Route and credits.** `TRIPO_API_KEY` balance: **10.0 credits before, 10.0 after (0 credits spent)**. The free balance cannot cover 7 characters plus retries and the Tripo web app was signed out (not driven). Per the licence gate, the fallback is the repo's already-licenced **MPFB2 / MakeHuman CC0** pipeline (body, face, skin/hair/eye textures, dark formal suit base from `~/tools/mpfb2-assets/pack`, CC0; the GPLv3 add-on code never ships) plus outfits and all gold jewellery authored in new Blender script [`tools/ep2_blender/build_auction_rich.py`](../../../../tools/ep2_blender/build_auction_rich.py). Each figure is one joined multi-material mesh; hair/brow/eye proxies were replaced with clean eyes/brows placed on measured face landmarks. Men's tailored hands are built at the actual suit cuffs (MPFB's body bind pose and suit asset sleeves differ at the wrist; the raw hands would float). For the 3 men's suits the dark `male_elegantsuit01` cloth is tinted charcoal / navy / burgundy; 1880s waistcoats, cravats, top hats, beards/moustaches, spectacles and gold are real geometry.

| id | Created person | Outfit / gold jewellery | Height | Source |
|---|---|---|---|---|
| `auction_baron` | Tall lean silver-bearded rail baron (British voice) | black frock coat, charcoal waistcoat w/ gold buttons, gold watch chain + fob, cravat pin, gold-rimmed spectacles, signet ring + gold cufflinks, top hat with gold band | 1.86 m | MPFB2 `old_caucasian_male` + Blender |
| `auction_banker` | Stout red-faced banker, fat moustache (wise mature voice) | navy suit, gold/blue waistcoat, double Albert chain (two gold chains) + double fob, six gold buttons, cravat pin, gold signet ring + cufflinks, top hat | 1.68 m | MPFB2 `middleage_caucasian_male` (ruddy tint) + Blender |
| `auction_magnate` | Sharp dark-haired international magnate (formal broadcaster voice) | burgundy-tinted suit, gold brocade waistcoat w/ gold buttons, gold watch chain + fob, ruby cravat, cravat pin, two gold rings/signet, gold-rimmed spectacles, bare-headed dark hair | 1.84 m | MPFB2 `middleage_asian_male` + Blender |
| `auction_dowager` | Older dowager in black and gold (bright professional voice) | black silk bustle gown w/ gold trim + hem band, gold necklace + pendant, gold brooch w/ dark gem, gold earrings, gold bracelets, five gold bodice buttons, black bonnet w/ gold pin, grey updo | 1.60 m | MPFB2 `old_caucasian_female` + Blender |
| `auction_heiress` | Young heiress in cream/gold (playful bright voice) | cream/ivory bustle gown w/ gold sash/trim, gold necklace + diamond pendant, gold tiara pins, gold earrings, gold bracelet, gold bodice buttons, ivory hat w/ gold band, golden updo | 1.64 m | MPFB2 `young_caucasian_female` + Blender |
| `auction_bankerwife` | Middle-aged banker's wife in emerald/gold (clear British voice) | emerald bustle gown w/ gold trim/sash, gold necklace + emerald pendant, gold emerald brooch, gold earrings, gold bracelets, gold buttons, gold hat, auburn updo | 1.63 m | MPFB2 `middleage_caucasian_female` + Blender |
| `auction_widow` | Burgundy/black widow (velvety voice) | burgundy bustle gown w/ black trim, gold locket, gold cameo brooch, gold earrings, gold buttons, black hat, velvet choker, black hair bun | 1.61 m | MPFB2 `middleage_asian_female` + Blender |

All created heights are within 1.58–1.90 m; clothes cover the body (only head/neck/hands skin remain); gold albedo is bright yellow-gold with `Metallic = 0` and roughness ~0.3 (Compatibility renderer has no environment reflections; a metallic material drew black in earlier coin work) and reads at 2–4 m in the captures. Gold/beard geometry is weighted with the body by the same region-aware rigger.

## Workstream C — rigging, optimisation, deform proof

- Shared **24-bone town skeleton** (identical joints to the donor): `Hips, LeftUpLeg, LeftLeg, LeftFoot, LeftToeBase, RightUpLeg, RightLeg, RightFoot, RightToeBase, Spine02, Spine01, Spine, LeftShoulder, LeftArm, LeftForeArm, LeftHand, neck, Head, head_end, headfront, RightShoulder, RightArm, RightForeArm, RightHand`. Donors: `townsman_clerk.glb` for men, `townswoman_lady.glb` for women; `ARM_R = 0.13`.
- **Rigger changes** (`tools/ep2_motion/rig_onto_town_skeleton.py`): optional `KEEP_CSV` arg (default unchanged), optional `WELD`/`WELD_EPS`, `TEX_MAX`, `JPEG_Q`, `RIG_DEBUG`; keep only base-colour textures (strip normal/metallic-roughness images — invisible at hall distance); the shoulder joint no longer samples the mesh at collar height (two Tripo women got a high shoulder and tilted arm rest, which threw Idle arms out). For the created characters, the MPFB body/suit arms are posed from MPFB's raw A-pose into the T-pose-like rest (~16° below horizontal) the town clips expect **inside `build_auction_rich.py`**, rotating only vertices weighted to the `mixamorig:Left/Right Arm/ForeArm/Hand*` groups (and building the created sleeves/hands on the lifted arm line) so gowns, bodices and waistcoats are untouched. No `prep_folk.py --tris 16000` collapse decimation was used on any Tripo mesh.
- **Optimisation**: `tools/ep2_forge/gltfpack_safe.sh` grew an optional `GLTFPACK_ANIM_HZ` (`-af`, existing callers unchanged). Final packing used gltfpack **only** with `-noq -kn -km` (+ `-si`, `-se 0.05`, `-sv`, `-sp` for founder meshes; no simplification for created multi-material meshes) and `-af 10`; every output is checked joint-for-joint and clip-for-clip by the safe script and imports in Godot 4.3. New `tools/ep2_forge/glb_compact_attrs.py` converts NORMAL (float32×3 → normalized byte stride 4) and TEXCOORD_0 (float32×2 → normalized uint16) **without** KHR_mesh_quantization (which Godot 4.3 refuses), keeping smooth normals while fitting 12–16k tris + 9 clips + 1K texture under 1.0 MB. `recompress_glb.py` (farm helper) resizes/encodes the embedded JPEGs to max 1024 px and the hair cut-out to 256 px PNG8. Result: 20 GLBs = **14,790,272 B total**, 505,716–992,124 B each.
- **Deform proof**: `deform/<id>.jpg` (20 contact sheets; REST + one frame of each of the 9 clips, front and 3/4, rendered from the final GLB). In-engine Idle clip audit in `tests/ep2_auction_new_people_test` measured **arms-out 0/12 and knee 27–33° for every new person** (fail thresholds: >1/12 arms, >46° knee). In-game captures (`captures/`) were reviewed for floating/detached parts, T-pose, and gold legibility.

### Final GLB scan (all 20)

All models: 24 joints, 9 clips `Alert, Cheer, Clap, Greet, Idle, Observe, Rest, Talk, Walk`; ≤1,000,000 B; 12,000–16,000 tris; max texture 1024 JPEG (hair cut-out 256 PNG).

| id | tris | joints | clips | height m | GLB bytes | images |
|---|---:|---:|---|---:|---:|---|
| auction_attendee | 15551 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.76 | 992124 | tripo_image_f64a11d5-afab-4f20-beff-462d81cfc1c8_0 31812 B jpeg |
| auction_banker | 14803 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.68 | 535456 | middleage_lightskinned_male_diffuse 23247 B jpeg; short02_diffuse 9215 B png; male_elegantsuit01_diffuse 4276 B jpeg; shoes02_diffuse 1861 B jpeg |
| auction_bankerwife | 14160 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.63 | 525164 | middleage_lightskinned_female_diffuse 21620 B jpeg; short03_diffuse 12101 B png |
| auction_baron | 13737 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.86 | 591428 | old_lightskinned_male_diffuse 35894 B jpeg; short04_diffuse 14032 B png; male_elegantsuit01_diffuse 4188 B jpeg; shoes01_diffuse 1747 B jpeg |
| auction_blackdress | 13783 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.64 | 797048 | tripo_image_f6d53910-dc4d-4898-becc-5346c63fdc21_0 21620 B jpeg |
| auction_bluedress | 13382 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.63 | 698232 | tripo_image_bfd68338-6e68-4be6-816d-a8837fb19082_0 25284 B jpeg |
| auction_bowler | 15862 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.77 | 852800 | tripo_image_1c98da80-d81b-46df-af6f-e8374c0f76fb_0 28007 B jpeg |
| auction_browndress | 12002 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.60 | 628020 | tripo_image_a5b38e89-e912-46e6-81ec-66c1a987762e_0 34383 B jpeg |
| auction_brownvest | 13351 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.75 | 954268 | db376712_c615_44c5_90cf_3958a285e25d_base_color 106509 B jpeg |
| auction_dowager | 13213 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.60 | 572056 | old_lightskinned_female_diffuse 28114 B jpeg; short04_diffuse 14032 B png |
| auction_frock | 15623 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.79 | 862424 | tripo_image_a425c001-5120-4cf0-88b2-f8d63243c4c9_0 26939 B jpeg |
| auction_goldwaistcoat | 15200 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.76 | 926484 | tripo_image_854deff1-f961-4b82-b538-7b4cff2f408e_0 31221 B jpeg |
| auction_gothic | 13103 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.67 | 924784 | tripo_3f5e5d36_1444_4ac3_b96d_1ce981facb7b_base_color 55176 B jpeg |
| auction_greysuit | 15348 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.66 | 859560 | tripo_image_a13f31c6-8ecd-4a7d-9284-31b6e6e6e11e_0 38506 B jpeg |
| auction_greywatch | 15538 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.74 | 895260 | tripo_image_dc917e48-0282-4ae7-991f-931dd09de1bd_0 44042 B jpeg |
| auction_heiress | 14939 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.64 | 547516 | young_lightskinned_female_diffuse 26989 B jpeg; short02_diffuse 11513 B png |
| auction_magnate | 13578 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.84 | 505412 | middleage_lightskinned_male_diffuse2 24860 B jpeg; short03_diffuse 6136 B png; male_elegantsuit01_diffuse 4514 B jpeg; shoes01_diffuse 1747 B jpeg |
| auction_tanhat | 12264 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.73 | 604448 | tripo_image_9941f2c4-11bd-4333-b5e7-d96bbac1e5c7_0 39966 B jpeg |
| auction_tophat | 15795 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.80 | 943164 | tripo_image_dcc2c934-8fb2-4e98-ab91-e194f2ec27f8_0 39447 B jpeg |
| auction_widow | 13678 | 24 | Alert,Cheer,Clap,Greet,Idle,Observe,Rest,Talk,Walk | 1.61 | 574624 | middleage_lightskinned_female_diffuse2 18460 B jpeg; short04_diffuse 4656 B png |

## Workstream D — cast, placement, integration

Final cast table with voice slot, knot and mark is in [`CAST.md`](CAST.md) (all 20 rows; test verifies every id appears). Knots: `gold_front` (created gold trio, right front floor by the rail facing the block), `gold_left` (three founder men with gold chains/waistcoat, left front floor), `porch` (three inside the porch doors), `women_left` (created dowager/widow/bankerwife in the left standing room), `men_right` (tophat + attendee), `women_right` (heiress + grey suit near the right bleacher front), `women_left_front` (blue + black dress near the left bleacher front), `benches_left` (bowler + gothic dress between the benches).

**No-go audit** (new test, passes): every mark is inside the hall, off the centre aisle (`|x| < 1.4`), §0.55 m from every `SERVERS` route segment, `JACK_WAY_IN`, `JACK_MARK`, `RENEGADE_MARK`, `POT_AT`, `DESK`, `XAUT_CRATE_POS`, the doorman, heist crew marks and `JACK_WAY`/`OUT_WAY`, and `RUN_LANES`/`RUN_CORRIDOR`; ≥0.55 m from every other standing person (designed minimum 0.81 m existing person, internal knot spacing 0.81–1.10 m); no shared-model twin within 3 m (all new paths unique and disjoint from existing hall paths). The existing road test (145 checks) still passes including full-house closest-pair ≥0.6 m, seats taken, servers clear and centre aisle open.

**Behaviour**: each new person is created by `house._person(path, pos, height)`, named `AuctionCrowd%d`, faces block/partner, holds `Idle` with a seeded random loop seek, gets `_solid(pos.x, pos.z, 0.28, 0.28)`, joins `_crowd` and (through `_folk = _crowd + ...`) `_folk`; `_react()`/Cheer/Clap, `_flee()` Alert, fall-on-shot and `_tick_anim_lod` apply unchanged. A chatter node is attached as a child of the house in the same step and `Ep2AuctionHouse.tick()` calls its `tick(delta, p)` (no per-person `_process`). No existing layout constant, list, mark or behaviour was changed; `STAND_FIX`, `BIDDERS`, `WATCHERS`, `SERVERS`, `BAND`, etc. are untouched. `BUILD_CALLS = 64` unchanged; measured hall slices **60 calls** (most people in one slice 5; Logan stall gate 7/7).

## Workstream E — voices and chatter

### Voice slots (all premade ElevenLabs voices, free-plan account)

| Slot | voice_id (premade) | ElevenLabs voice name | Lines | Goldmine lines |
|---|---|---|---:|---:|
| `auction_baron` | `JBFqnCBsd6RMkjVDRZzb` | George — Warm, Captivating Storyteller | 8 | 3 |
| `auction_banker` | `pqHfZKP75CvOlQylNhV4` | Bill — Wise, Mature, Balanced | 8 | 2 |
| `auction_magnate` | `onwK4e9ZLuTAKqWW03F9` | Daniel — Steady Broadcaster | 8 | 3 |
| `auction_dowager` | `hpp4J3VqNfWAUOO0d1Us` | Bella — Professional, Bright, Warm | 8 | 2 |
| `auction_heiress` | `cgSgspJ2msm6clMCkdW9` | Jessica — Playful, Bright, Warm | 8 | 3 |
| `auction_bankerwife` | `Xb7hH8MSUJpSbSDYk0k2` | Alice — Clear, Engaging Educator | 8 | 2 |
| `auction_widow` | `pFZP5JQG7iQjIQuC4Bku` | Lily — Velvety Actress | 8 | 3 |

**Honest free-plan voice limit:** both laptop free accounts expose the same 21 premade voices — only 7 female premades, and **all 7 were already assigned** elsewhere in `assets/town-audio.json` (`storeskeeper`/`hotel_receptionist` Sarah, `bob_girl`/`daisy` Laura, `hotel_belle` Alice, `dressmaker` Matilda, `braided_girl` Jessica, `lady` Bella, `scarlett` Lily). A premade-only female voice distinct from every active premade in the bank is therefore impossible on the free keys. The three male slots use **unused** premades (George, Bill, Daniel); the four female slots use the four closest unused-for-this-hall premades (Bella, Jessica, Alice, Lily) and each voice's `source` field in `assets/town-audio.json` names the existing share and the reason; no locked/founder voice was touched. Replacing one of those four slots with a fresh library/paid voice would need a paid account or an unused female premade from ElevenLabs (none exist on this plan). 13 kept founder people share these 7 new slots by gender/age group for knot chatter; all 20 new people have their own positional player.

**Line bank:** 56 lines, ids `auction_<slot>_<nn>`, 18 in the `goldmine` bucket (32.1 %) and 38 generic 1880s rich-people lines. Canon points voiced in the 18 goldmine lines: GOLD Rush Auction 7 days/one pool/pro-rata; 1 GOLD = 2 Diamonds value (half ETH or all); 20 % of Diamonds burned; 100-day linear vest 1 %/day; day-10 early claim keeps 10 %/forfeits 90 %; late claim costs nothing; Fort Knox 35 % mining → wBTC rewards, 60 % Day-88 / 40 % Day-288 pools, 288–2,888 day stake, melt triple stake up to 900 %/1,000 %, Gold Vein two XAUT pools at Day 288/888, each XAUT one Troy ounce in a Swiss vault, deflationary; Gold certificates next season. No modern crypto-bro jargon beyond the protocol nouns already in game.

**Recording / spend:** ElevenLabs free account (first pass 3,555 characters produced mean 4.75 s takes that could not satisfy the ≥6 lines/30 s target under the required timing holds; all 56 lines were then rewritten to shorter 4–8-word period lines and re-recorded for 2,232 characters). **Characters spent on this feature: 5,787** (account used 9,174 / 10,000, 826 remaining). **56 Oggs, 832,637 B total**, encode `{rate:16000,q:1}` in `src/episode2/extras/audio/town/` (streamed extras); durations 3.14–5.51 s, mean 3.41 s; bank regenerated by `scripts/generate-town-audio.mjs` (296 ready lines, +56; no hand-edited bank; zero new lines parked in `lines_pending_rerecord` — the single pending entry is the pre-existing hotel Rich line). I could not audibly listen (no ears in this shell); durations/levels were checked with ffprobe/receipts and the files decode and play in engine tests.

### Runtime chatter (`auction_chatter.gd`)

- One `AudioStreamPlayer3D` per new person (20), `bus="SFX"`, `unit_size=16`, `max_db=2.5`, `max_distance=34`, head height `height*0.92`; `MAX_VOICES = 1`. Plays through `Ep2Speech.play_3d(player, take, dist, TALK_REACH=16.0, DUCK_DB=-10.0)`; only ids where `Ep2TownVoiceBank.stream(id) != null` are chosen.
- Per-knot timers (6–14 s rest), seeded RNG (`DEFAULT_SEED=20261216`), per-slot/bucket shuffle bags (no immediate repeat; goldmine bag not refilled until exhausted), 30 % goldmine bucket deck with ≥2 generic lines between goldmines (never back-to-back), 18 s speaker-repeat guard on each shared slot, 2–3 line exchanges of distinct slots (pairs 2, trios mostly 3), 0.3–0.8 s line gap, hold `take.length + GAP + randf(2.0,5.0)` before the next exchange.
- Player must be inside the hall (`house.inside(p)` and `p.z > Z0 + 1.0`), phase in `calls`/`jack`/`after`; `""`, `left`, `steal`, `flee` stop chatter (panic phases never restore over `_flee`'s Alert); dead people are skipped; dead speakers never talk. **Scripted-line policy:** while `house._talk_left > 0.05`, a line may only play from a speaker **more than 6 m from the stage footprint** and at **-6 dB** (`VOICE_FAR_DB`), else it waits — all 8 knots are >7.5 m from the stage. This far-from-stage reduced-volume rule is logged per line (`ducked`, `volume_db`, `talk_left`, `who`, `exchange`) and proven by the test. No `_say`, no `Ep2Speech.line_id`, no HUD/caption speech, no subtitles; `chatter_log` capped at 128 with `{at,id,speaker,bucket,knot}` plus those proof fields.
- **Measured (new test, deterministic seed, 45 s stepped inside the hall while calls run):** 9 ambient lines; **3 exchanges / 6 lines inside the first 30 s** (target met); 2 of 9 lines goldmine (22 % in this 45 s window; the deck is 30 % long-run; test bound 15–40 %); no overlap (next start ≥ previous take + GAP); no consecutive goldmine or repeated take; every line under a scripted line ducked at -6 dB from a >6 m speaker; no dead speaker; fixed-seed repeat is identical; all 56 ids ready. The same numbers were measured on dedicated test runs after cleanup.

## Workstream F — pack, gates, captures

### Pack bytes

- Baseline worktree extras pack (fresh import, `pack_extras.gd`): **197,251,232 B** (1,381 files), gate **199,229,440 B**.
- Space made without deleting founder art: 20 existing extras textures (largest lossless mode-0 `.ctex` entries, old `.ctex` total **27,979,086 B**) switched to lossy WebP `compress/mode=1, compress/lossy_quality=0.72` in their `.import` (list `.farm/auction-people/lossy_imports.txt`); 33 loose textures Godot extracted from the new GLBs likewise lossy q0.72; no existing art removed.
- New art: 20 GLBs 14,790,272 B source; Godot scenes + extracted textures + `.import`; 56 Oggs 832,637 B. New people textures are extracted loose JPG/PNG next to the GLBs (same convention as the existing people) so `pack_extras.gd` packs their lossy `.ctex`.
- **After: extras pack 188,271,456 B** (1,601 files) = **10,957,984-byte headroom** (10.96 MB under the 199,229,440 B gate) — measured after all new GLBs/audio/imports. Main `index.pck`: **198,441,488 B** local nonthreaded Web export (0 script/parse errors; 787,952 B under the 199,229,440 B gate); fresh-clone `pack-gate-fresh.sh` run in the ship gate below. Nonthreaded Web export extras pack rebuilt from the same import: **188,271,456 B**..

### Gates (all run in this worktree, pinned Godot 4.3)

Re-run 2026-12-17 after holding the 7 (pinned Godot 4.3, this worktree, fresh `--import`):

| Gate | Result |
|---|---|
| `tests/ep2_auction_new_people_test` | **EP2_AUCTION_NEW_PEOPLE: 29 checks, 0 FAIL** (13 rows built; 3 exchanges / 7 lines in first 30 s; goldmine 3 of 9 = 33 %) |
| `tests/ep2_lake_auction_road_test` | **145 checks, 0 FAIL** |
| `tests/ep2_residuals_1028_test` | **312 checks, 0 failed** (CI expectation raised from 256: the voice bank grew by 56 ready lines) |
| `tests/ep2_hall_people_test` | **6 checks, 0 FAIL** |
| `pack_extras.gd` | **184,318,080 B**, 1,547 files (gate 199,229,440 B; 14.9 MB headroom) |
| `scripts/check-ep2-extras-pack.sh` | 33 named + 410 shipped extras present |


### Captures (reviewed)

Reviewed 2026-12-17 in [`captures/`](captures/): `wide_floor`, `mid_auction_calls`, `wide_porch`, `flee_wide` and one full-body
in-hall shot per supplied person (`auction_<id>.jpg`). The 13 supplied people read correctly at hall distance (no T-pose, no floating
parts). The created 7 failed this review and are held (see the decision note at the top).


### Limitations / notes

- Not founder-verified; the founder should look at the created 7 and the female voice shares.
- Tripo credits spent 0 (balance 10.0); created characters are MPFB2+Blender, more stylized than Tripo sculpts; created men's hands are solid-colour tailored mittens at the suit cuffs (no finger rig bones on the 24-bone town skeleton).
- Female voice slots share premades with existing characters because the free plan has only seven female premades, all already in the bank; documented in each voice's `source`.
- Chatter's goldmine share in the fixed 45 s test window is 22 % (2/9) from the seeded deck rotation; the deck rate is 30 % and every test bound (15–40 %) holds.
- Three reference sheets had no supplied GLB; no characters were invented for them.
- The 13 kept founder GLBs were adapted only by rigging/scaling/texture-budget (not restyled); two founder women (`auction_bluedress`, `auction_browndress`) needed the shoulder-joint fit fix to clear the Idle arm audit; the created seven were built with T-pose-ready arms for the same reason; all 20 pass arms 0/12 and knee ≤33°.
- `rig_onto_town_skeleton.py` and `gltfpack_safe.sh` changes are backward compatible (defaults unchanged); new `glb_compact_attrs.py` is additive.
