---
name: ep2-reserve-hotel
description: Turn the RESERVE building next to AUCTIONS into a walk-in hotel (founder 2026-12-14, J4) - lively women at the upper windows who whistle, call and flirt with Lil Blunt, an open front door with a doorman, a receptionist at a desk, a staircase he can climb, and a room at 2 BTC a night from his crypto purse. Use for the hotel facade, its people, interior, the room purchase. TRIGGER on "hotel", "RESERVE", "women at the windows", "doorman", "receptionist", "2 BTC per night".
argument-hint: "facade | people | interior | room"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# The RESERVE becomes a hotel

His words (verbatim in `docs/founder-feedback/2026-12-14_fix_the_shit_4/FIX_THE_SHIT_4.md`, J4) and his image
`images/j04_reserve_to_hotel.png` (he circled the RESERVE sign and the three upper windows). It is in the auction town (the
building beside AUCTIONS), built in `tools/ep2_blender/build_town_kit.py` (grep `RESERVE`) and placed by the auction-grounds
layout. Find the exact building first; measure its door and window openings before adding anything.

## Tone (keep it inside the game's rules)
A Western saloon-hotel: the women are lively, glamorous, confident period showgirls in 1880s dress (corsets, ruffles, feathers,
fans): they lean out, wave, whistle, call to him, blow kisses, laugh. Flirty and wild in attitude, never explicit: no nudity, no
sexual acts, no lines that describe sex. Lines are short, playful, and about him ("Hey there, green stuff!", "Two BTC, sugar -
worth every satoshi"). Lil Blunt stays chill: he can tip his hat. Voice via `ep2-voice-barks` (synth or founder takes); speech
plays without subtitles per `ep2-speech-no-subtitles`.

## Build list
1. **Sign**: RESERVE -> HOTEL (same board style; keep AUCTIONS untouched). Before/after capture.
2. **Upper windows**: 3 women (the 3 circled windows), each with an idle loop (lean on the sill, wave, fan), a "notice him"
   reaction when he is within ~25 m and looking at the building, whistles/calls with a cooldown (no spam), heads track him. Cast
   from the supplied townsfolk pipeline (`ep2-town-cast`, `ep2-tripo-folk-to-game`, Mixamo idle/wave clips via
   `ep2-mixamo-pipeline`). Windows open (sash up), interior lit behind them.
3. **Front door open** (real opening, walk-in, `ep2-walkin-shops` pattern) with a **doorman** beside it (greets, holds the door,
   tips his hat).
4. **Lobby**: a **receptionist** behind a desk with a bell and a key board; furniture via `ep2-town-cad-furniture`.
5. **Staircase to the upper floor** he can climb (collision, step height he can walk), an upper corridor with room doors.
6. **The room**: the receptionist offers a room at **2 BTC per night** from `GameManager.purse_*` (`ep2-crypto-purse`). Turning it
   down is free and always possible. Default (Q-J4): paying sleeps the night (fade is NOT allowed to stall: use a short in-place
   dim + a time-of-day step if the town has one, else just the heal) and gives a save + full heal. Not enough BTC: she says so,
   nothing breaks. The room door opens only after paying.
7. Common sense (`ep2-world-common-sense`): people do not walk through the desk or each other, the door does not clip the doorman.

## The receptionist and the doorman (2026-12-23)
- Receptionist: `hotel_receptionist.glb`, her own Meshy 7 model (silver pompadour, gold spectacles, burgundy velvet, lace collar), used
  nowhere else. Voice Alese Johnston (old, American). Gestures go through `_keep_gestures_in_window`: the town's Greet clip leans the whole
  body and would put her through the desk. She turns, tracks him, and waits for the doorman to finish before she speaks.
- Rebuild: concept front + back, then `muapi_3d.py run meshy-v7-multi-image-to-3d`, then
  `GOWN=1 ARM_TAIL=1 WSMOOTH=14 blender ... rig_onto_town_skeleton.py -- townswoman_lady.glb mesh.glb 1.68 out.glb dbg 0.15`, then
  `GLTFPACK_SIMPLIFY_ERROR=0.01 gltfpack_safe.sh out.glb game.glb 0.35`, then `glb_double_sided.py`. Without WSMOOTH the sleeves tear into
  spikes when the arms come down, and `hotel_women_rig_check.py` does not see it: look at the Idle and Talk renders.
- Doorman: welcomes on the porch (`DOOR_GREET_R`), sends off as he walks out, two lines each, once a visit; a new visit starts after
  `DOOR_FORGET_R`. The window women stay quiet while Lil Blunt is under the porch roof.
- Captures: `grand_hotel_shot.tscn -- desk out=<dir>`. Gate: `_house_voices` in `tests/ep2_grand_hotel_test.gd`.

## The woman he chooses (2026-12-26)
- `ep2_hotel_guest.gd`, one per window woman: TAKE (turns to him, open palm, the coin travels from his hand to hers, into her blouse), WALK
  to Room 2, SEATED on the bed until the night is slept, then back to her window. Three invited: the nearest takes the coin, the others follow.
- She gives way to Lil Blunt and to women who set off before her, never to one who is seated (they waited for each other forever).
- A hand's place is read from a node on the hand bone (`PalmMark`): bone poses read in script do not include the gesture.
- Lines: each woman has a pool; `_fresh(pool)` moves on every visit and is saved with the run (`Ep2ArmoryState.hotel_heard`).
- The receptionist's lips are cut (`tools/ep2_lips/cast.py`): run `mouth.py hotel_receptionist` again after replacing her model.

## The night (2026-12-27)
- Seats: hip joints 0.06-0.17 m over `QUILT_TOP`; `bed_cloth.gdshader` keeps skirts out of the mattress while she sits. A new bed or seat
  changes `BED_SCALE`, `QUILT_TOP`, `MATTRESS_*` and `SEATS` together.
- She pats the bed (`Ep2SeatPose.install_pat`) once all the invited sit, or 25 s after the first. He comes to the bed: `Ep2HotelNight` runs
  7.2 s on the town's step (black, yell, springs, light) and always ends. With nobody invited the sleep is still instant, no fade.
- The parlour visit (0.5 BTC) is a short moment in the same blackout: no heal, no talk of sleep or morning, his own line
  (`hotel_lb_alive`). Then Scarlett and Daisy both wash at the bathhouse and come back.
- Room 2: the women he chose wash in the morning before going back to their windows; all three gets `hotel_lb_all_three`.
  Their hair is loose (`Ep2MessyHair`, on the Head bone) from morning until washed.
- `Ep2BathTrip` walks parties of several: own way out and back, own spot (`Ep2ShopFit.WASH_SPOTS`), one behind the other,
  one party on the road at a time. A walk in progress is not saved.
- Room 1's leaf (`door_a`) always hangs in the doorway, open into the parlour off the right jamb; the same node shuts.
- Tone stays as above: what happens is dark and sound, nothing is shown.

## Proof
Captures from the street (his angle), the door, the lobby, the stairs, the room; a gate that walks in, climbs, pays (with and
without 2 BTC), and asserts purse arithmetic and that nothing is forced on him.

## How the women stand and walk (2026-12-29)
`Ep2LadyMoves` holds each woman's manner (`WAYS`): stand, shift, talk, greet, beckon, kiss, step round, walk. The game loads baked clips
(`extras/people/clips/lady_moves_<way>.res`), so after any change to it, to `Ep2StrideWalk` or to a model run `tools/ep2_shots/bake_ladies.tscn`, then look at
`ladies_motion_sheet.tscn`. Never give them a man's clip. Gate: `tests/ep2_lady_moves_test`.
