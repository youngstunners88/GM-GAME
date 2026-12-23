# The edges of the bear woods

What stops a player wandering off the trail, and what he finds there.

| Where | What | Numbers (constants in code) |
|---|---|---|
| Behind the elevator building | Open ground all the way round. Back wall: **28 is always good ∞**. Wall on the +x side: **Cut out all the noise. / Improvise, adapt & overcome. / Grand rising continues.** Black spray paint. | `Ep2WoodsRim.HOUSE_*` |
| North edge | A cliff. Over the edge is a real fall and ends the attempt. | edge z about -23, 48 m deep |
| Far left / right | Wolves, by distance from the nearest trail: howls at 42 m, barking shapes at 52 m, attack at 62 m. Lingering inside the warning zones also brings them on. | `Ep2WolfPack.HOWL_D / WARN_D / ATTACK_D`, minimum warnings 2.5 s + 4 s |

**The wolves' ground** (`Ep2WolfWood`, `src/episode2/chamber/ep2_wolf_wood.gd`): from 41 m off the trail out to 200 m, both sides, z -20 to 332. Old
firs that close in with depth (about half as many trunks again at 110 m as at 55 m), dead standing timber, windfall, boulders, brush, four rock dens
with old bones (`DENS`). Mist starts at 40 m and is full at 100 m (`MIST_*`); it lifts again on the way back and leaves the woods' own air as it was.

**They come from the distance.** A wolf is only ever put into the wood 36-62 m away and where he cannot see it (`Ep2WolfPack.in_sight`: outside his
view, behind boughs or trunks, or gone in the mist). For the first ones `_look_for_place` also wants an open lane for the last 35 m, so that he
sees them come: eyes shining in the mist, then the shape, at a lope and then a walk. They leave the same way, and a body is only cleared away out
of his sight.

**Four kinds** run in it, seven sizes and tones in all: see Coats.

**Attack:** 3 wolves, two coming in at a time; a new wave from his flanks and back every 11 s (down to 6 s), up to 7. Faster than a sprint
(9.2 against 5.6 m/s). One bite, one heart. Running back at once gets him out; standing his ground ends the attempt in about 17 s.

**Restart:** cliff and wolves put him at the bottom of the mine elevator with full health; the cage takes him up and the story goes on where the
woods begin. Bear fights keep their own surface checkpoint.

**Coats:** timber, gray, white and black-and-white (`shadow`), `Ep2Wolf.COATS`: same skeleton, clips, speed and health. `Ep2WolfPack.POOL_COATS` says who
is called when, how big and in what tone; the first three he meets are gray, white and timber (gray and black look alike
from the front, so they are not called together).

**Gray and white:** the founder's sculpts (about 5M triangles, heads turned): `tools/ep2_blender/prep_sculpted_wolf.py` reduces, bakes and straightens
them, then the rig tool takes them with `--wolf gray|white`.

**Black wolf:** the founder's "gray wolf 3d model.glb" (5M triangles, no rig, head turned). `tools/ep2_blender/prep_shadow_wolf.py <glb> <work.glb>` straightens it
and bakes it down to 25k; `rig_timber_wolf.py <work.glb> shadow_wolf.glb --wolf shadow --tris 30000` gives it the same skeleton and clips.
Pictures: `tools/ep2_shots/wolf_wood_shot.tscn`.

**Wolf model:** `tools/ep2_blender/rig_timber_wolf.py` cuts the slab, opens the mouth (palate, tongue, teeth), skins and writes ten clips. Coat light in
`Ep2Wolf._light_coat`: check it in sun AND shade, the woods' sun is strong. The model is in the streamed pack: no pack, no wolves.
