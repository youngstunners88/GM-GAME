# FIX THE SHIT 7 (founder doc, created 2026-12-18 12:46 UTC, last edited 16:00 UTC)

Source: Google Doc `1rJkM8LZpELjP7GXplsXVP7H6F6AoYu49EzGxF4rpJsA` ("Untitled document"; its text comes back EMPTY through the Drive
reader because everything is captions under images: export it as `application/zip` to read it). In the doc each image comes BEFORE its
caption. JPEG copies of his 7 PNGs, same framing, are in `images/`. His blue circles are in the images.

Live state of each item: `fix7_state.json` (machine-readable, the single source of truth; this file is the human view).
Router skill: `.claude/skills/ep2-fix-the-shit-7-1218/SKILL.md`. Session entry: `prompts/PROMPT_FIX_THE_SHIT_7_2026-12-18_CLOUD_SESSION.md`.

**The build he was playing:** master `c8b30a0c` (itch deploy success 14:08 UTC) or `713a1aeb` (12-17 19:18 UTC). FIX THE SHIT 6
L1-L9 + L3 were live. **L10 (`1a4e3c62`, the ridden horse's welded head) was NOT live while he wrote this.** Its CI run (`a7307538`) was
still `in_progress` at 16:13 UTC. So image6 / image2's torn horse head may already be fixed in code. Prove that before touching the horse.

## His words, verbatim, with his images

| Id | Image | His words |
|---|---|---|
| M1 | `images/m1_inferno_crouched_on_quad.jpg` (town street by CERTIFICATES / GENERAL STORE / HOTEL: Inferno on the red flame quad, folded flat over the bars, head below his shoulders) | "I dont like the way Inferno is so crouched when he's on the bike. I understand when he's driving through the forest with the bears but afterwards he should relax." |
| M2 | `images/m2_inferno_shoulder_gold.jpg` (saloon, "Inferno's buying. Into the saloon, up to the bar.": Inferno at port arms with his rifle, the circle is on the LEFT of the frame = his RIGHT shoulder cap; corrected 2026-12-18) | "Inferno's shoulder is slightly fucked even though there has been improvement. The issue now is the connection of his shoulder is missing the roundness and there is like a gold coloration issue." |
| M3 | `images/m3_ridge_rifle_upside_down.jpg` (Day-88 ridge, "Hold the overlook and look down at the launch pool.": a Hammer man ON THE RIDGE PATH, his long gun circled: the stock high and the barrel down-left, rolled over) | "This cunt and probably the other are holding the rifles upside down. Also i want more of hammer's men here on top that have winchesters too" |
| M4 | - | "There's a pause glitche when Lil Blunt mounts his horse again after the river battle" |
| M5 | `images/m5_horse_see_through.jpg` (Logan's Lake on return, "The horse is shot and will not drink": the first-person ridden horse's neck/head, torn grey shards you can see the grass through) | "I've noticed that all of the horses And to some extent the people have transparent spots in them. Fix it with the same skill you used to fix the guns in Rich and Utah's" |
| M6 | `images/m6_claim_sign_wagon_glide.jpg` (auction road CLAIM beat, "A claim wagon blocks the road. Show the clerk your papers.": the CLAIM OFFICE · LICENSES CHECKED board on the cart's side circled; the donkey cart with its driver; the suited certificate officer standing beside Lil Blunt's horse) | "Make this clearer and make sure that the character on the horse moves properly not just gliding and he mustnt move through the the other man who is standing." |
| M7 | `images/m7_auction_oaks_apples.jpg` (riding to the auction grounds at dusk: the two landmark oaks either side of the hall, dark lopsided card crowns, no fruit visible) | "How many fucking times must i tell you to fix these fucking trees so that they are huge rounded and have fucking red apples!!!" |
| M8 | `images/m8_gate_guards_voices.jpg` (the AUCTION GROUNDS - NUMBERS TAKEN HERE arch: the two gold-Tommy gate guards either side of the road) | "The voices of these characters is too soft as the music is overpowering and i want for the player not to be able to proceed until they're dont talking to Lil Blunt" |

## Shipped or not? (audit 2026-12-18, `ep2-stranded-fix-audit`, master `6a8f59cb`)

| Id | State | Evidence and lead (VERIFY before acting) |
|---|---|---|
| M1 | NEW | Inferno's on-quad hold is `src/episode2/actors/ep2_bull_hip_fire.gd` (`_hold_bars` -> `_lean_to_bars`, `BARS_LEAN_MAX 0.35` rad spine lean "until each shoulder is inside its arm's reach") plus `woods_quad.gd BULL_LEAN 0.55` (`_bull.reach(...)` grips). The town ride uses `src/episode2/actors/ep2_town_quad.gd` (`grip_world`, `seat_position()`). No notion of threat vs cruise exists: the woods' bear-ride posture is the only posture. Fix = a posture STATE (ALERT in the woods while bears live, CRUISE after), with the grips moved/handled so a relaxed upright spine still reaches them, not a smaller constant everywhere. |
| M2 | SHIPPED, STILL WRONG (J1 12-14 delts, K1 12-15 texture, R1 12-17 arms `628540ea`) | One mesh everywhere: `src/episode2/assets/inferno_bull_rigged.glb` (+ its sheet `inferno_bull_rigged_tpose_ref.jpg`, which MUST stay in the web pack: K1 lost it once). K1's tools: `tools/ep2_forge/fix_inferno_arms_k1.py`, `inferno_arm_fur_even.py`, `inferno_arm_uv_snap_k1.py`. "Gold coloration" = UVs at the shoulder seam sampling the gold/brass of his bandolier or belt buckle on the sheet (check which texels the shoulder-cap triangles hit). "Missing the roundness" = the deltoid cap collapses at the shoulder joint in the port-arms pose (skinning / weights at the clavicle-upper-arm seam, or a flat patch from J1's remap). Gate `tests/ep2_inferno_delts_test` (17). Skill `ep2-inferno-arms-cows-sheriff`. Do NOT touch his arms' R1 work beyond the shoulder cap. |
| M3 | NEW (rifles) + NEW ASK (more men) | Strong lead in `src/episode2/actors/ep2_hammer_loadout.gd arm_long_gun()`: the wrap is `Basis(x, d.cross(x), d)` with `x = d.cross(UP)`. For a level barrel `d`, `d x (d x UP) = -UP`: the gun's +Y points DOWN, i.e. rolled 180 deg about its barrel. Both Sharps and Winchester go through it, so "the other" is wrong too, and so are the lake-trail men (`lake_trail.gd:579`). Ridge men: `river_cover.gd` ~l.1976-2060 (G10 six posts, `_watchers`, `Ep2HammerLoadout.RIDGE`, `gun_for`). More men "here on top" = more posts ON the ridge path around the first overlook, Winchester-armed (`Ep2ArmoryState.WIN`), each with cover, never inside one another or the cliff (`ep2-hammer-pursuit`, `ep2-world-common-sense`). |
| M4 | NEW (or a repeat of the 11-01 "glitch at mount": probe `tools/ep2_perf/mount_handoff_probe.tscn` exists for town->trail only) | After the dock he walks back up the ridge to Logan's Lake (`river_cover.gd` ~l.3658, `logans_lake.gd after_day88`). Mounting: `logans_lake.gd _mount()` l.1455 (J12 whistle, "heed"); `prebuild_requested.emit("auction_road")` l.526; resolve to `auction_road` l.1753; the ridge's `_lent_horse` reparent l.1384-1409 and `_lake_visuals` free l.1377. Measure FIRST: time every frame from E to seated (`ep2-prebuild-frame-budget`, probe `tools/ep2_perf/prebuild_steps.tscn`). Suspects: a synchronous build or `load()` on mount, the reparent of the lent horse/visuals, a shader compile of the road's materials on first view, `MountWhistle` stream load. |
| M5 | IN FLIGHT for the ridden horse (L10 `1a4e3c62`, not live at 16:13 UTC) + NEW for the rest | "The same skill" = commit `7b57448b` (12-15): weld the UV seams BEFORE decimating (`tools/ep2_blender/build_rack_guns.py`), draw both faces with a shared double-sided copy of each material (`ep2_armory_racks.gd`), prove it with an open-edge audit (`tools/ep2_cad/gun_shell_audit.py`) and a ray audit (`tests/ep2_armory_solid_test`). L10 did the weld for `src/episode2/assets/town/horse.glb` only (every horse is that GLB, tinted). Still to sweep: `extras/road_cart/donkey.glb`, `assets/town/donkey_cart.glb`, and ~78 people GLBs (`src/episode2/extras/people/*`, town folk, Hammer men, Sheriff, Utah, Rich, Logan, Dude...). New skill `ep2-seam-weld-sweep`. |
| M6 | M6a SHIPPED, NOW "CLEARER" (L7 12-17 moved the board onto the cart: he accepts the place, wants it readable) / M6b NEW | M6a: `auction_road.gd _build_wagon()` ~l.651-700 (`Ep2PaintedSign.board("CLAIMOFFICE", ...)` on each side panel, measured). Make it big, high-contrast, lit, facing the rider's approach. M6b, measured: after the papers `_wagon_shift` rises 0->1 at 0.5/s and `_wagon.position = at(CLAIM_S, WAGON_D + WAGON_ROLL * _wagon_shift)` (l.1134-1136): the whole cart + donkey + driver SLIDES 7.5 m SIDEWAYS (no turn, no wheel roll, no donkey walk). The certificate officer `_claimant` stands at `at(CLAIM_S + 0.5, 3.4)` (l.708), inside that 0.4 -> 7.9 m sweep: the cart passes THROUGH him. "The character on the horse" = the driver on the donkey cart (verify by capture). New skill `ep2-vehicles-move-real`. |
| M7 | SHIPPED, STILL WRONG, 4th ask (F9 12-09, L8 12-17 live 19:18 UTC) | `src/episode2/extras/auction/oak/auction_oak.gd` (348 lines): `APPLE_R 0.12`, `APPLES_MAX 84`, `WINDFALLS 14`, apples hung "from branch joints UNDER the leaf mass": from the road, 30+ m out, at dusk, they are invisible. The crowns are lopsided flat cards, not "huge rounded". He has said the spec every time: HUGE, ROUNDED, RED APPLES. Gate = what reads from HIS viewpoint, not apple counts. New skill `ep2-apple-oaks-read-from-road`. The oaks are placed by `ep2_auction_house.gd` (and any road copies: grep `AuctionOak`). |
| M8 | NEW (G4 "speak once they hold the Shipment" / voice-duck family) | `auction_road.gd _tick_guards` / `_next_gate_line` (~l.801-840): each line is an `AudioStreamPlayer3D` with `unit_size 9.0`, played as he RIDES past at mounted speed, so it falls off with distance while the road music runs un-ducked; nothing holds him: `GATE_TALK_S` only starts the lines. Fix = a dialogue HOLD state (approach -> halted -> talking -> released) that stops the horse at the arch until the last line has finished, plus speech that sits above the music (`ep2-voice-duck`, `Ep2Speech`). Note the unmerged `codex/ep2-dec18-hotel-and-handoffs` commit `5591d377` "give foreground dialogue priority" (gold_town.gd / Ep2HeadTrack): read it, reuse it, keep it. New skill `ep2-held-dialogue-gate`. |

## Parallel work in flight (do not drop it, do not redo it)

- `codex/ep2-dec18-verified-candidate` (33 files, +944) and `codex/ep2-dec18-hotel-and-handoffs` (30 files, +923) are NOT on master.
  They touch `ep2_session_root.gd` (scene hand-offs: maybe M4), `gold_town.gd`, `ep2_grand_hotel.gd`, the lake trail shoulders, and
  "foreground dialogue priority" (M8). `adb9f0dd` carries L10's `horse.glb` (same bytes as master). If either lands on master during
  the session, merge it in and keep both sides (CLAUDE.md parallel rule).
- `claude/gm-game-ufo-uranus-11b6bf` (UFO saucer) merged master at `6a8f59cb`.

## Status per item

| Id | Status | Commit | Proof |
|---|---|---|---|
| M1 | SHIPPED (master f2b07cf1) | c6bacdce | `docs/captures/fix-the-shit-7/m1/m1_board.jpg`, gate `EP2_M1_QUAD_POSTURE` 14 |
| M2 | SHIPPED (master f2b07cf1) | f94befb5 | `docs/captures/fix-the-shit-7/m2/m2_board.jpg`, gate `EP2_M2_SHOULDER` 4 |
| M3 | SHIPPED (master f2b07cf1) | c676670c | `docs/captures/fix-the-shit-7/m3/m3_board.jpg`, gate `EP2_RIDGE_WINCHESTERS` 9 |
| M4 | SHIPPED (master f2b07cf1) | 8f8551de | `docs/captures/fix-the-shit-7/m4/m4_board.jpg`, gate `EP2_M4_REMOUNT` 4 |
| M5 | SHIPPED (master f2b07cf1; horse was L10, live) | b52f3c85 | `docs/captures/fix-the-shit-7/m5/m5_board.jpg`, gate `EP2_M5_SOLID_BODIES` 62 |
| M6 | SHIPPED (master f2b07cf1) | 34b6ee49 | `docs/captures/fix-the-shit-7/m6/m6_board.jpg`, gate `EP2_M6_CART_MOVE` 18 |
| M7 | SHIPPED (master f2b07cf1) | ec39447c + 2bed3b31 (CI fix) | `docs/captures/fix-the-shit-7/m7/m7_board.jpg`, gate `EP2_M7_OAK_READ` 24 |
| M8 | SHIPPED (master f2b07cf1) | f7a63808 | `docs/captures/fix-the-shit-7/m8/m8_board.jpg`, gate `EP2_M8_GATE_TALK` 11 |
