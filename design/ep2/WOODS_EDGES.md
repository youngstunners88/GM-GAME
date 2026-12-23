# The edges of the bear woods

What stops a player wandering off the trail, and what he finds there.

| Where | What | Numbers (constants in code) |
|---|---|---|
| Behind the elevator building | Open ground all the way round. Back wall: **28 is always good ∞**. Wall on the +x side: **Cut out all the noise. / Improvise, adapt & overcome. / Grand rising continues.** Black spray paint. | `Ep2WoodsRim.HOUSE_*` |
| North edge | A cliff. Over the edge is a real fall and ends the attempt. | edge z about -23, 48 m deep |
| Far left / right | Wolves, by distance from the nearest trail: howls at 42 m, barking shapes at 52 m, attack at 62 m. Lingering inside the warning zones also brings them on. | `Ep2WolfPack.HOWL_D / WARN_D / ATTACK_D`, minimum warnings 2.5 s + 4 s |

**Attack:** 3 wolves, two coming in at a time; a new wave from the trail side every 11 s (down to 6 s), up to 7. Faster than a sprint
(9.2 against 5.6 m/s). One bite, one heart. Running back at once gets him out; standing his ground ends the attempt in about 17 s.

**Restart:** cliff and wolves put him at the bottom of the mine elevator with full health; the cage takes him up and the story goes on where the
woods begin. Bear fights keep their own surface checkpoint.

**Coats:** timber, gray and white (`Ep2Wolf.COATS`); the first three he meets are one of each, `Ep2WolfPack.POOL_COATS` sets the rest. Same
skeleton, clips, speed and health. Gray and white are the founder's sculpts (about 5M triangles, heads turned):
`tools/ep2_blender/prep_sculpted_wolf.py` reduces, bakes and straightens them, then the rig tool takes them with `--wolf gray|white`.

**Wolf model:** `tools/ep2_blender/rig_timber_wolf.py` cuts the slab, opens the mouth (palate, tongue, teeth), skins and writes ten clips. Coat light in
`Ep2Wolf._light_coat`: check it in sun AND shade, the woods' sun is strong. The model is in the streamed pack: no pack, no wolves.
