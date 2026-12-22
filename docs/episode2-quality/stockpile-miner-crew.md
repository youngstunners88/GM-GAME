# Stockpile crew and depot | 2026-12-22

Before / after in the real town: `design/ep2/stockpile/crew-20261222/before_after_depot.jpg`.

Five miners work one line, each waiting on the man before him:

1. **Breaker** squats, lifts a boulder off the heap, sets it on the iron block and splits it with five sledge blows.
2. **Loader** picks each of the four pieces off the ground and drops it in the barrow.
3. **Hauler** heaves the shafts up (the first pull does not take), leans the load across the yard and tips it into the box on the scale.
4. **Weighmaster** slides the poise until the beam floats level, then writes the weight in his book.
5. **Carrier** rocks the box, lifts it, lugs it into the shed with a stop to hitch it higher, pours it into the strong bin and brings it back.

Every piece of ore is one tracked node from the split to the bin (`stockpile_ore.gd`): it cannot appear in the barrow or vanish.
The crew stop and turn on a shot, keep hold of what they carry, and the barrow stops for Lil Blunt.

## Sources

- Bodies: four Meshy 7 models (`tools/meshy/stockpile_crew.py`, stills and receipts in `design/ep2/stockpile/crew-20261222/`), plus the
  existing Meshy prospector `auction_guest_youth.glb` as the loader.
- Clips: `tools/meshy/stockpile_crew_clips.gd` -> `crew/crew_clips.res`. Hands are solved onto tools and loads by `Ep2ArmIK`.
- Depot: `tools/ep2_blender/build_stockpile_depot.py` -> `stockpile_depot.glb`. The front faces away from the sun, so it is lit by
  lanterns, canvas roof lights and a small bounce fill (`BOUNCE` in `stockpile_site.gd`).

## Checks

- `tests/ep2_stockpile_test.tscn`: a 150 s shift in the real town (order of work, no jumps, hands on loads, nobody inside a man or prop,
  beam levelled, wheel slip, danger, the Reserve).
- Looks: `tools/ep2_shots/stockpile_crew_shot.tscn` (yard alone, any second) and `stockpile_shot.tscn` (in the town).
