---
name: ep2-bison-herd-impact
description: The buffalo herd in GM Game Episode 2 - the 2 BTC kill, bellows and grunts that sound like buffalo, and trees that lean or break when the herd runs through them, restored on retry. TRIGGER on "buffalo", "bison", "2 BTC", "buffalo sound", "break the trees", "stampede".
---

# The herd

- **Pay:** `BISON_BTC` in `lake_trail.gd`, through `_pay_combat_kill(true, at, BISON_BTC, false)`. The last argument keeps Lil Blunt from saying his
  "man down" line over an animal.
- **Voice:** `bison_bellow_*` before the charge and on a death, `bison_grunt_*` every few strides while running, from one animal in the herd (3D). Made by
  `tools/ep2_audio/synth_wildlife.py <name> ...`. The resonances sit above 180 Hz so a phone speaker can play them.
- **Trees:** the stampede is given `trees` as `(x, z, trunk radius)`. A square hit (`SQUARE_HIT`) or a second hit breaks one, a glancing hit bends it. The
  chamber hears `tree_struck` and swaps that MultiMesh instance for a real node that falls the way the herd runs, over a stump.
- **Retry:** `_restore_firs` puts every instance back. Any new destructible scenery needs the same.

## Traps
- A MultiMesh instance cannot be hidden: shrink it and sink it, and keep the original transform in `_fir_places`.
- Killing the last animal, or the herd passing, frees the stampede. Broken trees belong to the chamber so they stay down.

## Gate
`tests/ep2_hammer_men_river_test.tscn -- herd`, `ep2_wildlife_combat`. Look: `hammer_ridge_river_shot.tscn -- part=herd`.
