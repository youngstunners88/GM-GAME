# Stockpile speaking workers
Evidence for image 3 combines the shed and weighing apparatus, the glasses and cap, the carrier's moustache and leather cap, GLB face renders and the CREW placements in stockpile_workers.gd. No audio was attached, so the exact line at capture is unknown.

| Role / bank ID | Active rig | Representative take |
|---|---|---|
| weighmaster / yard_weighmaster | src/episode2/extras/stockpile/crew/crew_weighmaster.glb | yard_row_scale_0_1 |
| carrier / yard_carrier | src/episode2/extras/stockpile/crew/crew_carrier.glb | yard_call_bring_0 |

Both use Skeleton3D with weighted LipJaw, LipTop, LipLeft and LipRight, mouth interior, manually advanced crew clips and arm solvers. The stacker shares the carrier model. Use the owning worker's AudioStreamPlayer3D, never a model name alone. yard_voice.gd uses SFX, unit size 9 m and range 24 m for ordinary TALK, with separate hearing and story gates. Ep2Mouth samples the recorded 25 Hz opening and shape tracks, with synthetic fallback for missing or mismatched takes. This is approximate articulation. Check the [voice route](SYSTEM-MAP.md) on pause, interruption, repetition and return to work.
