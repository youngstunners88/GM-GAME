---
name: ep2-inferno-rifle-grip
description: Inferno Bull's hands must really be closed round his Winchester - upright carry, shouldered aim, the rifle on the quad's handlebar mount. How the hold is built (gun origin, hand frames, finger bones, elbow poles), how to tune it in seconds and how to prove it on the drawn skin. TRIGGER on "rifle not gripped properly", "hands not on the gun", "more upright", "left hand further back / tilt", any new rifle GLB for Inferno, or edits to ep2_bull_hip_fire.gd / inferno_bull_rigged.glb.
---
# What the founder wants (2026-12-23)
On foot he holds it in the LEFT fist alone (founder, 2026-12-27): `ep2-inferno-stance`. This page is for the two-handed holds and the quad.
"The rifle is still not being gripped properly by Inferno's hands ... it should be in a more upright position ... his left hand should shift
further back and tilt a bit." His sketch: the barrel nearly vertical, the stock passing THROUGH the right fist.
Board: `docs/founder-feedback/2026-12-23_fix/before_after.jpg`.

# Why it kept coming back
1. **A gun swap moved the gun, not the markers.** `inferno_gm_winchester.glb` had its origin at the bottom of the butt; the older rifle was
   centred. The grip markers were for the older one, so the gun was drawn about 19 cm beside his palms.
2. **The tests measured palm to MARKER**, never palm to the drawn gun, so they stayed green. A marker is not the gun.
3. The hands were only moved to a point: never turned to the gun, and there were no finger bones to close.

# How the hold works (`src/episode2/actors/ep2_bull_hip_fire.gd`)
- Rifle frame: x = its left side, y = top, z = muzzle. `WRIST_GRIP` / `FORE_GRIP` = middle of the wood, measured on the mesh.
- `RIGHT_GRIP_M` / `LEFT_GRIP_M` = where that wood sits inside each closed hand (hand-bone frame, 2.4 m model). Handlebars still use
  `Ep2BullHero.*_PALM_M`; do not mix them.
- `_hand_basis` turns the hand to the wood (`*_turn`, `*_cant`: x = carry, y = aim). `_grip_hand` solves the arm, shares the twist between
  wrist, forearm and (only when it is big) shoulder, and bends the fingers. `*_pole` = elbow direction.
- `_ride_rifle` (quad) uses the same functions. Change one pose, look at all of them.
- Finger bones come from `tools/ep2_forge/inferno_finger_bones.py`. A re-exported Inferno needs it again (`--check` tells you).

# On the quad: the handlebar mount
- `src/episode2/art/ep2_quad_gun_mount.gd` draws the clamps, rails, post, yoke and cradle; `Ep2TownQuad.gun_local` places the rifle: `WRIST_GRIP` on the
  right-hand grip, `FORE_GRIP` in the cradle. `_mounted_rifle()` turns it about the cradle; his right hand never leaves the stock and his left never leaves its bar.
- `ride_carry` is the only time the rifle leaves the mount (sitting down with it, getting off in town).
- Swing limits `RIDE_YAW_MIN / MAX` are measured from the cradle, not from his body. Narrower than about 1.1 to the right and he ignores a bear running beside him.
- Quick check: `ep2_spatial_fit_test.tscn -- only=ride` (about 50 s); pictures: `ride_fire_shot.tscn -- ride=1`.

# Recipe
1. New gun? Compare its bounding box with the old one FIRST. Put the offset in the GLB's node, not in the markers.
2. `godot --headless --path . res://tools/ep2_shots/inferno_grip_probe.tscn` (about 4 s): best turn / elbow / cant per hand.
   The lowest score is a start, not the answer: elbows out to the side scored best and left a ragged left shoulder. Elbow tucked = round.
   Keep the forearm twist well away from 180 degrees: past it the arm flips to the other side and folds or flickers. The one-handed saddle
   shot keeps the carry's turn (`RIDE_ONE_POLE`) for that reason.
3. Capture `tools/ep2_shots/inferno_grip_shot.tscn` with `scene=hideout`, `scene=lift` and `scene=ride`, and LOOK at every picture.
   The shot far to his right from the quad is the pose that breaks first (sleeve stretch): the elbow must lift (`RIDE_POLE_WIDE`).
4. Gate: `tests/ep2_inferno_grip_test.tscn` -> `EP2_INFERNO_GRIP: 16 checks, 0 FAIL`. It skins the hand on the CPU and measures it round the
   gun's own vertices. Then `ep2_character_motion_test`, `ep2_spatial_fit_test`
   (slow, but it is the one that measures arm-skin stretch in the saddle: tune the pose, never the 20 cm limit), `ep2_hideout_corrections_test`.

# Limits
- The stock behind the lever is 16 cm deep at his scale, so the right fist clasps it from both sides (180 degrees) and cannot close fully.
- Only GLB changes need a reimport. Never commit the `.import` churn it leaves.
