---
name: ep2-touches-1223
description: Router and state keeper for the founder's "Touches" notes (2026-12-23), N1-N7 - cannot look around while Rich speaks, Rich must talk about the Sharps before opening the glass, the bartender's hands, the whiskey glass tipping the wrong way, Inferno laying his rifle on the bar with a sound and taking his glass, more variety in Mike Dean's gestures, Mike Dean seated on a chair on his platform and standing only to speak. Use when any N-item is named or the founder says "touches".
---

# TOUCHES (2026-12-23)

Ledger (his words, his 3 images, causes): `docs/founder-feedback/2026-12-23_touches/TOUCHES.md`. State: `touches_state.json` beside it.
Before an item: `ep2-world-common-sense`. Before calling it done: `see-it-yourself` + `ep2-reference-match-loop`, boards in `docs/captures/touches-1223/`.

## Route (open the item's row only; `gold_town.gd` is over 3,700 lines: grep + offsets)

| N | Open first | Existing gate / capture | Skill |
|---|---|---|---|
| N1 look | `src/episode2/chamber/interlude_base.gd` (`look`, `look_toward`, `_apply_look_goal`), `gold_town.gd` (`look_toward(` callers, `_glance`) | `tests/ep2_sheriff_greet_test.tscn`, `ep2_gold_town_test.tscn` | **`ep2-scripted-look-release`** |
| N2 Sharps talk | `src/episode2/actors/ep2_armory_intro.gd` (`step`, `SHARPS_LINES`), `gold_town.gd` (`_tick_armory_guns`, `Beat.ARMORY`) | `tests/ep2_rich_case_take_test.tscn`, `ep2_rich_rifle_hold_test.tscn`, `ep2_rich_jitter_test.tscn`, `ep2_rich_everywhere_test.tscn`; `tools/ep2_shots/sharps_lesson_frames.tscn` | **`ep2-hands-free-reveal`** ("Talk first"), `ep2-npc-conversation-flow` |
| N3 hands | `src/episode2/assets/town/bartender.glb`, `src/episode2/actors/ep2_barman_arms.gd` (`_calibrate_hands`, `_rim_hold`, `_cut_webs`) | `tests/ep2_spatial_fit_test.tscn`, `ep2_saloon_darts_test.tscn`; `tools/ep2_shots/bench_coin_shot.tscn` | **`ep2-npc-hand-rebuild`** |
| N4 glass, N5 rifle | `gold_town.gd` (`_drink_together`, `_tick_drink`, `_pour_two`, `FP_GLASS_*`), `src/episode2/actors/ep2_bull_hero.gd` (`_step`, `_sync_rifle`), `ep2_bull_hip_fire.gd` (`hold`, `right_hand_busy`) | `ep2_gold_town_test.tscn` ("they really drink"), `ep2_spatial_fit_test.tscn` | **`ep2-bar-drink-beat`** |
| N6 gestures | `src/episode2/actors/ep2_npc_gesture.gd` (`CUES`, `_process_modification`) | `tests/ep2_npc_gesture_test.tscn`; `tools/ep2_shots/npc_gesture_shot.tscn` | **`ep2-npc-gestures`** ("Variety") |
| N7 chair | `gold_town.gd` (`MinisterStep`, `build_office_stand_ins`, `_tick_minister`, `_minister_goes_home`), `ep2_town_people.gd` / `ep2_town_law.gd` only if the seat breaks them | `ep2_gold_town_test.tscn`, `ep2_npc_gesture_test.tscn`, `ep2_protected_retaliation_test.tscn`, `ep2_interior_visible_test.tscn` | **`ep2-seated-speaker`** |

## Order
N1 (blocks play, one small fix) -> N4 (one sign) -> N5 -> N2 -> N7 -> N6 (after N7: he gestures standing) -> N3 (mesh work, longest).
N4 + N5 are one beat on screen: capture them together. N6 + N7 likewise.

## State rules
- One item is `IN_CODE` at a time; states move forward only: OPEN -> CAUSE_FOUND -> IN_CODE -> GATED -> SHIPPED -> LIVE -> FOUNDER_VERIFIED.
- `CAUSE_FOUND`: the fault seen in a capture or a number from the engine. The leads in the ledger come from reading; none was run.
- `GATED`: a check that fails on the old code, wired into `.github/workflows/export-game.yml`.
- `SHIPPED`: the master SHA. `LIVE`: the CI run whose butler step succeeded. `FOUNDER_VERIFIED`: his own words only.
- Hand each finished item over with `python3 scripts/ship.py ready`.

## Keep
The platform (his words: "I love the platform"), Rich's authored case takes, the barman's wipe / lean / pour / slide, every recorded line,
Inferno's own rifle model, the license wall gestures already in `CUES`.
