# Episode 2: Jack Hammer speaks in his heist film voice

For Claude Code, run at the root of `youngstunners88/GM-GAME`, on branch `claude/hammer-heist-voice-20270102`.
Written 2027-01-02 against master `8950e2b8`. The branch already carries the voice change; this prompt finishes the job.

## 0. What the founder asked for

> We created a new id that's high-pitched for him in the video!!! ... update the repo and then give me a proper md file for claude code
> to update the game where he speaks so it can find the files effortlessly.

His Google Doc "Jack Hammer update" (2026-12-19) says: "This is his voice ID: gCCK7gpCkwm56BtDUQpm". That is the higher-pitched voice
of the 45-second heist film. The game still plays Jack Hammer in the old voice, ElevenLabs premade Callum - Husky Trickster
(`N2lVS1w4EtoT3dr4eOWO`). Your job: re-record every line Jack Hammer speaks in `gCCK7gpCkwm56BtDUQpm`, with the words unchanged, and ship it.

Running this prompt is the founder's go-ahead to record exactly the four lines in section 2 (174 characters). Record nothing else.

## 1. Start

1. `git fetch origin && git checkout claude/hammer-heist-voice-20270102 && git merge origin/master` (keep both sides on any conflict).
2. `python3 scripts/ship.py go`, then `python3 scripts/ship.py job "Re-record Jack Hammer's four lines in the founder's heist film voice gCCK7gpCkwm56BtDUQpm; words unchanged; lip tracks; gates; ready."`
3. **Do not search the repo.** Sections 2 and 3 list every file and line range. Open only those ranges. No skill beyond
   `ep2-jack-hammer-dialogue` (already updated on this branch) is needed.

## 2. Every line Jack Hammer speaks (all four)

| Line id | Words (do not change) | Row in `assets/town-audio.json` | Recorded take | Receipt row in `assets/town-audio-generated.json` | Bank row in `src/episode2/audio/town_voice_bank.gd` | Lip track in `src/episode2/audio/ep2_lip_tracks.gd` |
|---|---|---|---|---|---|---|
| `hall_jack_stare` | Keep staring, little man. I only came to hear what's shipping out after the sale. | 1759-1764 | `src/episode2/audio/town_main/hall_jack_stare.ogg` (30,109 B, main pack) | 2929-2939 | 2173-2180 | 206 |
| `hall_jack_flee` | Another day, auctioneer. | 1765-1770 | `src/episode2/audio/town_main/hall_jack_flee.ogg` (13,461 B, main pack) | 2941-2951 | 2181-2188 | 207 |
| `auction_heist_ride` | Ride! | 2793-2797 | `src/episode2/extras/audio/town/auction_heist_ride.ogg` (8,996 B, extras pack) | 7511-7521 | 3053-3060 | 314 |
| `auction_coat_jack` | That's Renegade's coat! Gold won't save you forever, little man! | 2813-2817 | `src/episode2/extras/audio/town/auction_coat_jack.ogg` (26,268 B, extras pack) | 7895-7905 | 3085-3092 | 317 |

Line numbers are from `8950e2b8`; after the merge in step 1 they may move a few lines. Find the id on or near that line.

Voice slot: `assets/town-audio.json` lines 143-147, `"jack_hammer"`. On this branch it already reads `"voice_id": "gCCK7gpCkwm56BtDUQpm"`
with a source note citing the Doc. Model: the file's top-level `"model_id": "eleven_v4"` (line 3); the slot has no `voice_settings`, so the
house settings apply (stability 0.55, similarity 0.8). Keep it that way unless a take is clearly broken. Add no `encode.pitch`: the voice is
already the pitch the founder wants.

The `jh_*` lines in `src/episode2/story/ep2_jack_hammer.gd` are the Sheriff, accomplice, stable hand and bandits. Jack Hammer speaks none
of them. Leave them alone.

## 3. Where the game plays him (read-only for this job)

Nothing here changes. The game finds a take by speaker and exact words, so new takes play in every spot below without a code change.

| Where | File and lines | What it does |
|---|---|---|
| Speaker name to voice slot | `src/episode2/audio/ep2_speech.gd` 9-12 (`SPEAKERS`, `"JACK HAMMER": "jack_hammer"`), 15-20 (`line_id`) | `"JACK HAMMER: words"` -> `Ep2TownVoiceBank.id_for("jack_hammer", words)` |
| His mouth | `src/episode2/actors/ep2_mouth.gd` 18 (`"jack_hammer": ["jack_hammer"]`), 94 (`hear_line`) | moves `jack_hammer.glb`'s lips from the lip track |
| The hall, the stare | `src/episode2/chamber/ep2_auction_house.gd` 73-77 (`JACK_LINES`), 1518-1538 (the talk loop) | plays `hall_jack_stare` |
| The hall, the escape | `src/episode2/chamber/ep2_auction_house.gd` 89 (`FLEE_LINE`), 1067, 1445, 1536 (`_say(FLEE_LINE, ...)`), 1095 (`_say`) | plays `hall_jack_flee` |
| The heist film's end, boarding | `src/episode2/chamber/auction_hall/heist.gd` 81 (`BOARD_LINE`), 587 | plays `auction_heist_ride` |
| After the heist, the palace leaves | `src/episode2/chamber/ep2_heist_aftermath.gd` 26 (`RIDE_LINE`), 277; `ep2_heist_getaway.gd` 50 (`LEAD_DELAY` 2.6 s after "Ride!") | plays `auction_heist_ride` |
| The ride to the train, the coat | `src/episode2/chamber/ep2_coat_talk.gd` 6 (`JACK_LINE`), 9-10 (`JACK_FROM` 58 m, `JACK_TO` 18 m), 30-33, 45-48 | plays `auction_coat_jack` at a gallop |
| Lip-shot tool | `tools/ep2_shots/mouths_shot.gd` 9 (`jack_hammer:hall_jack_stare`) | capture for the mouths check |
| Lip geometry | `tools/ep2_lips/cast.py` 18 | where his lip line sits on his face; unchanged |

If a new take is longer than the old one, check that it still fits: `auction_coat_jack` must finish before `JACK_TO` at a gallop
(old take 4.7 s), and `auction_heist_ride` before the palace leaves (`LEAD_DELAY` 2.6 s; old take 1.23 s). Report the old and new seconds.

## 4. Record

1. **Which account can speak the voice.** The keys differ by account, and the free-plan keys in `~/.env` refuse library and
   library-sourced voices (see the `hotel_belle` and `gate_chris` notes in `assets/town-audio.json`). Before any paid call, ask each key
   read-only, with no cost: `GET https://api.elevenlabs.io/v1/voices/gCCK7gpCkwm56BtDUQpm`. Never print a key. Use the key whose account
   answers 200 by setting `ELEVENLABS_SPEECH_API_KEY` (or `ELEVENLABS_KEY_BINDING`) for the run; `scripts/elevenlabs-client.mjs` lines 1-25
   say how keys are picked. If no key can read it, stop and report which accounts you tried: do not record in another voice.
2. **Plan:** `node scripts/generate-town-audio.mjs --plan --speakers jack_hammer` must print `{"lines":4,"characters":174,...}`.
   Report that count before recording: about 174 credits at one credit a character (the model's own rate decides the exact figure).
   The repo's CLAUDE.md has no rule that paid generation waits for a yes; the founder's request above is the go-ahead for these four lines.
   Note: this command also rewrites `town_voice_bank.gd`, and until the takes exist it marks his four lines not ready (silent and
   uncaptioned). That is expected on this branch and is why it must not ship before step 3.
3. **Record:** `node scripts/generate-town-audio.mjs --generate --speakers jack_hammer`. Only his four lines have a changed source hash, so
   only they are recorded; every other speaker is skipped. At most one retake per line for a clipped or garbled take; more, stop and report.
4. **Lip tracks:** `python3 tools/ep2_lips/tracks.py`, then `python3 tools/ep2_lips/tracks.py --check`. `git diff src/episode2/audio/ep2_lip_tracks.gd`
   must change only the four rows in section 2; restore any other row that changed.
5. **Look at the diff.** Expected to change: the four `.ogg` files, their four receipts (voice_id now `gCCK7gpCkwm56BtDUQpm`), their four
   bank rows (`ready: true`, new seconds), four lip rows. Nothing else. Check that no receipt left for `speaker: jack_hammer` still says
   `N2lVS1w4EtoT3dr4eOWO`.

## 5. Gates

Run each once:
- `godot --headless res://tests/ep2_town_audio_test.tscn` (every ready take packaged and timed)
- `godot --headless res://tests/ep2_no_subtitles_test.tscn` (check "Jack Hammer speaks in his own locked voice")
- `godot --headless res://tests/ep2_mouths_test.tscn`
- `godot --headless res://tests/ep2_auction_new_people_test.tscn` (its `PREMADE_IDS` list is for the crowd chatter slots; leave it as it is)
- `godot --headless res://tests/ep2_residuals_1028_test.tscn`: no line is added, so the count pinned in `.github/workflows/export-game.yml`
  (about line 1021, `EP2_RESIDUALS_1028: 618 checks`) should not move. If it does, find out why before changing the number.
- The space rule: report the room left in `index.pck` and `ep2_extras.pck` (two takes sit in the main pack, two in the extras pack).
- Then the full gates as the repo runs them (`bash scripts/ship-check.sh`).

## 6. Ship

`STATUS.md` top entry (founder's words, short; "Not checked: by ear" unless you listened), commit, push, `python3 scripts/ship.py ready`.
Say "live" only after the itch deploy proof. Log the work in the vault (`GM Game/Work Log/<date>.md`) when on the laptop.

## 7. Leave alone, and tell the founder

- `assets/audio-manifest.json` line 3 and `.claude/skills/game-secret-realm-forge/SKILL.md` line 75 use `N2lVS1w4EtoT3dr4eOWO` for the
  Episode 1 announcer. That is a different character: keep it.
- `docs/founder-feedback/2026-12-06_fix_the_shit/voice_inventory.md` line 29 is a dated record of the old choice; leave history as it is.
- The heist film's own sound (`film/ep2_heist_film.ogv`, `.mp4`) is baked into the film and is not part of this job.
- **Worth asking him, not doing:** his Doc also says Jack Hammer "doesn't have one eye anymore so the auctioneer or anyone shouldn't
  recognize that", yet two lines still do: Lil Blunt's "Eye patch, long coat... that's the face on the Sheriff's poster" (the first line of
  `JACK_LINES`, `ep2_auction_house.gd` 74) and Renegade's "the one-eyed gent's running!" (`PRESSURE_LINE`, line 90). Changing words means new
  recordings in other voices, so list it in your report for his decision.
