---
name: elevenlabs-town-audio
description: Generate or regenerate Episode 2's recorded town/hotel voice lines and sound effects with ElevenLabs (scripts/generate-town-audio.mjs) without the recurring "Missing ElevenLabs credential binding" / "Cannot find module scripts/generate-town-audio.mjs" failures - find the key without printing it, run from the right worktree, record lines parked in lines_pending_rerecord, swap a premade voice the account lacks. TRIGGER on "generate the town audio", "record the hotel lines", "ElevenLabs", "ELEVENLABS_API_KEY missing", "can't find the elevenlabs node/script", "voice_not_found", "missing_permissions", "lines_pending_rerecord", "town_voice_bank".
argument-hint: "<speaker,speaker,...> | --sfx | --plan"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# ElevenLabs town audio: find the key, run it from the worktree, prove it

Two failures cost a session on 2026-12-15:
1. `node scripts/generate-town-audio.mjs` from `~` -> `Cannot find module '/home/kofibeatz/scripts/...'`. **The script uses paths relative
   to the repo root** (`assets/town-audio.json`, `src/episode2/...`, `work/town-voices/`): always `cd` into the worktree that has the script.
2. `node --env-file=/home/kofibeatz/GM-GAME/.env ...` -> `Missing ElevenLabs credential binding: ELEVENLABS_API_KEY`. That file has no
   ElevenLabs key. On this laptop the key lives in **`/home/kofibeatz/.env`** (`ELEVENLABS_API_KEY`, 51 chars, `sk_`; measured 2026-12-15).

## 1. Find the key (never print a value)
Check, in this order, and report only `path  NAME  len=N  prefix=sk_`:
`~/.env` (canonical on this laptop), `~/GM-GAME/.env` (none as of 2026-12-15), `~/quiet-money/.env`, `~/Work/quiet-money/.env` (empty value),
`~/.hermes/.env` (none).
```bash
for f in ~/.env ~/GM-GAME/.env ~/quiet-money/.env ~/Work/quiet-money/.env ~/.hermes/.env; do [ -f "$f" ] && awk -v F="$f" -F= '/^[[:space:]]*(export[[:space:]]+)?ELEVEN[A-Z0-9_]*=/{n=$1; sub(/^[[:space:]]*(export[[:space:]]+)?/,"",n); v=substr($0,index($0,"=")+1); gsub(/^["'"'"' ]+|["'"'"' ]+$/,"",v); printf "%s  %s  len=%d  prefix=%s\n",F,n,length(v),substr(v,1,3)}' "$f"; done
```
Names `scripts/elevenlabs-client.mjs` actually reads (nothing else): `ELEVENLABS_API_KEY` (or the name in `ELEVENLABS_KEY_BINDING`),
`ELEVENLABS_API_KEY_<n>`, `ELEVENLABS_SPEECH_API_KEY` (voices first), `ELEVENLABS_SFX_API_KEY` (effects first). A key under any other name
is invisible to it: rename it in the env file, or point `ELEVENLABS_KEY_BINDING` at it.

## 2. Run it from the worktree
```bash
cd <worktree containing scripts/generate-town-audio.mjs>
node --env-file=/home/kofibeatz/.env scripts/generate-town-audio.mjs --plan --speakers <a,b>        # counts lines + characters, no API call
node --env-file=/home/kofibeatz/.env scripts/generate-town-audio.mjs --generate --speakers <a,b>    # records (costs characters)
node --env-file=/home/kofibeatz/.env scripts/generate-town-audio.mjs --generate --sfx [--sfx-ids x,y]
```
Script facts:
- Reads `assets/town-audio.json` (`voices.<speaker>.voice_id`, `model_id`, `lines`, `sfx`, optional per-voice/per-line `out_dir`).
- Raw takes go to `work/town-voices/recordings/` (gdignored, never shipped); Ogg goes to the line's `out_dir`, else the voice's, else
  `src/episode2/extras/audio/town` (the STREAMED extras pack). `src/episode2/audio/town_main` = the main web pack.
- Writes `assets/town-audio-generated.json` (receipts: hash, seconds, bytes) and regenerates `src/episode2/audio/town_voice_bank.gd`
  (`Ep2TownVoiceBank`, a line is `ready` only when its receipt hash matches and the Ogg exists). `--plan` also rewrites the bank.
- Already-recorded lines with an unchanged text/voice/model are skipped (cached), so a re-run costs only the new lines.
- Without the `@elevenlabs/elevenlabs-js` SDK installed (the usual case) the fetch client rotates through every key on quota/429 and on
  `voice_not_found` / `missing_permissions` / paid-plan refusals (the voice may live on another account's key). With the SDK only the
  first key is used.

## 3. Lines parked in `lines_pending_rerecord`
`tests/ep2_residuals_1028_test` fails if ANY line in the bank has no recording, so unrecorded lines are parked in
`lines_pending_rerecord` (not in the bank). The game then plays its fallback (the hotel's window women whistle; Episode 2 shows NO
subtitles - a missing take is silent unless the dev caption switch is on, `tests/ep2_no_subtitles_test`). To record them:
1. Move the entries from `lines_pending_rerecord` back into `lines` (keep their `out_dir`), say which ids you moved.
2. `--plan` (character count = cost), then `--generate --speakers ...`.
3. Any line that failed: move it back to `lines_pending_rerecord` before committing, or the residuals gate fails.

## 4. A voice the account cannot use
**Measured 2026-12-15: both keys on this laptop (`~/.env`, and the separate account in `~/quiet-money/.env`) are FREE plans.** A free
plan refuses library voices through the API (`402 payment_required / paid_plan_required: Free users cannot use library voices`) - that
includes the "professional" voices AND the "generated" ones that were added from the library (Grandma Margaret, Emma, Sports
cheerleader all failed). **Only `category: premade` voices record.** Voices that exist only on the founder's paid account (Rich
`LNV6ahDtkAOqwn1X3R7a`, the town grandmother `q1Hhtkt94vkD6q7p50hW`) cannot be recorded here: park those lines in
`lines_pending_rerecord` with a note, never swap a recurring character's voice for one new line (a new hotel-only speaker such as
`hotel_receptionist` is fine). The second account's key goes in as `ELEVENLABS_API_KEY_2` from a subshell, never echoed:
`( export ELEVENLABS_API_KEY_2=$(awk -F= '/^ELEVENLABS_API_KEY=/{print substr($0,index($0,"=")+1); exit}' ~/quiet-money/.env); node --env-file=/home/kofibeatz/.env scripts/generate-town-audio.mjs --generate --speakers ... )`
- it spends that account's characters, so say so first.

On `voice_not_found` / `missing_permissions` / `paid_plan_required` for every key: list the account's voices
(`curl -s -H "xi-api-key: $ELEVENLABS_API_KEY" https://api.elevenlabs.io/v1/voices` from a shell that sourced the env file - pipe through
`jq '.voices[] | {voice_id,name,category,labels}'`, never echo the key), pick the closest PREMADE (gender, age, accent, tone; avoid one a child character already uses), update that speaker's
`voice_id`, `name`, `source` in `assets/town-audio.json`, and re-run `--generate --speakers <that speaker>` only.

## 5. Size: per-line `encode`
A line may carry `"encode": {"rate": 16000, "q": 1}` (generate-town-audio.mjs, 2026-12-15): the Grand Hotel's 24 lines went from 543 KB
(24 kHz / q2 house encoding) to 398 KB that way to fit the main pack. To re-encode without spending characters, delete the Ogg files and
re-run `--generate`: a cached raw take with a matching source hash is re-encoded from `work/town-voices/recordings/`.

## 6. Prove it
- Every id you recorded: the Ogg exists in its out dir, the receipt lists it, `grep -c '"ready": true'` rose by that many in the bank.
- Duration sanity: `ffprobe` seconds roughly match the text (0.3-0.5 s per word); a 0.2 s file is a failed take.
- Pack budget: extras ~150 KB free after the Grand Hotel parlour (2026-12-15), main ~0.5 MB - put new voices in `town_main` only if
  `scripts/pack-gate-fresh.sh` still passes; extras via `tools/ep2_extras/pack_extras.gd` (gate 199,229,440 B).
- Gates: `tests/ep2_town_audio_test`, `tests/ep2_residuals_1028_test`, the feature's own test, `tests/ep2_no_subtitles_test`.
- Listen to at least one take (play the Ogg) - generation is nondeterministic; say plainly if you could not listen.

## Safety
Never print, log or commit a key or an `.env`. `scripts/elevenlabs-client.mjs` and the raw `work/` takes never enter the game export -
only the processed Ogg files ship. Credits are money: show the character count from `--plan` before a big `--generate`.
