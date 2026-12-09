# F9 findings - the road to the auction grounds (2026-12-09, measured; not yet fixed)

Tools: `tools/ep2_shots/auction_road_obstacles.tscn` -> `tools/ep2_map/f9_road_audit.py`;
`tools/ep2_shots/auction_road_ride.tscn` -> `tools/ep2_map/f9_ride_frames.py`. Skill: `ep2-auction-road-f9`.
Session prompt: `prompts/PROMPT_F9_AUCTION_ROAD_2026-12-09.md`.

**Founder's rule (FIX_THE_SHIT_1.md):** mountain fixed -> tunnel; mountain misplaced -> fix it.

These measurements come from the rooms assembled the way `world_routes` hands over at the fork (`adopt_trail`, with the trail's
copy of Logan's Lake from `preview_lake`). They are NOT from the founder's own session. The mountain is **not reproduced yet**.

| File | What it shows |
|---|---|
| `topdown_trail.jpg` | road (yellow), roam corridor (box), the trail ridden before the fork (cyan), lake ground above the trail (green dots), every footprint (red = in the way) |
| `F9_AUDIT_trail.md` | the audit numbers for the live route |
| `ride_contact_sheet.jpg` + `F9_RIDE.md` | the ride from the trail's start to the gate every 10 m, mounted eye; crown fill per oak |
| `ride_030.jpg` | ground-colour seam left of the road at s 126 (trail floor vs road room ground); claim wagon across the road |
| `ride_045.jpg` | far oaks as flat floating discs (60 m LOD, no fade); the ground washed out to flat yellow |
| `ride_050.jpg` | the near oak after the hand-over (0.44 -> 0.97 filled in one 10 m step) |

Findings:
- No landform on the road or the trail: `Mesas` 1.1-1.9 km off; the copied lake's `ShoreAndMountain` 291 m right of the road.
- The trail runs under the copied lake's ground for 32 m (0.2-0.77 m) near the lake end.
- On the strip: the fork signpost board (overhangs by ~1.1 m at s 7) and the claim wagon (s 128-132).
- Ten scenery meshes and 70 actor meshes in view of the road hand over at 60 m with fade DISABLED.
- The lake -> road route (`adopt_lake`) is dead code since C7 (`LogansLakeChamber._on_road_start()` returns false).

Next: reproduce on the real session path (`Ep2Playtest.AUCTION`); see the prompt, step 1.
