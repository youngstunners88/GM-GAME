---
name: ep2-talking-mouths
description: How Episode 2 characters move their mouths while they speak (lip bones cut into the GLBs, mouth tracks baked from the takes, one driver). Use when adding a speaking character, re-recording or adding a line, re-exporting or replacing a speaker's GLB, or on "lip sync", "move their mouths", "mouth does not move", "wrong person is talking", "teeth", "jaw", "viseme". Also when EP2_MOUTHS fails.
---
# Talking mouths

**Standing convention: whoever speaks, moves his mouth. No exceptions and no reminder needed.** A speaking character is finished only when his lips move and
his hands make sense (`ep2-npc-gestures`). The gate fails, not warns, when a room's speaker has no lips, is missing from `Ep2Mouth.CAST`, or has lips that carry no
skin (the Assay giant had all four bones and a still face).

Founder, 2026-12-23: "I want us to have the characters that speak actually move their mouths. Even if the lip syncing is not perfect, that's fine."

The web build cannot analyse sound while it plays, so everything is worked out beforehand:

| Part | File | What it does |
|---|---|---|
| Mouth cutter | `tools/ep2_lips/mouth.py` + `cast.py` | Edits the GLB directly (numpy, no Blender): adds `LipJaw`, `LipTop`, `LipLeft`, `LipRight` under the head, cuts the skin along the lip line, adds a dark inside with teeth. Clips, textures and the body rig are untouched. |
| Mouth tracks | `tools/ep2_lips/tracks.py` -> `src/episode2/audio/ep2_lip_tracks.gd` | Listens to each take and lays the shapes of its words along it. 25 frames a second, two characters a frame. Never edit the output. |
| Driver | `src/episode2/actors/ep2_mouth.gd` | Follows the player that says the line. A silent speaker costs nothing. |
| Gate | `tests/ep2_mouths_test.tscn` | `EP2_MOUTHS: ALL PASS` |
| Pictures and film | `tools/ep2_shots/mouths_shot.tscn` | Close-ups of every speaker, or a film with sound. Commands are in its header. |

## Jobs
- **New or re-recorded line:** put the take and its text in the voice bank, then `python3 tools/ep2_lips/tracks.py`. `--check` lists lines without a track. Until it is run
  such a line, or one recorded again at another length, gets a plain talking motion (`Ep2Mouth.murmur`); the gate prints a `[NOTE]` and still passes, so a new voice never stops a train.
- **New way of playing a line:** call `Ep2Mouth.hear(player)` right after `player.play()`. `AudioManager.play_voice` and `Ep2Speech.play_3d` already do it.
  A 3D player picks the actor it hangs on, else the nearest within 3 m. A 2D voice picks the nearest visible model in `Ep2Mouth.CAST`.
- **New speaking character:**
  1. `python3 tools/ep2_lips/face_view.py out.png the.glb` - read where the mouth is (`gx`, `gy`, tenths of the picture).
  2. `python3 tools/ep2_lips/face_view.py --zoom gx,gy out.png the.glb` - read 3-7 points along the line where the lips meet.
  3. Add the row to `cast.py`, run `python3 tools/ep2_lips/mouth.py the_model`, add the speaker to `Ep2Mouth.CAST`, import, run the gate, look at the close-up.
  - Something held in the lips: `held` = where it starts; it then moves as one stiff piece. Head turned: `turn` (radians). Very wide mouth: `unit` < 1.
- **A speaker's GLB is re-exported or replaced:** its lips are gone and the gate says so. Run `mouth.py the_model` on the new file. The tool refuses a
  file that already has lips. If two branches changed the same GLB, take the other branch's file and run the tool again: seconds, and nothing is lost.

## Traps
- Code that knows a rig by its bone count uses `Ep2Mouth.body_bones(sk)`: the lips add four.
- CI also checks the finished packs from an empty project (`check_stable_pack.gd`, `tools/ep2_lake|ep2_cart|ep2_cabin/check_pack.gd`): no game class exists there, so they carry their own `body_bones`.
- The inside of the mouth is its own mesh, `MouthInside`, drawn only while its owner talks. Code that repaints or counts every mesh of a speaker skips it.
- Some rigs tie the face to the neck (the auction guests). The cutter anchors the skin round the mouth to the head; without that the lips tear apart when he looks round.
- Byte normals need rows on 4-byte marks. `Glb._view` does that; Godot otherwise drops the attribute with `buffer_end > bv->byte_length`.
- In a browser `playing` is right but `get_playback_position()` stays at one tiny value for the whole take (probed in Chromium, Godot 4.3). The mouth keeps
  its own clock and lets a position correct it only when that position moves. Anything else timed to a voice needs the same care.
- The Sheriff in the town is `previous_sheriff/sheriff_walk.glb`; `folk/sheriff_james.glb` is not loaded anywhere and not in the download (`tools/ep2_extras/not_shipped.txt`). Check which model a room loads before
  cutting it. The gate compares the cast list with the rooms' own constants.
- Hammer's riflemen (`river_assets/hammer_rifleman.glb`, not the outlaws) are still figures with no skeleton: a mouth needs a rig first.
- The stable assistant is a cube-headed figure with no face, so he has no mouth. Lil Blunt is the camera while he speaks.
- Track strings start with `~`: a line called `..._secret` beside a long string otherwise reads as a password to the secret scanners. Read them with `Ep2LipTracks.track(id)`.
- Films are video: their mouths are whatever was generated.
- Several rooms are alive at once (the room played, the next one built behind it, the visited ones parked) and each can hold its own copy of the
  same man. A 2D voice goes to the copy in the least nested viewport, a 3D voice only to a man in its own world. When he changes rooms in the middle
  of a line, `Ep2Mouth.pass_on(old, new)` carries it on (`_enter_chamber_chained` does this for every room). A mouth keeps its line when its room is reparented.
- A new room's copy of a man takes over his whole motion: `Ep2Actor.capture_motion()` / `take_motion()`. Gate: `tests/ep2_lift_talk_test.tscn`.
- A mouth that moves can still be invisible: look at it from the player's eye. The web renderer lights an object with eight lamps at most, so another
  lamp may do nothing; `Ep2BullHero.fill_light` lights Inferno in his own shader.


## Every new speaking role
Record the worker ID, exact model, voice-bank speaker and line, player parent and animation library in docs/repository-intelligence/CHARACTER-REGISTRY.md. Check weighted lip bones or supported facial shapes on the shipped mesh. Pass the line key to Ep2Speech.play_3d for streamed takes and verify that only the intended actor responds, including when two workers share a skin. Use the existing dialogue priority gate. Exercise the real player during body clips, pauses, interruption, repetition, exit and handoff. Check neutral reset and listener stillness. Compare rendered silence and speech at playing distance and close up in the target engine. Run ep2_mouths_test and ep2_repair_test. Track activity alone cannot prove visible deformation.

## Every speaking character: the permanent rules (GM-003, 2026-12-29)
1. He is in `Ep2Mouth.CAST` with the model that is really loaded.
2. A line's event names its speaker; a 3D take hangs on him or within 3 m of him.
3. His rig has the four lip bones and skin on them, and body code leaves bones named `Lip*` alone.
4. The mouth follows the player of the take, never a timer beside it. Part of an old take cut to its own file gets a row in `EXCERPTS` (`tracks.py`).
5. When the line ends or is cut, the mouth shuts.
6. Nobody starts while another voice plays (`AudioManager.is_voice_playing()`, `Ep2LbSays.busy()`): he waits, or lets it go.
7. Look at him speaking in the running game before calling it done.
