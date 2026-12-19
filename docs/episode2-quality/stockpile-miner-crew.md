# Stockpile crew | 2026-12-18

The Stockpile has five hands, separate from the back-lot miners and the
auction hall. The redesigned crew keep their routes, station jobs and roles
in the town, including pausing and reacting to danger. This is a local
candidate, not a published or founder-accepted build.

- **Shoveler:** rust canvas, rolled cuffs, suspenders and a slouch hat. A
  shovel-led scoop and turn replace the hand-height switch that could flip
  the entire shovel. The support hand can slide along the same shaft.
- **Two cart hands:** sand-and-indigo under broad felt, and moss/brown under a
  soft work cap. A grounded stride, slower turns, acceleration up to the
  working pace and wheel rotation tied to actual distance replace the raw
  walk. The pusher tips the barrow before the load disappears.
- **Scale worker:** a collarless waistcoat, brass buttons, felt and a small
  ore sample pan. The worker plants his feet outside the balance base.
- **Fire tender:** an apron and faded red neckerchief. He uses an iron poker
  to stir the existing fire; the fire, its blocking and the route are unchanged.

## Sources and constraints

The five `sp_*.glb` models are built with
`tools/ep2_blender/build_mpfb_folk.py` and the companion
`stockpile_workwear.py`. The fitted MakeHuman/MPFB2 body, suit substrate,
shoes, and skin are CC0 assets from the existing project pipeline. The
wardrobe script authors the new headwear, neckerchiefs, leather fittings,
cuffs, waistcoat and apron locally. Each model keeps the MPFB2 Mixamo rig
used in the project (52 bones). No external generation or paid service.
Stockpile poses live in `stockpile_motion.gd`; the shared library and other
people are unchanged. All five GLBs together are about 1.6 MiB on disk.

## Verification

Run `godot --headless --path . --fixed-fps 30 res://tests/ep2_stockpile_test.tscn`
with the pinned 4.3 editor and a fresh save directory. The gate checks the
role silhouettes, exact loop seams, the actual post-IK hand positions,
cart braking, yaw, wheel travel, tip, route clearance, Reserve access, and
independent auction arm contact. The visual check uses the live town scene
at player eye height, not standalone model renders.

## Follow-up: one visible job chain

The first pass improved individual poses, but each worker still acted out
an isolated loop. Now the cart stops facing a marked receiving tray. The
same ore sample slides out, lands, rides the shovel, lands in the waiting
pan, presses the beam balance down, and tips into the marked storage box.
The ore is depicted as a small sample load for assay, not refinery output;
this is ambient set dressing and does not award gameplay gold.
The receiving tray and bench sit inside the same small working area,
between the existing turn and fence. The old scale housing, fire tender,
barrow route, Reserve and back-lot workers are retained. An arriving cart
waits on its legs if the tray is full; the shovel and scale hands only
work when their input container has ore. No new tutorial or player action.

`stockpile_ore_flow.gd` owns the few shared rock meshes and tracks each batch
against one container or flight at a time. The regression echoes the
per-stage distances and follows one actual batch from cart to storage;
existing collision and pose checks remain in the gate. For visual review,
run `res://tools/ep2_shots/stockpile_ore_flow_shot.tscn` at fixed 30 fps
with an output directory after `--` in the Compatibility renderer.
