---
name: ep2-fix-the-shit-7-1218
description: Router and state keeper for the founder's FIX THE SHIT 7 notes (2026-12-18, Google Doc 1rJkM8LZ...), M1-M8 - Inferno crouched on the quad after the woods, Inferno's shoulder (roundness + gold tint), Hammer's ridge men holding rifles upside down + more Winchester men on top, the pause when he remounts after the river battle, see-through spots in horses and people ("the same skill as Rich and Utah's guns"), the CLAIM OFFICE board clearer + the claim cart gliding through the standing officer, the auction oaks (huge, rounded, red apples - 4th ask), the gate guards too quiet under the music and he must not pass until they finish. Use when any M-item is named, or for "crouched on the bike", "rifles upside down", "pause when mounting", "transparent horses", "gliding", "apples" again, "guards too soft".
---

# FIX THE SHIT 7 (2026-12-18)

Ledger (his words, his 7 images, shipped-or-not audit): `docs/founder-feedback/2026-12-18_fix_the_shit_7/FIX_THE_SHIT_7.md`.
State (the only place an item's state changes): `docs/founder-feedback/2026-12-18_fix_the_shit_7/fix7_state.json`.
Session entry: `prompts/PROMPT_FIX_THE_SHIT_7_2026-12-18_CLOUD_SESSION.md`.
Before any item: `ep2-world-sanity-guard`, `ep2-world-common-sense`. Before calling one done: `see-it-yourself` + `ep2-reference-match-loop`
(his image beside your capture of the same moment, on one board under `docs/captures/fix-the-shit-7/`).

## Route (open the carrier row only; never the whole repo; files over 1,500 lines: grep + offsets)

| M | Carrier (open these first, nothing else) | Existing gate / probe | Skills |
|---|---|---|---|
| M1 Inferno relaxes after the woods | `src/episode2/actors/ep2_bull_hip_fire.gd` (`_hold_bars`, `_lean_to_bars`, `BARS_LEAN_MAX`), `src/episode2/actors/ep2_town_quad.gd` (`grip_world`, `seat_position`), `src/episode2/chamber/woods_quad.gd` (`BULL_LEAN`, l.~1640 `_bull.reach`) | `tests/ep2_town_quad*` / `ep2_inferno_*` (grep `tests/` for `town_quad`, `hip_fire`) | `ep2-bull-companion-pacing`, `ep2-character-performance`, `ep2-prop-contact-animation`, `ep2-inferno-arms-cows-sheriff` |
| M2 Inferno's shoulder | `src/episode2/assets/inferno_bull_rigged.glb` + `inferno_bull_rigged_tpose_ref.jpg`, `tools/ep2_forge/fix_inferno_arms_k1.py`, `inferno_arm_uv_snap_k1.py`, `inferno_arm_fur_even.py` | `tests/ep2_inferno_delts_test.tscn` (17), boards `docs/captures/fix-the-shit-5/k1_*` | `ep2-inferno-arms-cows-sheriff`, `ep2-tripo-mesh-surgery`, `blender-character-rigging`, `blender-texture-baking` |
| M3 rifles + more men | `src/episode2/actors/ep2_hammer_loadout.gd` (`arm_long_gun`, `RIDGE`), `src/episode2/chamber/river_cover.gd` ~l.1976-2060 (posts, `_watchers`), `lake_trail.gd` ~l.579 | `tests/ep2_hammer*` / `ep2_river_*` (grep), `tools/ep2_shots/river_cover_shot.tscn` | **`ep2-npc-long-gun-hold`**, `ep2-hammer-pursuit`, `ep2-river-run-escort` |
| M4 remount pause | `src/episode2/chamber/logans_lake.gd` (`_mount` l.1455, `prebuild_quiet` l.495-530, resolve l.1753), `river_cover.gd` (`_lent_horse` l.1384-1409), `src/episode2/session/ep2_session_root.gd` (`_on_prebuild_requested`) | `tools/ep2_perf/prebuild_steps.tscn`, `mount_handoff_probe.tscn` (town->trail: clone it for lake-after-day88) | `ep2-prebuild-frame-budget`, `ep2-no-blackouts`, `ep2-one-horse-one-world`, `ep2-state-transition-audit` |
| M5 see-through | every horse/donkey/person GLB (inventory in `ep2-seam-weld-sweep`), `tools/ep2_blender/horse_game.py` (L10 weld), `build_rack_guns.py` (the model fix), `src/episode2/actors/ep2_armory_racks.gd` (double-sided copy) | `tests/ep2_armory_solid_test.tscn` (the model gate), `ep2_one_horse_one_world_test` (closed-mesh check), `tools/ep2_cad/gun_shell_audit.py` | **`ep2-seam-weld-sweep`**, `ep2-solid-models`, `ep2-tripo-mesh-surgery`, `ep2-3d-tools` (pack size) |
| M6 board + cart | `src/episode2/chamber/auction_road.gd` (`_build_wagon` ~l.651-700, `WAGON_D/ROLL/HALF` l.32-34, `_wagon_shift` l.1134-1136, `_claimant` l.708, footprint l.1266) | `tests/ep2_auction_road_f9_test.tscn`, `ep2_fix6_test` (L7), `tools/ep2_shots/auction_road_ride.tscn` | **`ep2-vehicles-move-real`**, `ep2-road-donkey-cart`, `ep2-world-common-sense`, `ep2-ui-glyph-coverage` (board text) |
| M7 oaks | `src/episode2/extras/auction/oak/auction_oak.gd`, `oak_leaves.png`, `tools/ep2_town/gen_oak_leaf_card.py`, placement in `ep2_auction_house.gd` | `tools/ep2_shots/f9_oak_coverage.tscn`, `auction_fork_shot.tscn`, `ep2_fix6_test` (L8) | **`ep2-apple-oaks-read-from-road`**, `ep2-auction-road-f9`, `ep2-polyhaven-assets` |
| M8 gate guards | `auction_road.gd` (`GATE_GUARDS` l.138, `GATE_GUARD_S`, `GATE_TALK_S`, `_tick_guards`/`_next_gate_line` ~l.801-840), `Ep2Speech`, `Ep2TownVoiceBank`, the voice-duck code | grep `tests/` for `gate_said`, `voice_duck` | **`ep2-held-dialogue-gate`**, `ep2-voice-duck`, `ep2-npc-conversation-flow`, `ep2-speech-no-subtitles` |

## Order (biggest anger first; ship each item alone, never batch)
M7 (4th ask) -> M3 (one-line cause, big visible win; then the extra men) -> M8 -> M6 -> M5 (wait for L10's deploy first) -> M4 -> M1 -> M2.

## State (clean state management for the fix itself)
1. One item at a time is `IN_CODE`. Finish (or park with a written reason) before the next.
2. States only move forward through `fix7_state.json`:
   `OPEN -> CAUSE_FOUND -> IN_CODE -> GATED -> SHIPPED -> LIVE -> FOUNDER_VERIFIED`.
   - `CAUSE_FOUND` needs a measured cause written in `cause` (a number, a line, a capture), never "probably".
   - `GATED` needs a gate that FAILS on the old code (mutation-check once) and is wired into `.github/workflows/export-game.yml`.
   - `SHIPPED` needs the master SHA. `LIVE` needs the CI run id whose "Deploy to itch.io via butler" step succeeded.
   - `FOUNDER_VERIFIED` is only ever set by the founder's own words. Never by us.
   - A step back is `REOPENED` with a reason in `notes`.
3. Mirror every state change in the ledger's Status table and one STATUS.md line ("IN CODE / LIVE, not founder-verified").
4. Game-side state machines this round adds are explicit enums with one owner each (no booleans scattered across rooms):
   `QuadPosture {ALERT, CRUISE}` (M1), `GateTalk {APPROACH, HALTED, TALKING, RELEASED}` (M8),
   `CartMove {BLOCKING, CLEARING_WAIT, PULLING_OUT, PARKED}` (M6). Each one is saved and restored on revisit
   (`ep2-revisit-route-integrity`) and is asserted in its gate.

## Leads (measured 2026-12-18; verify each before acting)
- **M3:** in `arm_long_gun`, `x = d.cross(UP)` then `Basis(x, d.cross(x), d)`: for a level barrel its Y = -UP: the gun is rolled
  180 deg. Fix the frame (`y` must have a positive UP component), then check every caller (ridge, lake trail, any `arm_sharps`
  / `arm_winchester`) by capture. The Sharps' scope must sit ON TOP.
- **M6:** the cart slides sideways through the officer. A cart drives forward: donkey walks, wheels roll, it turns off the road
  in an arc that clears every standing person by >= 0.8 m. Or the officer steps aside first. Not a sideways lerp.
- **M7:** 0.12 m apples under the leaves cannot read at 30-60 m at dusk. Read-from-road metrics in `ep2-apple-oaks-read-from-road`.
- **M8:** a 3D voice with `unit_size 9` falls off as he rides past at mounted speed and the music is not ducked. Halt him at the arch.
- **M5:** do not touch `horse.glb` until L10's deploy (run on `a7307538` or later) is green and a capture of the LIVE build still
  shows holes. Then sweep the rest.
- **M4:** measure before guessing: per-frame ms from E to seated; anything > 100 ms is the glitch (`ep2-no-blackouts`).
- **M1:** one posture, everywhere: `_lean_to_bars` leans the spine up to `BARS_LEAN_MAX` (0.35 rad) "until each shoulder is inside its
  arm's reach", and the woods add `BULL_LEAN 0.55`. Add `QuadPosture {ALERT, CRUISE}` (owner: the chamber driving the quad; ALERT in
  the bear woods while a bear is alive or the chase runs; CRUISE from the woods exit, in town, on every later ride). CRUISE = spine
  upright (lean ~0.05-0.1), shoulders back, head up, one hand may rest on the thigh or bar; blend over ~1.5 s, never snap. If the grips
  are out of reach upright, move the reach (longer forearm IK, hands lower on the bars), never fold the spine. Gate: in town, the
  head bone sits above the shoulder bones by >= 0.15 m and spine pitch < 12 deg; in the woods with bears, ALERT still applies.
- **M2:** sample which sheet texels the shoulder-cap triangles hit (UV -> `inferno_bull_rigged_tpose_ref.jpg`): any gold/brass
  (hue 35-55 deg, high saturation) there is the "gold coloration": snap those UVs onto his black fur (K1's `inferno_arm_uv_snap_k1.py`
  method). "Missing the roundness": pose him at port arms (his image), look at the deltoid cap silhouette: if it is a flat/creased
  patch, it is weights at the clavicle/upper-arm seam (smooth them, Blender headless) or a flattened J1 patch (restore the round
  surface from the source mesh). Keep every other part of him and all 17 `ep2_inferno_delts_test` checks.
