# Character registry

Who speaks with which model is **`Ep2Mouth.CAST`** in `src/episode2/actors/ep2_mouth.gd` (speaker -> model file names); this page says how to read it.
The check `ep2_mouths_test` fails when a speaker is missing there, has no lip bones, or has a line that does not move them.

| Question | Where |
|---|---|
| Speaker to model | `Ep2Mouth.CAST`; old takes by file name: `Ep2Mouth.OLD_TAKES` |
| A line's words, voice and file | `assets/town-audio.json` -> `src/episode2/audio/town_voice_bank.gd`; older takes in `assets/audio-manifest.json` |
| Lines still to be recorded | `lines_pending_rerecord` in `assets/town-audio.json` |
| A line's mouth movement | `src/episode2/audio/ep2_lip_tracks.gd`, written by `tools/ep2_lips/tracks.py` |
| Models | `src/episode2/extras/people/`, `src/episode2/assets/town/` |

## Rigs
| Rig | Who | Moved by |
|---|---|---|
| Townsfolk (Mixamo bone names, four lip bones) | most of the town, the women, the auction's people | `Ep2TownFolk` clips, `Ep2StrideWalk`, `Ep2TalkArms` |
| The five hotel women | hotel_scarlett, hotel_daisy, hotel_window_garnet, _peacock, _violet | `Ep2LadyMoves`; baked with `tools/ep2_shots/bake_ladies.tscn` |
| Farmer | `src/episode2/extras/road_cart/farmer.glb` | seated clips in `Ep2RoadCart`; on foot `Ep2FarmerGroom` |
| Inferno Bull | `inferno_bull_rigged` | his own scripts, `ep2_bull_*.gd` |
| No face, so no mouth | the stable assistant, Hammer's riflemen | |
