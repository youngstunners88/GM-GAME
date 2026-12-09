---
name: ep2-fix-the-shit-1206
description: Router and done-gate for the founder's 2026-12-06 playtest pack "FIX THE SHIT 1" (F1-F14) - tofu numbers, subtitles + the silent Clerk, back-lot miners, spastic Rich, the Stockpile, patched horse drinking, horse reversing to be mounted, the ridge road, the auction road (trees + mountains), Day-88 dock + GM flag + Sharps riflemen, the auction hall, plastic signage, Tommy-gun grips. Use FIRST on any of those items; it says the state, the order, the owning skill and the proof each needs.
argument-hint: "plan | item <F1-F14> | proof"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# FIX THE SHIT 1 (founder playtest 2026-12-06)

Sources, in this order: `docs/founder-feedback/2026-12-06_fix_the_shit/FIX_THE_SHIT_1.md` (his words, 33 lines),
`docs/founder-feedback/2026-12-06_fix_the_shit/images/image1-6.png` (open every one before its item), and the build brief
`prompts/PROMPT_FIX_THE_SHIT_2026-12-06.md` (per-item files, line numbers, root causes found so far). The session
entry point is `prompts/PROMPT_FIX_THE_SHIT_2026-12-07_BUILD_SESSION.md`.

The founder is angry about **repeats**. Most items were "LIVE" in New Fixes A/B/C and he still sees them. A passing
gate is not proof; a capture from the player's eye on the real play path is.

## State (update this table in the same commit as each ship)

| # | Item | Owning skills | Repeat | State |
|---|---|---|---|---|
| F1 | Tofu "numbers" (image3) | `ep2-ui-glyph-coverage` | yes | **LIVE** `2026-12-07-635bfa0` (DejaVu fallback on every UI font + gate `ep2_ui_glyph_coverage_test`), not founder-verified |
| F2 | No subtitles; Clerk speaks | `ep2-speech-no-subtitles`, `ep2-voice-id-lock`, `ep2-voice-duck` | twice | **LIVE** `2026-12-07-a8d9e9e` (12 new takes, captions only for missing takes, auctioneer no longer cut off; gate `ep2_no_subtitles_test`), not founder-verified |
| F3 | Miners: louder, grips, dug ground (image1) | `ep2-voice-duck`, `ep2-prop-contact-animation`, `ep2-spatial-fit-proof` | partly | **LIVE** BUILD 2026-12-07-d605474 (gate `ep2_back_lot_miners_test`) |
| F4 | Rich faces Lil Blunt, not spastic (image2) | `ep2-bone-jitter-probe`, `ep2-armory-guns` | yes (B6) | **LIVE** BUILD 2026-12-07-d605474 (gate `ep2_rich_jitter_test`, real frames; `Ep2ArmIK.coherent`) |
| F5 | Stockpile depot matches the C4 works | `ship-visual-proof`, `ep2-town-cad-furniture` | yes | **LIVE** BUILD 2026-12-07-91c3d3e: painted STOCKPILE board, shell with the works' plank grain; gate `ep2_painted_signs_test` |
| F6 | Patched horse walks and drinks | `ep2-lake-trail-residuals`, `ep2-world-common-sense` | no | **LIVE** `2026-12-07-db4a1ff` (gate `ep2_horse_comes_to_mount_test`), not founder-verified |
| F7 | Horse walks to him to be mounted, never reverses | `ep2-lake-trail-residuals` | partly (B8) | **LIVE** `2026-12-07-db4a1ff` (`_mount()` walks the horse forward to a stand point; gate `ep2_horse_comes_to_mount_test`), not founder-verified |
| F8 | One road to the ridge (image4) | `ep2-lake-world`, `ship-visual-proof` | **many times** | **LIVE** BUILD 2026-12-07-f101420 (one road material `Ep2LakeShorePath.road_material`; gate `tests/ep2_ridge_road_test`; proof `f8_proof/`) |
| F9 | Auction road: trees (image6) + mountains | `ep2-auction-road-f9`, `ep2-world-common-sense`, `ship-visual-proof` | yes (2026-12-09), **not founder-verified** | his rule applied: the mountain was **misplaced** (the trail's copy of Logan's Lake's ground, open cut walls beside the road + the trail dug under it) -> fixed, no tunnel. Oaks: no LOD, mip-safe leaves. One road, trail light carried over the fork, signpost off the road, solid wagon. Gate `ep2_auction_road_f9_test`; proof `f9_findings/` |
| F10 | Day-88 dock, GM flag, Sharps range | `ep2-bone-jitter-probe`, `ep2-gunplay-feel`, `ep2-fort-knox-arc` | yes | **LIVE d8dc416**: watchers fire at range (tell, crack, smoke, dust), scoped Sharps 0.16 deg, GM flag (`Ep2GmFlag`); dock: Rich+Utah out together, palms on the bars (`Ep2ArmIK.palm_local`), let go -> turn -> lines; gates `ep2_day88_range_test`, `ep2_day88_dock_test` (--fixed-fps 30) |
| F11 | Auction hall people, band, Hammer acts, film | `ep2-jack-hammer-character`, `ep2-promised-actor-beat`, `ep2-character-performance` | yes | **hall done 2026-12-08** (pushed, see STATUS): Jack enters by the side door, bids on call 3, cues his crew; real paddle bids; no arm-out or crouched standing clips (`STAND_FIX`, `tools/ep2_shots/folk_clip_audit.gd`); band cut to the trio; gate `ep2_hall_people_test`. **Film: the founder is doing it himself - keep out.** |
| F12 | Painted-board signage, no plastic (image5) | `ep2-town-facades`, `ep2-hyperreal-scene-pipeline`, `art-direction-fidelity-check` | yes | **LIVE** BUILD 2026-12-07-91c3d3e: `Ep2PaintedSign` boards replace every auction Label3D; new sign PNG imports must be `git add -f` (lossy, mipmaps) or CI imports them lossless and busts the 190 MiB pack |
| F13 | Gate guards' Tommy-gun grips | `ep2-spatial-fit-proof`, `ep2-prop-contact-animation` | yes (C8) | **LIVE** BUILD 2026-12-07-eb043c8: palm centre on each grip (0.4 cm worst, was 15 cm), gun drawn into reach; port arms kept (founder answer pending); gate `ep2_tommy_grip_test` (--fixed-fps 30) |
| F14 | Varied kill lines (bears, Hammer's men) | `ep2-voice-barks` | no | **LIVE** `2026-12-06-d47a1b7`, not founder-verified |

## The repeat method (every item marked "yes")

1. **Reproduce** on the real play path (not a warp that skips setup): a capture or a probe number.
2. **Trace** why the last fix did not hold: `git log -S '<symbol>'`, `git log -L`, the STATUS entry that called it LIVE.
3. **Fix the cause** (the writer, the font, the fallback), never the symptom.
4. **Gate** that exact regression, and **mutation-check** it: revert the fix locally, see the gate fail, restore.
5. Re-run the reproduction and see it gone. Vault log line: "what the last fix missed".

## Done means (per item)

- Before/after board beside his screenshot (where he sent one), player's eye, HUD as he sees it.
- A gate that fails on the old build and passes now, **pinned in `.github/workflows/export-game.yml`**.
- Shipped to master (`ep2-ship-gate-traps`, then `always-ship-live`): CI green, "Deploy to itch.io via butler" success,
  log line `Pushed to https://youngstunners88.itch.io/smokerealm`.
- STATUS.md entry ("not founder-verified"), the table above updated, the vault log (`GM Game/Work Log/<date>.md`).

## When an item touches another one

- F2 and F10/F11/F14: every new or moved line is voiced; never add a `speech()` text fallback back.
- F4 and F10: the same bone-jitter gate covers Rich in the armory and Rich on the dock. Write it once.
- F8 and F9: both are "the road". Use one road material and one centreline-albedo gate for both.
- F3/F13/F10 (hands on things): one spatial-fit hand-contact measure, under 2 cm, every frame of the clip.
- Any edit to an existing gate that pinned the old behaviour (an exact voice id, a toast string): change it to assert
  the new intent, and say so in the commit. Never delete the check.
