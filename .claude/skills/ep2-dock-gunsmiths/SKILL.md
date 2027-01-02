---
name: ep2-dock-gunsmiths
description: Rich and Utah fighting from the day-88 dock with their own guns (Winchester, golden Thompson), slinging them for the crane and the carry, and Lil Blunt's river-only lines. Use when changing the last gate's numbers, the two men on the dock, an NPC that slings and draws a long gun, or what Lil Blunt says on the ridge. TRIGGER on "Rich and Utah shoot", "gunsmiths", "sling", "strap", "river finale", "dock fight", "river lines".
---

# The gunsmiths on the dock

| What | Code |
|---|---|
| Who shoots what, turns, posts, limits | `src/episode2/chamber/ep2_dock_fight.gd` (`TURNS`, `POSTS`, `KILLS`, `WOUNDS`) |
| One man: clips, gun, strap, draw and sling, flash and sound | `src/episode2/actors/ep2_dock_gunner.gd` |
| The gun follows hand or back after every other pose change | `src/episode2/actors/ep2_gun_rest.gd` (last modifier on the skeleton) |
| Aim from the waist | `src/episode2/actors/ep2_torso_aim.gd` (first modifier) |
| Last gate numbers | `river_cover.gd` `WAVES`, `ARCHERS`, `RAFT_CREWS`, `RIVER_BEARS_MOST` |
| His river lines | `src/episode2/chamber/ep2_river_says.gd` |

## Rules
1. One gun node for each man. It is never copied or hidden; it is on his back or in his hand.
2. States: `watch`/`crane` <-> `fight`. The crane starts only when `Ep2DockFight.clear()`: both slung, both back where they wait. No round after
   the last gate is clear.
3. They help, they do not win: `KILLS` and `WOUNDS` in one attempt, damage with `player_caused` false, no pay, no tally, no remark.
4. Modifier order: aim, stoop, arm reaches, gun. Add a new one in that order.
5. Lil Blunt's pools hold line ids; only a recorded id is ever picked. Words: `assets/town-audio.json`, `river_lb_*`; a new
   line raises the pinned counts of `EP2_RESIDUALS_1028` and maybe `EP2_DOCK_FINALE` in `export-game.yml`.

## Traps
- **Measure his boots before a gun goes on.** `Ep2SpatialFit.sole_offset` takes the lowest mesh under the skeleton: a rifle hung there first made
  both men float 19 cm, and their hands missed the Shipment.
- His idle has no keys for collarbones and wrists: leave a fight clip through `FightEase`, or its shoulders stay on under the idle.
- The first-person Thompson (`extras/armory/meshy/thompson_gold.glb`) has Lil Blunt's glove baked in. An NPC takes `showcase/golden_tommy.glb`.
- Bone poses read after a frame are without the modifiers: a test reads them through `Ep2SpatialFit.attach_tap`.

Gate: `tests/ep2_dock_finale_test.tscn` (`--fixed-fps 30`), then `ep2_day88_dock_test`, `ep2_river_cover_test`, `ep2_river_run_escort_test`.
Pictures: `tools/ep2_shots/dock_fight_film.tscn -- cam=near|ridge|rich|utah|richback|utahback`.
