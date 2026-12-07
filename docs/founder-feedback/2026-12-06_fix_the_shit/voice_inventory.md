# Episode 2 voice inventory (FIX THE SHIT F2, 2026-12-07)

Source of truth: `assets/town-audio.json` (lines + locked voice per speaker) -> `src/episode2/audio/town_voice_bank.gd`. Gate: `tests/ep2_no_subtitles_test.tscn` (every scripted `WHO: words` line in the auction road, the hall, Logan's Lake and the Day-88 river resolves to a take; `speech()` never draws).

## Why the subtitles kept coming back

1. `Ep2FpsHud.speech()` drew a toast for any line without a take. Now it never draws (dev switch only).
2. `auction_road.gd` `_caption()` passed `false` for **every** line: the claim Clerk, the certificate officer and Lil Blunt on the road were always text, never a voice. Now `_caption()` finds the take by speaker + words (`Ep2Speech.line_id`) and plays it.
3. The hall's `_say()` voiced only the auctioneer; Jack Hammer, the doorman and Lil Blunt were text. Now every speaker plays a take, and the next line waits for the current take to end (the auctioneer's 10-14 s calls used to be cut off every 5.8 s).
4. Logan's dialogue box showed any unvoiced line. Now never (dev switch only). His cargo line had been shortened after it was recorded, which orphaned the take; it is back to the recorded words (`logan_handoff`). The overlook narration box (no speaker) is gone; the objective already says it.

## New takes (12, ElevenLabs, main pack `src/episode2/audio/town_main/`)

| id | speaker (locked voice) | seconds | words |
|---|---|---|---|
| `road_clerk_1` | clerk | 6.21 | Hold up, rider. Claim office business - licenses before the auction. Let's see the paper. |
| `road_lb_papers` | lil_blunt | 5.50 | Mike Dean's four. Signed and hanging on his wall. And this horse is paid for. |
| `road_officer_1` | bald_worker | 7.61 | Papers don't hurry a dead axle. The big ones are already taking numbers at the auction - day-eighty-eight's got everybody moving. |
| `road_clerk_2` | clerk | 5.71 | You're in order. Ride on, and mind the birds past the bend. Something died out there. |
| `road_lb_wait` | lil_blunt | 2.58 | Easy now. Wait here with the others. |
| `road_lb_spook` | lil_blunt | 5.71 | Whoa - easy, easy! It's just birds... and a whole lot of dust. |
| `hall_lb_jack` | lil_blunt | 6.01 | Eye patch, long coat... that's the face on the Sheriff's poster. Jack Hammer. |
| `hall_jack_stare` | jack_hammer | 5.00 | Keep staring, little man. I only came to hear what's shipping out after the sale. |
| `hall_jack_flee` | jack_hammer | 2.18 | Another day, auctioneer. |
| `hall_lb_after` | lil_blunt | 8.11 | The whole pot - Bitcoin AND gold - and they're riding for the rail line. 'What's shipping'... he's after the claim shipment next. |
| `hall_doorman` | rancher | 6.21 | Evening. License? ...Mike Dean's seal - you're good. Take a number inside, they're calling the week's lot. |
| `hall_lb_cue` | lil_blunt | 3.27 | The side door - they've got a wagon waiting out there! |

New locked voice: **jack_hammer** = ElevenLabs premade *Callum - Husky Trickster* (`N2lVS1w4EtoT3dr4eOWO`); he had no voice before. The doorman speaks in the rancher's voice (he wears the rancher's model until his own GLB lands); the certificate officer in the bald worker's (his model).

Cost: 12 lines, about 860 characters on the `ELEVENLABS_API` account.

Logan's voice (`01s40UXbrIC3SwHf5nUh`) is on an account none of this session's keys can reach (401/400): a new Logan line cannot be recorded until that key is in the environment.

## Takes per speaker (whole bank)

| speaker | lines |
|---|---|
| bald_worker | 7 |
| bam | 5 |
| bandit | 3 |
| bartender | 1 |
| bob_girl | 2 |
| boy | 2 |
| braided_girl | 2 |
| clerk | 5 |
| dressmaker | 2 |
| dude | 15 |
| gate_chris | 2 |
| gate_wyatt | 1 |
| grandfather | 5 |
| grandma | 3 |
| grandmother | 2 |
| inferno | 10 |
| jack_hammer | 2 |
| lady | 2 |
| lil_blunt | 27 |
| logan | 11 |
| minister | 15 |
| oldtimer | 7 |
| prisoner | 3 |
| rancher | 9 |
| renegade | 6 |
| rich | 14 |
| sheriff | 20 |
| storekeeper | 2 |
| stranger | 1 |
| utah | 13 |
| youth | 8 |
