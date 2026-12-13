# Audit ledger: work shipped 2026-12-08 -> 2026-12-13

Written 2026-12-13 by the audit session (`prompts/PROMPT_AUDIT_REFINE_2026-12-08_TO_12-13.md`). Nothing here is founder-verified.

## How each column was proved

- **on master**: `git merge-base --is-ancestor <commit> origin/master` (or, for the old `fix-the-shit-f*` branches whose history
  is unrelated to master's, the feature's code marker found with `git grep` on `origin/master`).
- **in pack**: code ships in `index.pck` with every export. Asset-only items were checked against the export `exclude_filter`
  and `tools/ep2_extras/pack_extras.gd` (Dude's GLB, the Logan takes and the auction set live in the streamed extras pack).
- **live tag**: the build players get, read by `scripts/live-itch-probe.mjs --extras` from the public itch page in a real
  Chromium: **`2026-12-13-1f2d485`, extras pack ready** (13:xx UTC). Matches master CI run 49084403997 (success, "Deploy to itch.io
  via butler" success, log `Pushed to https://youngstunners88.itch.io/smokerealm`). Every commit below up to `298e35b3` is an
  ancestor of `1f2d485e`.
- **gate**: the named test runs in master CI (`.github/workflows/export-game.yml`); master CI was green on all 7 runs before this
  audit. The two failed runs in the window (`48480798151` on `5a829ae2`, `48595092585` on `09a27b0f`, gate B6 Sharps grip 3.7 cm)
  were superseded: both commits are ancestors of master and the B6 fix `e4704588` passed CI 48602666414 and deployed.
- **captured**: a proof board in the repo, made from the real renderer.

## FIX THE SHIT 3 (2026-12-12)

| item | commit(s) | on master | in pack | live tag | gate | captured | verdict |
|---|---|---|---|---|---|---|---|
| H1 Dude's face | `87f939b0`, `032daeeb` (gate), `8974c3e7` (CI trigger) | yes | extras (GLB + atlas) | 2026-12-13-8974c3e (CI 49128717187) | `ep2_stable_yard_test` 98/98 | `docs/captures/audit-2026-12-13/H1/h1_dude_face_before_after.jpg` | LIVE (CI 49109834279 failed STABLE_PACK on the untextured lens; gate fixed; CI path filter missed tools/ep2_forge, fixed) |
| H2 wood behind Dude's | `9b03fb6b` | yes | code | 1f2d485 | `ep2_mount_session_test` | `docs/captures/fix-the-shit-3/h2/h2_saddle_before_after.jpg` | LIVE (Q-H2 closed: trees fine) |
| H3 Borchardt put back | `ea115cfe` | yes | code | 1f2d485 | `ep2_weapon_consistency_test` | `.../h3/h3_borchardt_before_after.jpg` | LIVE (Q-G3 still open) |
| H4 dismount glitch at Logan | `8ed9f7ef`, `1d7ccce1` | yes | code | 1f2d485 | `ep2_logan_scene_test` 27 | `.../h4/h4_dismount_by_logan_before_after.jpg`, `h4_shore_horse_before_after.jpg` | LIVE (Q-H4 open) |
| H5 two-way Logan talk | `8ed9f7ef`, `1d7ccce1`, `14e8da82`, `298e35b3` | yes | extras (takes, `298e35b3`) | 1f2d485 | `ep2_logan_scene_test`, `ep2_residuals_1028_test` | `.../h5/h5_conversation_board.jpg` | LIVE |
| H6 no forced weapon change | `ea115cfe`, `dc32afd1` | yes | code | 1f2d485 | `ep2_no_forced_swap_test` 12, `ep2_weapons_test` | `.../h6/h6_ridge_keeps_his_gun_before_after.jpg` | LIVE (Q-H6 open: the 7.5 s push) |
| H7 stray sight off the Sharps | `92530c7c` | yes | code + model | 1f2d485 | `ep2_sharps_no_stray_sight_test` | `.../h7/h7_model_before_after.jpg` | LIVE |
| H8 can leave the lake mounted | `ea115cfe` | yes | code | 1f2d485 | `ep2_lake_exits_test` | `.../h8/h8_ride_out_before_after.jpg` | LIVE |
| H9 Inferno's shoulders | - | - | - | - | - | `docs/captures/audit-2026-12-13/H9/h9_inferno_shoulders_now.jpg` (now) | NOT STARTED: handoff `prompts/PROMPT_AUDIT_H9_H11_HANDOFF_2026-12-13.md` |
| H10 Rich's left hand on the Sharps | `9b03fb6b` | yes | code | 1f2d485 | `ep2_rich_grip_test`, `ep2_rich_jitter_test` | `.../h10/h10_board.jpg` | LIVE |
| H11 Lil Blunt's arms (bow, Shipment push) | - | - | - | - | - | `docs/captures/audit-2026-12-13/H11/h11_bow_arm_pole_now.jpg` (now) | NOT STARTED, carrier found: handoff `prompts/PROMPT_AUDIT_H9_H11_HANDOFF_2026-12-13.md` |
| H12 ridge fight persists | `92530c7c` | yes | code | 1f2d485 | `ep2_ridge_persists_test` | `.../h12/h12_board.jpg` | LIVE |
| H13 ridge Winchester men | `85bdaf5f` | yes | code | 1f2d485 | `ep2_ridge_winchesters_test` | `.../h13/h13_4_winchester_1886_scope_after.jpg` | LIVE |

`...` = `docs/captures/fix-the-shit-3`.

## FIX THE SHIT 2 (2026-12-09) and follow-ups

| item | gate (CI) | verdict |
|---|---|---|
| G1 Inferno's rifle follows him | `ep2_props_follow_test` | LIVE |
| G2 Rich spastic + the Armory Sharps lesson (about 30 commits 12-09..12-11, incl. the 8 "WIP" commits `7b1e6520`..`a0414d02`) | `ep2_rich_jitter_test`, `ep2_rich_everywhere_test`, `ep2_rich_grip_test`, `ep2_rich_rifle_hold_test`, `ep2_spatial_fit_test` | LIVE. Every WIP commit was followed on the same files by gated commits (`c02b9ebf`..`e4704588`, `f29777aa`); `e4704588` passed CI 48602666414 and deployed. Founder said again 12-12 (H10) Rich is "still spastic": H10 is the latest answer. |
| G3 the Borchardt | `ep2_weapon_consistency_test` | LIVE as put back in H3; **Q-G3 open** |
| G4 Rich + Utah speak at the dock | `ep2_day88_dock_test` | LIVE |
| G5 the auction road after mounting | `ep2_auction_road_f9_test`, `ep2_world_routes_test` | LIVE (not reproduced; every route reaches the gate) |
| G6 one world at the first mount | `ep2_mount_session_test` | LIVE |
| G7 no horse swap / colour change | `ep2_one_horse_one_world_test` | LIVE (founder confirmed the rule 12-09) |
| G8 far bear dies when hit | `ep2_shot_truth_test` | LIVE |
| G9 bears: grass alert, vicious, real stride | `ep2_vicious_bears_test` | LIVE |
| G10 Hammer's men | `ep2_hammer_pursuit_test`, `ep2_shot_truth_test`, `ep2_ridge_winchesters_test` | LIVE |

## FIX THE SHIT 1 (2026-12-06), checked because its branches are still open

The `claude/fix-the-shit-f*` branches share no history with master (master was rewritten), so their commits cannot be compared
by hash or subject. Each F-item's code was found on master instead: F1 `src/ui/ui_glyph_fallback.gd`; F2 `ep2_no_subtitles_test`;
F3 `ep2_back_lot_miners_test`; F4 `ep2_rich_jitter_test`; F5/F12 `ep2_painted_signs_test`; F6/F7 `ep2_horse_comes_to_mount_test`;
F8 `Ep2LakeShorePath.road_material`; F10 `ep2_day88_range_test`, `ep2_day88_dock_test`; F13 `ep2_tommy_grip_test`; F14
`ep2_kill_bark_variety_test`; the pick's four-cut combo (`backhand` in `ep2_viewmodel.gd`). No file the branches' last commits
touched is missing on master. **No gap.**

## Other work in the window

| item | commit | gate | verdict |
|---|---|---|---|
| UFO cow on the road to Dude's | `40fe3569` | `ep2_ufo_cow_test` | LIVE |
| Lake -> ridge "one ground" | `6adab03e` | `ep2_cargo_hill_test` | LIVE |
| Rich's hat clears the Sharps lid | `f3e2a327` | `ep2_rich_jitter_test` | LIVE |
| Sharps muzzle never upright | `f29777aa` | `ep2_rich_rifle_hold_test` | LIVE |
| Security sentinel SEC-005 exemption | `ad056276` | sentinel in CI | LIVE (tooling) |
| Blender / Sculta install, Runpod rate-limit skill | `c836f101`, `20481efd`, `ca448001` | - | tooling, not in the game |
| Live probe: itch 429 no longer reads as "still processing" | this audit | - | tooling |

## Stranded work on other branches

| branch | finding | action |
|---|---|---|
| `claude/upbeat-bardeen-e3z04h` (`1c6dab3f`, founder answers 12-09) | master already has them verbatim (`docs/founder-feedback/2026-12-09_fix_the_shit_2/findings/founder_questions.md`, "Answers 2026-12-09") | none |
| `claude/trusting-knuth-mv24cz` (`91d7f13a`, STATUS "ridge + Rich fixes live (e4704588)") | master has the entry but not its LIVE marker; the claim is true (CI 48602666414 success, deployed) | marker added to STATUS in this audit |
| `claude/stoic-hamilton-xz4h4j`, `claude/rich-hand-grip-fixes-1fd40a` | only a CI build-stamp commit | none |
| `claude/fix-the-shit-*` (9), `admiring-franklin`, `brave-ramanujan`, `fix-the-shit-2-prep` | pre-rewrite history, content on master (above) | stale; not deleted |

## Notes

- **H1**: two carriers, both measured in the real renderer (`tools/ep2_shots/dude_face_shot.tscn`): a black streak baked into the
  founder's Tripo texture from under his right lens to the mouth corner, and the 2026-11-11 "black sunglasses" paint, which put the
  lens black on his skin, so it showed as blotches outside the frames from any side angle. Fixed with a texture repair and real
  lens geometry on his head bone. Not fixed: the deep crease at his left mouth corner is the mesh's own fold; relaxing it
  (`Laplacian`, 12 passes) opened the mouth cavity, so it was left.
- **H9**: first look in the real renderer (`bull_close_shot`, Blender turnarounds of `inferno_bull_rigged.glb` in Idle_02,
  Talk_with_Hands_Open, Gesture_with_Hand_on_Gun): the deltoids read as dark lumps that rise beside the neck and jut out from
  the vest. The carrier (mesh, weights on the shoulder/arm bones, or the rest-arm pose code `Ep2BullRestArm`) is not yet
  measured. Next step: `ep2-character-motion-qa` shoulder-joint heights and deltoid vertex displacement per clip vs the bind pose.
- **H11**: carrier found, not fixed. The "pole" is the straight tapered sleeve tube that `build_founder_bow.py` (section 5b) grows from the Tripo sleeve's cut end, seen at hip carry and early draw; the Shipment push uses the same kind of 2 m straight sleeves on floating arms, during a 7.5 s camera take-over. Details and plan in the handoff.
- **Gate battery**: master CI runs 187 headless tests plus the export on every push; it was green for `1f2d485e`. Locally this
  audit re-ran only the gates its own changes touch.
