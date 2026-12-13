# Wave C: the Logan scene (H4 + H5)

Founder, 2026-12-12: "Theres a glitch when unmounting the horse and talking with Logan. Why isnt Lil Blunt saying anything to Logan. The
ideas around Liquidity providing should be inferred with the conversation."

(H7 and H12, also Wave C, are written up at the end of `WAVE_B.md`.)

## H4: the glitch when he gets off the horse and Logan talks

**How it was found:** filmed through the real session at the itch embed size, frame by frame with a per-frame log (eye position and
step, eye height, horse position/state/clip, Logan's position and turn, beat, line): `tools/ep2_shots/fts3_capture.gd` modes `h4`
(the first arrival: the trail's last 25 m in the saddle, the slide-off on the move, the lake taking over, the walk up to Logan) and `h4m`
(riding up to Logan at the lake, he starts talking, [E] to get down). Three faults, all on the screen at that moment:

1. **The horse walked through him.** Ridden in, he slides off on the move and the lake sets the horse down 1.3 m beside him, then walks
   it to the water. It walked straight there, across his path from behind: its muzzle passed **0.24 m** from his eye in the first second at
   the lake (a horse's head filling the right of the screen, then sliding through the camera). Nothing in `_walk_horse_to` knew he was
   there.
2. **[E] at the lake teleported him.** `_dismount()` set his position 1.2 m to the side in ONE frame, while the eye was still at saddle
   height (it came down over the next 0.3 s): a sideways camera jump, then a drop.
3. **Logan was not solid.** The bank's collision knows the path, the dock, the cabin and the signs, never Logan. Ridden up to him (he
   starts talking within 6.5 m) the horse's head and neck went into him (muzzle **0.57 m** from his centre, rider 0.70 m); on foot he
   could walk to 0.70 m and the slide-off could land in him.

**Fix (`src/episode2/chamber/logans_lake.gd`):**
- The horse goes round a man (`_walk_horse_to(..., mind_him)`, used for its walk to the water): its line bends away from him when its
  muzzle comes within 2.2 m, and with its head at him (under 1.1 m, he in front) it stands and turns until it can pass.
- He slides off as one motion (`_tick_dismount`, 0.6 s): the side step and the eye's drop from saddle height eased together; movement
  waits the 0.6 s out and nobody can mount back up halfway.
- Logan is solid (`_keep_off_logan`, applied to every move): a man on foot stops 0.8 m from him, a rider keeps the horse's length
  (2.4 m) off him, sliding round him.
- Unchanged: Logan still starts talking by himself when he comes within 6.5 m (also in the saddle), mounting stays refused while he
  talks, the trail's own slide-off on the move, where the horse drinks.

**After (same scripted runs, `tests/ep2_logan_scene_test`):** the muzzle never comes closer than 1.74 m to his eye; [E] moves him
1.20 m over 18 frames, never more than 0.10 m in a frame, the eye only going down; on foot he stops 0.80 m from Logan, ridden 2.40 m,
the horse's muzzle at least 0.9 m off him; Logan's talk carries on through the dismount (no restart, no skipped line).

**Gate:** `tests/ep2_logan_scene_test` (27 checks, H4 + H5, pinned in `export-game.yml`). Mutations, each put back alone:
horse ignores him -> 1 FAIL (0.24 m); Logan not solid -> 3 FAIL; one-frame dismount -> 1 FAIL (1.200 m in a frame); the old three
lines -> 5 FAIL.

**Boards:** `docs/captures/fix-the-shit-3/h4/h4_shore_horse_before_after.jpg` (the horse's muzzle through the camera vs going round him) and
`h4_dismount_by_logan_before_after.jpg` (riding into Logan, the camera inside him, the one-frame jump vs a horse length off and the
slide-off), with the per-frame logs `h4a_log_*.tsv`, `h4m_log_*.tsv` (same scripted runs, old code swapped in for "before").

**Not done / seen on the way:** the capture harness has the session's `_process` off, so the trail's preview of the lake (drawn by
`drive_previews`) was missing in the first "before" film (the trail's last metres looked like bare ground). The `h4` mode now calls it as
the session does; the gate does not depend on it.

## H5: Lil Blunt talks to Logan, and the liquidity idea comes out of the talk

**Was:** `LINES` = three Logan-only lines that opened with a definition ("This lake is a liquidity pool: providers like me ...").
Lil Blunt said nothing.

**Now:** ten voiced lines, taking turns (Lil Blunt five, Logan five). Lil Blunt opens, asks ("Who fills it?", "What's in it for you?") and
reacts in his easy voice ("Whoa.", "Nice."); Logan answers in his own terms: folks trade across the water all day and it only works
because it's deep; fellas like him pour their own coins in and leave them so whoever rides up has something to trade against; a little
fee off every trade that crosses it; a big trade in a puddle makes a wave, in a deep still lake it barely ripples. Lil Blunt works out
the rule himself ("So the one rule is... never empty the lake."), and only Logan's last line names it: "That's all liquidity is, kid."
It ends on the staging marker, so the scene goes on as before.

**Voices:** recorded with ElevenLabs in the locked voices (Logan `01s40UXbrIC3SwHf5nUh`, Lil Blunt `HMGfKwZCRujgXyRDUW0b`) through
`scripts/generate-town-audio.mjs` (`assets/town-audio.json` ids `logan_talk_01..10`). They ship in the streamed extras pack
(`src/episode2/extras/audio/town/`), with Logan's own model: the talk cannot start before Logan has streamed in, so the takes are always
there when it does. (First tried in the main pack beside his other lines: CI 49072021409 showed `index.pck` over its 190 MiB gate by the
new 288 KB; the extras pack had ~488 KB free and now ~200 KB.) The old takes `logan_lp_1..3` (116 KB, main pack) are removed, so the
main pack is smaller than before. No subtitle box for any of them (F2); the voice duck is the same `AudioManager.play_voice` path as before.

**Gate:** the H5 half of `tests/ep2_logan_scene_test`: 6-10 exchanges taking turns, at least four lines his, "liquidity" once and only
in Logan's last line, the idea before it (deep, still, pour, coins, fee, every trade, never empty the lake), every line a recorded take
in the speaker's own voice, the whole talk heard in order through the real session, no box, then the staging beat.
`ep2_logans_lake_test` (its talk budget follows the takes) and `ep2_no_subtitles_test` pass unchanged.

**Board:** `docs/captures/fix-the-shit-3/h5/h5_conversation_board.jpg` (a frame from his eye as each line starts; the words under the frames
are for the board only) and `h5_lines_heard.txt` (the ten lines as the real session played them: each `voiced=true box=false`).
