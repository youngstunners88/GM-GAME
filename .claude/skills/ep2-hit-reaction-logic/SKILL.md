---
name: ep2-hit-reaction-logic
description: Whatever a round, an arrow or a pickaxe swing strikes in Episode 2 reacts as it would in the real world - glass breaks, timber splinters and keeps the gouge, the ground scars and puffs, a person, horse or bear takes the hit with the same consequences as a round. Use for "the axe/pickaxe does nothing", "shooting the ground does nothing", "the Gatling leaves no mark", a new weapon, a new shootable prop, or any hit that passes through or leaves no trace.
---

# Hit-reaction logic (founder 2026-11-29)

> "The axe should also be able to cause specific damage to items like windows and everything it strikes for goodness sake. I want
> you to build a logic skill for these kinds of things." ... "The ground needs to reflect damage when shot period no matter the
> weapon especially the gatling and this is the case for any weapon or item that is shot in episode 2."

This is the hit-specific part of `ep2-world-common-sense`: a strike never passes through and never leaves the world unchanged.

## The table (material x weapon -> response)

| Struck | Round (any gun, Gatling) | Pickaxe swing (within `Ep2ArmoryState.PICK_REACH`) | Where |
|---|---|---|---|
| Window glass (town kit panes) | breaks: hole, cracked rim, shards, glass sound, a fine | breaks, same as a round | `Ep2TownLaw._hit_window` -> `Ep2TownGlass.break_pane` |
| Facade timber | bullet hole + chips + splinter sound, a fine | gouge (`IMPACTS.hit(..., "wood", 2.2)`) + chips + splinter sound, a fine | `_hit_facade` / `melee_swing` |
| Street (sand) | scar + sand puff where the round lands | larger scar | `Ep2TownLaw._mark_street` |
| Forest floor / trail (dirt) | scar + dirt puff, unless a trunk stops the round first | gouge | `WoodsQuadChamber._mark_floor`, `Ep2Interlude._impact_ground` |
| Gatling yard ground | puff + lasting scar per round | - | `Ep2GatlingPost._shoot_one` |
| Gatling plates / billboard | ring and swing / holes then shredding | - | `Ep2GatlingPost._hit_target` |
| A man of the Stockpile (`crew_man.gd`) | wounded; the head or a second hit kills; the arrest either way | the same | `Ep2TownLaw._hit_hand` -> `yard_loss.gd` |
| Person, horse, donkey, corpse (town) | the law's own consequences (kill, wound, startle, blood) | the same, through the same resolver | `Ep2TownLaw._resolve_hit` |
| Bear (woods) | wound, blood, tally, brain reaction | four landed swings for a bear | `woods_quad._on_pickaxe_hit` |
| Bandit (trail) | down | two swings for a man | `lake_trail._hit_along` |

Effects live in `src/episode2/fx/ep2_impacts.gd`. It has no `class_name` (no class-cache step), so preload it:
`const IMPACTS := preload(...)`, already declared on `Ep2Interlude`. Surfaces: `sand`, `dirt`, `grass`, `wood`, `stone`, `metal`.

## Rules

1. A mark stands `MARK_LIFT` (12 mm) off its surface. A mark on the surface z-fights and blinks (the wanted-board bug).
2. A room keeps at most `MAX_MARKS` (64) marks per parent; the oldest goes. A Gatling drum must not cost a frame on the web build.
3. Marks from a combat room go under `attempt_fx_root()`, so a death retry clears them (`checkpoint-rollback`).
4. One line, one target: whatever stands first on the line takes the strike. The ground only takes it when nothing did first.
5. A pickaxe swing uses the round's trace limited to the pick's reach (`shot_reach`), never a separate, weaker test.

## Where and how it is struck (founder 2027-01-02)

> "In that particular area where they get hit, that's where the blood must be ... we see that their body reacts."

One call for any body: `Ep2BloodFx.wound(fx_root, body, at, dir, size, kind, react)`. `kind` is `round`, `heavy`, `arrow` or `axe`
(`Ep2Interlude._blow_kind()`); `dir` for the pick is `_swing_force(dir)`, which follows the cut he is making. Never place a stain by hand.

| Piece | File |
|---|---|
| The skin under the line, its normal and bone | `fx/ep2_body_strike.gd` (each mesh read once, `_warm_bodies` does it during the room build) |
| The body gives way along the force and springs back | `actors/ep2_impact_pose.gd` |
| Which way a dead man falls, which way a struck one reels | `Ep2TownFolk.struck(dir)` |
| A bear driven back, turned as he falls | `Ep2BearBrain.struck(dir, kind)` |
| A horse in pain: head up, bolt, limp, head hanging | `actors/ep2_horse_pain.gd`; the keeper's `horse_shot` (town life, stable yard), `_bandit_horse_hurt` (trail), `_horse_bolts` (lake) |
| A trunk's real bark on the line | `fx/ep2_trunk_strike.gd`, `Ep2RiverWood.bark_on_line`; the mark is `IMPACTS.chip` |
| A pane broken from the point it was struck | `Ep2TownGlass.shatter` (`BROKEN` keeps every blow, so a reload breaks it the same way) |
| Which way a bear falls | `Ep2BearKit.fall_by(bear, dir)` before the "dead" pose; `head_lies`; the clip is built in `actors/ep2_bear_front_fall.gd` |
| His own horse's wounds, each where it was hit | `Ep2HorseWound.spot_of(hit)` -> `armory.wound_horse(spot)` -> `wear(..., spots)`; Logan's rounds `Ep2HorsePatch._plan` |
| Bottles, lamps, mirrors, tins, furniture in town | `chamber/ep2_town_goods.gd` (what breaks and how: `COLLAPSES`, `STANDS`, `GLASS`, `LOOSE`, by mesh and material name), pieces `fx/ep2_break_mesh.gd` |
| A rider on a moving horse | `actors/ep2_rider_seat.gd` |

Gate `tests/ep2_struck_bodies_test.tscn` (`-- rider|horse|body|bear|bearfall|horsewound|tree|window|goods`); pictures `tools/ep2_shots/struck_bodies_shot.tscn`.

## Open items (not built yet)

- The hideout, Logan's cabin and the auction hall have no `ep2_town_goods`: their props do not break.
- The back-lot miners (`ep2_back_lot_miners.gd`) are not in `Ep2TownLaw.trace`: they stop and look at a shot, but a round passes through.
- Logan's Lake does not mark its terrain yet (shore heights vary: use the room's own height query).

## Evidence

`tests/ep2_new_fixes_1129_test.tscn`: a swing breaks a real kit window, gouges timber, scars the street; every mark is lifted; a round
marks the forest floor and the retry clears it.
