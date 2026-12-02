# C5: Inferno drives round the Reserve and over a bridge

**Cause (measured).** Both quad legs used the same old road (16, 1478) -> (70, 1500), which crosses the Reserve's plinth (x 34.1..41.9,
z 1481.1..1489.9) between z 1485.4 and 1488.6: the ride-off to Blondie's after the drop-off (woods_quad `_bull_ride_off`) and the ride
back in after the Gatling (gold_town `QUAD_RETURN`, reversed by `_ride_off`). The Reserve was placed on that road on 2026-11-21 and the
road was never re-laid. There was no bridge: the road ran east over open ground and never crossed the river or the railway. Also found
by the trace: turning into the Armory lane at (-12, 1452), the quad's tail sat 0.4 m inside Bldg_E's side wall.

**Fix.** One road for both legs (`Ep2TownBridge.ROAD_OUT`): out of the street between the church and the Reserve (x 16), behind both
(z 1496, outside the walkable town), east to a timber trestle at x 96 that climbs over the river to a deck 6 m above the rails and comes
down beyond them, clear of Fort Knox's hill, on to Blondie's. The bridge is CAD (`tools/ep2_cad/bridge_cad.py`: a 4 m deck bay, bents
2/4/7 m, an 8 m girder bay over the track, stone abutments; 1,224 triangles) -> `tools/ep2_blender/build_bridge.py` ->
`extras/town/bridge_kit.glb` (73 KB), instanced along one deck profile (`deck_y`). `Ep2TownQuad.drive()` used to drop the points'
heights (the first capture showed the quad running along the railway UNDER the bridge); it keeps them now, and the quad pitches on
the ramps. Off the street the quad rides at 12 m/s (the road is ~2.5x longer); in town nothing changed. The lane turn moved to
(-12, 1453.2). The bridge is inked on the region map over the chart's own river and railway.

**Gate.** `tests/ep2_quad_route_test` (CI pin `EP2_QUAD_ROUTE: 9 checks, 0 failed`): both legs traced every 0.5 m with the quad's own
box against every building and porch, the Reserve, the Stockpile and the hill (zero hits); both cross the bridge at deck height; a
deck bay carries every metre; the deck clears the train; the real Ep2TownQuad rides the deck (worst 0.00 m). With the old roads:
4 fail (the Reserve on both legs, Bldg_E, no bridge); with the old drive(): the quad is 6.00 m below the deck.
Unchanged and green locally: spatial fit 74/0 (ride boot), gold town, interlude, lift/forest/road, protected woods, quad music, stockpile.

Not checked: how far off the bridge reads from the Armory yard while Inferno crosses it in play (the woods ride-off still hands over
to the town room at 110 m, before the bridge, so the crossing is seen on his ride back in).
