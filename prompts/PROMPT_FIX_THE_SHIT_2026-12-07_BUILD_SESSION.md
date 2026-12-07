# BUILD SESSION: FIX THE SHIT 1, items F1-F13 (handoff written 2026-12-07)

You are continuing Episode 2 of Lil Blunt Adventure (Godot 4.3, first-person shooter). The founder played the live
build end to end on 2026-12-06 and sent fourteen complaints. **F14 is done and live. F1-F13 are untouched.** Your job
is to build F1-F13 to the point where he can play through and not find them again.

He is angry because most of these were already "fixed and LIVE" in New Fixes A/B/C and he still sees them. **A repeat
that comes back a third time is the worst outcome of this session.** Proof from the player's eye on the real play path
is the bar. A passing gate on its own is not.

---

## 1. Read first, in this order (and nothing else yet)

1. `CLAUDE.md`, then `.claude/context-manifests/default.md` and `shooter.md`.
2. Skill **`ep2-fix-the-shit-1206`**: the router. It holds the state table, the owning skill per item, the repeat
   method and "done means". Keep its table current: it is how the next session knows where you stopped.
3. The founder's own words: `docs/founder-feedback/2026-12-06_fix_the_shit/FIX_THE_SHIT_1.md`. Open **all six images**
   in `.../images/` and look at them yourself.
4. The detailed brief: `prompts/PROMPT_FIX_THE_SHIT_2026-12-06.md`. It has, per item, the files, the line numbers and
   the root causes already found. Read one item's section only when you start that item.
5. Skill **`ep2-ship-gate-traps`** before your first ship. It will save you an hour (Godot bootstrap, `.import` churn,
   the `cargo-hill` gate that only fails on this container, gates that pin old behaviour).

Skills you will use repeatedly: `ep2-world-common-sense` (the founder's COMMON-SENSE RULE), `see-it-yourself`,
`ep2-reference-match-loop`, `ship-visual-proof`, `ep2-spatial-fit-proof`, `ep2-bone-jitter-probe`,
`ep2-ui-glyph-coverage`, `checkpoint-rollback` (any combat room), `ep2-streamed-extras-web` (any new bytes),
`always-ship-live` (end of every item).

## 2. First ten minutes

1. `git fetch origin master && git merge origin/master` into your branch. Confirm the head of master contains
   `b5110b38 STATUS: F14 kill-line variety LIVE`. If someone else has shipped F-items since, update the router table
   from their STATUS entries before you start; never redo their work.
2. Bootstrap Godot into `.godot-cache/` and start a `--headless --import` **in the background** (`ep2-ship-gate-traps`
   §1). It takes about 10 minutes; read while it runs.
3. **Send the founder ONE message** with the three questions below, then start F1 without waiting:
   - **F9:** the auction road cuts through a mountain. Keep the mountain and build a **tunnel**, or **re-route** the
     road round it? Send a top-down picture of the road over the landform, with your recommendation.
   - **F11:** the heist film. Re-shoot it with a shot list (beats, length, cost estimate: it is a paid Seedance call),
     or drop the film and do the theft **in-engine** in the hall the player is standing in? Recommend in-engine.
   - **F13:** the gate guards' golden Thompsons: **port arms** (muzzle up across the chest, as Inferno's Winchester in
     B1) or **low ready**?

   Ask the founder only these. Everything else he expects you to decide with common sense.

## 3. Order of work

Cheap, certain and visible on every screen first. One branch per item or small group, named
`claude/fix-the-shit-f<N>-<slug>`, shipped to master as soon as it is verified. Do not hold work back for one big merge.

| Step | Items | Why this order |
|---|---|---|
| 1 | **F1** tofu "numbers" | Root cause confirmed and measured (see `ep2-ui-glyph-coverage`): an hour of work, seen on every screen. |
| 2 | **F2** no subtitles; the Clerk speaks | Asked three times. Needs new voice takes; do the inventory first and batch the recording. |
| 3 | **F7** horse reverses to be mounted, **F6** patched horse drinks | Root cause of F7 found (`logans_lake.gd` `_mount()`); F6 shares the horse locomotion. One branch. |
| 4 | **F4** spastic Rich in the armory | Build the `ep2-bone-jitter-probe` gate here; F10 reuses it. |
| 5 | **F3** the miners | Voice duck reach (measured numbers in the brief), two-hand grips, dug ground. |
| 6 | **F8** the road to the ridge | Asked "many times". Find image4's exact spot first. Build the road-albedo gate F9 reuses. |
| 7 | **F10** Day-88 dock, the GM flag, Sharps range | Reuses F4's jitter gate and F2's voicing. |
| 8 | **F5** the Stockpile depot, **F12** auction signage | Both are "match the world's materials"; one look-dev pass and one `ship-visual-proof`. |
| 9 | **F13** Tommy-gun grips | Needs the founder's answer; reuses the spatial-fit hand gate from F3. |
| 10 | **F9** auction road, **F11** the hall | The biggest; both need his answers. Leave enough session for them. |

If the session runs short, stop at an item boundary, ship what is verified, and leave the router table and the vault
log saying exactly where you are.

## 4. How to do each item (the repeat method)

For every item marked as a repeat in the router:
1. **Reproduce** on the real play path (walk in, press the real key), not a warp that skips setup. A capture or a probe
   number.
2. **Trace** why the last fix did not hold: `git log -S`, `git log -L`, and the STATUS entry that called it LIVE.
3. **Fix the cause.** For "spastic", that is the second system writing the bone. For subtitles, it is the text fallback.
   For tofu, it is the font's coverage.
4. **Gate** that exact regression and **mutation-check** it: revert your fix locally, watch the gate fail, restore.
5. Re-run the reproduction and see the problem gone. Write one vault line: "what the last fix missed".

Before changing a behaviour, `grep -rn` the tests for the old id or string. Existing gates that pin the old behaviour
must be updated to assert the new intent, never deleted (two gates broke this way on F14).

## 5. Hard rules for this pack

- **No subtitles, anywhere a character speaks.** A line without a recorded take is a test failure, not a caption.
  Objectives and `[E]` prompts are UI and stay. If unsure whether he counts the gold objective banner as a subtitle,
  that can be a fourth question, but only if you are truly unsure.
- **Voices:** each speaker keeps their locked voice (`ep2-voice-id-lock`). The ElevenLabs voices are split across two
  keys (`ELEVENLABS_API` owns Lil Blunt's `HMGfKwZCRujgXyRDUW0b`); find which key owns a voice before generating.
  ElevenLabs lines are pre-approved and cheap; log the cost. `scripts/generate_audio.py` also generates other missing
  ids: check `git status` afterwards and delete what is not yours.
- **Paid calls need his yes first:** Seedance film, Tripo/Meshy, Runpod.
- **Pack budget:** the streamed extras gate is 199,229,440 B (`tools/ep2_forge/pck_report.py`). Reuse kits and trim
  sheets; no new 2K textures.
- **Founder-locked files:** the title screen (`scripts/front-page-lock.sh list`). Do not touch them.
- **Lil Blunt's character:** chill, friendly, never cruel. Enemies are never weed-themed.
- **Parallel sessions:** only master is live; on any conflict keep both sessions' features
  (`parallel-session-build`).

## 6. Shipping each item

`always-ship-live`, with the traps in `ep2-ship-gate-traps`:
- commit; push the item branch; open a **draft PR**; `scripts/ship-to-master.sh`;
- if the only local failure is `cargo-hill` frame time and the PR's CI `export` is green on your exact head, ship with
  `--gates` as that skill shows; anything else that fails is yours to fix;
- wait for **master's** export run by run id: "Deploy to itch.io via butler" success and the log line
  `Pushed to https://youngstunners88.itch.io/smokerealm`;
- only then write **LIVE in BUILD `<date>-<sha7>`** in STATUS.md (newest entry on top, "not founder-verified"), update
  the router table, and extend `GM Game/Work Log/<date>.md` (SHAs, status, "what the last fix missed").

## 7. End of session

1. The router table in `ep2-fix-the-shit-1206` is true for every item.
2. A **short** hard-refresh checklist for the founder, in play order, one line per item you shipped: where to go and
   what he should now see. Play order: the stables text (F1), the miners (F3), Rich (F4), the Stockpile (F5), the lake
   mount and the patched horse (F6/F7), the ridge road (F8), Day-88 (F10), the auction road (F9), the hall (F11-F13).
   F14 belongs anywhere he shoots.
3. If anything is left, write the next handoff prompt the same way this one is written, from the real state, and say
   which item to start with.
4. Keep replies to the founder short. End with the one-line model recommendation (CLAUDE.md MODEL-ADVICE RULE).

Recommended model: Opus tier. Most items are repeats with hidden causes across several systems.
