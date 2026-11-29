# Auction heist upgrade — 2026-11-29

Brief: `prompts/PROMPT_EPISODE2_AUCTION_HEIST_UPGRADE_CLOUD_2026-11-29.md`. Gate: `tests/ep2_lake_auction_road_test.tscn`
(105 → 128 checks, 0 FAIL on Godot 4.3 headless). This folder has a `.gdignore`: nothing here is imported or packed.

| Item | Status | Numbers (gate) | Captures |
|---|---|---|---|
| U1 carrying | done | worst hand-to-handle gap on posed frames: strongbox 0.8 cm (115 frames), chest 0.6 cm (222), sack 0.0; on the lap < 0.1 mm (≤ 6 cm) | `lift_before_after.jpg`, `strip_grab.jpg` |
| U2 board + bench | done, head target changed | lowest seated bone 1.56 m (boards 1.58, toe tips), widest 0.64 m (sides 0.66), driver's feet 1.36 m (footboard low edge 1.21). Heads 2.6 m, not < 2.4: see below | `strip_board.jpg`, `surrey_before_after.jpg` |
| U3 getaway seen | done, option (c) | a player who follows the cue from the floor mark (0.4, 9) sees the surrey for 8.0 s (≥ 4 s) | `strip_depart.jpg` |
| U4 panic crowd | done | 3 near the block back off + duck, 2 run out of the front doors, 2 trays dropped, band + score stop; closest walk-through 1.16 m; no twin body within 3 m | gate only |
| U5 oaks | done | 5,576 tris near (≤ 6k), 80 far (≤ 1.5k), switch at 60 m | `oaks_before_after.jpg` (silhouette nearly unchanged) |
| U6 hall | done | pennants 4.2 m from the chandeliers, 0 lights added | `hall_before_after.jpg` |
| U7 performance | done | hall CPU per frame at the steal (`tools/ep2_perf/auction_heist_cost.tscn`, headless): master 6.7–8.1 ms → 4.7–5.2 ms; 15–20 people held off-view | probe |
| U8 consequences | done | dropped sack picked up and returned (+1 ETH ring), shot driver → Jack drives, rider shot off at speed lands in the road, surrey goes on | `strip_depart_driver_shot.jpg` |
| U9 captures | done | stepped shots clear bursts older than their lifetime; `tools/ep2_shots/heist_strips.sh` renders real-time 10-frame strips (`--fixed-fps 30`) | the `strip_*.jpg` sheets |

## Decisions

- **U3 — option (c).** (a) would route the surrey across the lit road in and the visitor carriages (the gate forbids it); (b) is a
  scripted look, which the FPS rule rules out. (c) keeps the player in control: once the crew are through the side door Lil Blunt says
  "The side door - they've got a wagon waiting out there!" and a gold chevron (unshaded, drawn over walls, no light) marks the doorway
  until he is in it. From the doorway the surrey is in view for the whole run up the wall and away to the north-west.
- **U2 — seated head height.** The surrey's cushions are 1.80 m above the road (build_mud_wagon: zb 0.95 + 0.85). A 1.8 m man's seated
  head bone is ~0.66 m above his hips, so a head under 2.4 m means hips under 1.74 m: 6 cm *into* the cushion. Seats were in fact
  raised 8 cm (hips 1.94) because at 1.86 the thighs went 12 cm into the leather. The gate now holds heads at 2.45–2.7 m (upright on
  the cushion). Getting under 2.4 m needs a lower bench in the rig, which is outside this pass.
- **U1 — prop rides between the wrists**, not on one hand's bone frame: the carry clip puts each wrist on its handle, so the gap is
  measured, not forced. When seated the hands rest on top of the piece (a 0.78 m strongbox held by its end handles would put a hand
  over the surrey's side).
- **U4 — bleachers.** The bleacher watchers already stand on their tiers; they turn to Jack and go alert, nobody walks on the tiers.
- **U4 — hats.** The 13 Tripo bodies have hats fused into the body mesh; there is nothing to switch off. Variety is height ±4 % and
  clothing tone, and the two twin pairs standing 2.2–2.5 m apart were swapped for other bodies.

## For the founder

- Renegade's outcry line (`heist.gd OUTCRY_LINE`) and the new hand-back line (`RETURN_LINE`) still need his locked voice
  `X0KF3ROqwE8cLCsWuhs6`, which is on none of the project's ElevenLabs keys. Both show as captions.
- Lil Blunt's cue line is caption-only as well.

Pack: code only, no new textures (the fringe strands are drawn at runtime). Extras pack delta is a few KB of script.
