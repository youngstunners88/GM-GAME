---
name: ep2-moving-grain
description: A thing that MOVES in Episode 2 whose colour or grain slides, swims, flickers or "becomes the background / the sand" (wheelbarrow, cart, shovel, pick, crate, sledge). Use for "the wheelbarrow glitches", "the colour becomes the sand", "the wood crawls when it rolls", and before giving any carried, rolled or swung prop a town material.
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# The picture travels with the thing

## Cause
`Ep2GoldTown._tex_mat` / `Ep2Pbr.tinted` / `desert_ground_mat` are **world** triplanar (`uv1_world_triplanar = true`): the picture is
fixed to the ground. Right for walls and heaps. On a thing that moves, the thing slides through the picture, so its wood crawls, and a
load in `desert_ground_mat` is the very sand it rolls over. Second cause, same report: bright kit iron (`SP_Iron`) mirrors sand and sky.

## Fix (one place: `stockpile_site.gd`)
- `SITE.take_moving(kit, piece, parent)` instead of `SITE.take` for anything carried, rolled or swung.
- `SITE.ride(node)` for a node that already has its material (call it AFTER the material is set, e.g. after `wet_dirt`).
- Both make a cached copy with `uv1_world_triplanar = false`, and swap `SP_Iron` for the depot's dark iron.
- Never edit the shared material itself: walls would change too.

## Proof
`tests/ep2_stockpile_pick_smoke_test.tscn -- only=grain` steps the real town, lists every mesh that moved, and fails if one wears a
world-mapped material. To see it fail: make `_on_the_piece` return `mat`; it names eight pieces. A new moving prop is covered as soon as
it moves in that run. One still picture cannot show this fault: compare two moments of the same thing.
