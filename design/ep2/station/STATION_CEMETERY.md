# GoldMine Station, the carriage road and the cemetery beside it

Built 2027-01-02. House frame = the auction house's (`Ep2Cemetery.house_xform()`: origin at the porch,
`+z` on down the road, `+x` toward the rail line). Everything below that is house-local; the road and the
cemetery stand under `AuctionRoadChamber._visuals` (built in `_build_cemetery`), the station is built by
`Ep2HeistGetaway.build_station()` → `Ep2TrainStation.build()` as `house/aftermath/getaway/HeistTrain/GoldMineStation`.

## The way to the stop

| Piece | Where | File |
|---|---|---|
| Carriage road (the gang's way, drawn) | house frame `(5,-16) → (10.5,-9.5) → (15,0) → (17.2,15) → (19.2,35) → (21.5,45) → (30,61) → (46,80) → (68,104) → (95,134) → (118,160) → (137,182) → (148.5,192.5) → (151,196)`; 9 m wide; it follows the palace carriage's route | `Ep2TrainStation.ROAD`, `road_line()`, `build_road()` |
| Forecourt apron | `Ep2TrainStation.FORECOURT` = Rect2(131.0, 176.5, 35.5, 21.8): 35 × 21 m dirt apron in front of the platform | `build_road()` |
| Approach dressing | two lamp posts, whitewashed kerb stones on the last 78 m, `GOLDMINE STATION >` signpost | `_road_props()` |
| The ride | mounting up after the heist starts the ride; the horse follows the gang's track on its own, passes the cemetery, and **the episode ends at the train** (`at_train`) — `CHASE_END_S` (75 s) is only the cap | `auction_road.gd` `_ride_after_gang()` (steers round the hall's east landing) |

## The cemetery (moved)

Old site: 98 m off the auction road just before the gate, 124 m from the porch. **New site**: off the
**carriage road to the station**, 184 m past the porch and 71 m short of the platform (`GATE` house
(93.5, 0, 158.5), `INWARD` -0.846 rad, yard opens away from the road toward the rail line).

- `TRACK` (the spur): leaves the carriage road at about house (96, 135) and curves to the gate, then
  `STOP_IN` into the yard (where the undertaker's cart stands).
- Yard frame (z inward): iron-spiked front fence on a stone plinth with a timber arch (`CEMETERY` board,
  gold crown ball, lanterns on the posts, the two iron leaves swung in), split-rail sides and back; three
  bare trees; 13 old graves (stones and wooden crosses) left of the aisle; 36 new plots right (unchanged
  `plot(i)`); the stone crypt (`CRYPT`, 3.7 × 3.1 m, iron door with a gold cross, urns) in the back-left
  corner; a stone obelisk (`OBELISK`, plaque `1849`) closing the aisle; three dark cypresses along the
  back fence; a pale gravel aisle. The yard and crypt are solid (`walls()`, `solids()`).
- Walking: `Ep2Cemetery.in_way()` / `walk()` now cover the yard surround, the spur, **the carriage road
  corridor (±6.5 m)** and the forecourt, so he can walk from the auction road, round the hall and all the
  way to the station on foot; before, the cemetery was reachable only by leaving the road before the gate.
- The undertaker (`Ep2BurialDetail.ROAD_WAY`) drives down the auction road, past the gate, round the
  front of the hall, out along the carriage road to the spur, up the spur, through the gate — ~1016 m from
  the town church to the last plot (was ~500 m); unseen pace still 4 m/s.
- `Ep2Cemetery.LEAVES_S` stays the off-road story clamp (PORCH_S − 73): no story beat advances off the road.
- Skyline: `Ep2AuctionFar` builds `Cemetery` far + `StationRoad` far + `Ep2TrainStation.build_far()`.

## GoldMine Station (`Ep2TrainStation`, station frame = house − FRAME(150, 0, 201))

| Part | Numbers (station-local) | Notes |
|---|---|---|
| Track | along X at z +4, x −130..+170, top 0.60; ballast 5.2 m, ties every 0.72 m (one multimesh), rails + bright heads; siding at z 11.8 with an ore cart | the gold train stands at TRAIN_AT (140, 0.6, 205) |
| Platform | x −16.5..+11.5, z −2.1..+2.1, top 0.80; stone plinth, plank deck, cream edge boards; west ramp; steps from the forecourt at x 1.1 (the palace carriage draws up at local (2, −5), right at them) | |
| Depot | x −15.0..−2.5, z −7.85..−2.05, walls 0.8..4.7, ridge 7.0; GoldMine green clapboard, cream trim, gold lines, tin gable roof with gold ridge cap and finials | front (+Z, platform): waiting-room door, agent door, ticket bay window (3 lit panes, `TICKETS`), 3 windows; **back (−Z, forecourt): 3 lit windows + `GOLDMINE STATION`** |
| Depot canopy | from the front wall (y 4.28) down to the posts at z +1.9 (y 3.38), 4 bracketed posts, rafters, gold-edged front beam, fascia **GOLDMINE STATION** facing the track, 2 hanging lanterns | |
| Gablet + medallions | cross gablet on the front roof slope with the **GM disc** (1.18 m); the **west gable carries the big GM disc (1.5 m)** and `GOLDMINE`; the **east gable `GOLDMINE STATION`** | `gm_logo_disc.png`, alpha-scissor quad, emission 0.38 |
| Chimney | brick, back slope, stove smoke particles | |
| Freight house | x 4.6..11.0, z −7.2..−2.05, top 3.85, ridge 5.45; red-brown boards, half-open sliding door with cargo, `FREIGHT`, `GOLDMINE PROTOCOL` (east), `GOLDMINE` (west), shuttered window | |
| Water tower | (18.4, 0, −5.2): stone pad, 4 braced timber legs, tank Ø4.7 × 3.9 m, iron hoops, cone roof, finial, top ≈ 12.5 m, swinging spout + counterweight toward the track; `GOLDMINE` belt board | landmark from the porch |
| Semaphore | (16.6, 0, 7.4): 7.2 m white post, red lower-quadrant arm with white band, red lens, weight | |
| Telegraph line | 14 poles at z 7.6, x −118..+153 (station gap), two crossarms, insulators, 4 wires pole to pole | |
| Lamps | 3 platform posts (2 lit), 2 hanging canopy lanterns + 1 light, 2 forecourt/approach lamps; warm 1.25–1.35 energy, range 9–9.5 | |
| Furniture | 3 benches, queue rail at the bay, luggage barrow + trunks (GM-band), crates, barrels, ore sacks, coal heap, hitching rail and trough behind the depot | |
| Boards / flag | platform name boards `GOLDMINE` (track side + west end), `TELEGRAPH`, notice board (`GOLDMINE STATION / TRAINS ON THE HOUR / DAY 288 LINE / FREIGHT - TELEGRAPH`), 9.5 m flagpole with the **GM flag** (`Ep2GmFlag`) | |
| Yard fence | whitewashed post-and-rail round the back, **13 m gap where the carriage road comes in** | |

Theme: GoldMine's dark green + gold + GM disc (the auction/train palette) on 1870s depot architecture —
clapboard, tin roof, bay ticket window, canopy on bracketed posts, semaphore, water crane, telegraph.
Colours/materials come from the town kit's own texture helpers (`Ep2GoldTown._tex_mat`, `tex_siding`,
`tex_roof`) with `Ep2Pbr` stone/brick where the extras pack is mounted.

## Tests

- `tests/ep2_burials_test.tscn -- only=road` — the site (beyond the hall, toward the stop), clearances,
  spur join, cart way length/turns, the walk from the road to the gate, fence, corridor, crypt walls, burial.
- `tests/ep2_heist_film_test.tscn` — the station standing with the train, and the ride to the station
  (ends at the train, passes the cemetery, never blocked).
- Pictures: `tools/ep2_shots/station_shot.tscn -- out=<dir>` (needs xvfb + gl_compatibility).
