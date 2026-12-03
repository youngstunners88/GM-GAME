# New Fixes part C — hand-over (2026-12-03)

Continue New Fixes part C from where the 2026-12-02 session stopped. Read first: memory `gm-game-new-fixes-c-1202`, the vault log
`~/Documents/GitHub/GM-GAME/GM Game/Work Log/2026-12-02.md` (both "session 2" sections), and the original briefs
`prompts/PROMPT_NEW_FIXES_2026-11-29_C_WORLD_AUCTION_LOCAL.md` + `prompts/PROMPT_NEW_FIXES_2026-11-29_C_WORLD_AUCTION.md`.
Founder rules that stand: ship every green item without asking (`always-ship-live`), never loosen a gate, never workflow_dispatch, keys
never printed, log to the vault as you go, end every reply with a model recommendation.

## Where things are

| Item | State | Where |
|---|---|---|
| C1 C2 C3 C5 C6 | LIVE (earlier) | master |
| C7 auction fork | deployed (master 58757d31, butler pushed 13:17) — live build tag NOT yet probed | master |
| C9 band on stage / XAUt across | deployed (master b33de425, butler pushed 13:54) — tag NOT probed | master |
| C11 seated audience, C10 gesture fix + band contact | branch CI green (3db1f5b4) | `claude/new-fixes-c11-seated-crowd` |
| C8 gate guards (gold Thompson, voices), C4 CAD stockpile | pushed (78744d5d); CI run 46888210276 was in progress | same branch |
| C12 heist film | committed LOCALLY ONLY (e6a43678), not pushed | same branch, worktree `~/Documents/GitHub/GM-GAME-c2` |

The local branch is 1 commit behind origin (a CI export commit): `git fetch && git merge origin/claude/new-fixes-c11-seated-crowd`,
on conflict take master's `web/game/index.html`.

## Do, in order

1. **Probe live** (`node scripts/live-itch-probe.mjs`): confirm C7/C9 are in the live build tag (itch was still "extracting").
   Add their STATUS.md lines if missing.
2. **Check run 46888210276** (C8+C4). If it failed, read `--log-failed`, fix honestly.
3. **FOUNDER RULING (2026-12-03): in the robbery panic the people run out the BACK, not the front doors.** Today
   `Ep2AuctionHouse._pick_runners` / `_pick_runners_pass` + `_panic` send runners up the centre aisle and out the FRONT doors, and
   `tests/ep2_lake_auction_road_test.gd` checks "some run for the front doors" — that check has also been flaky (it found 1 runner
   instead of 2, twice, even after the 12-02 two-pass fix). Rebuild it:
   - find or add the hall's back way out (measure the building first: back wall `Z1`, stage `STAGE_Z0..STAGE_Z1`, Jack's side door
     `SIDE_DOOR_Z` on the left wall is the crew's - keep runners off the crew's `OUT_WAY` and the surrey); if the hall has no back
     door, add one in the back wall (CAD/kit piece, or an opening in `Auc_Building` + collision) that reads from the floor;
   - runners: the floor people with a clear route to it (`_walk_clear` against everyone, as now), at least 2 every time
     (deterministic, not luck), routed round the stage and the seated audience (`_sitters`, C11) and the band;
   - rewrite the check to "some run out the back" honestly, prove it is not flaky (run the suite 3+ times), update the pin.
   - Capture before/after of the panic (auction_house_shot) and save under `docs/founder-feedback/2026-11-29_new_fixes/proof/`.
4. **C12**: merge origin, push. Before shipping, check the film still matches after the panic change (the film shows the crowd
   ducking, not running out the front - fine; the handoff frame is the side door). Branch CI must be green, incl.
   `EP2_HEIST_FILM: 10 checks` and the auction pin.
5. **Ship** the branch: `bash scripts/ship-to-master.sh --gates "bash scripts/security-sentinel.sh >/dev/null && echo sentinel-ok"`,
   watch master CI + butler "Pushed to", probe the live tag, then confirm on the live page that `ep2_heist_film.ogv` is served next
   to the game (it is a plain file in `web/game/`, fetched by `Ep2HeistFilm`; the probe only watches `ep2_extras.pck`).
6. STATUS.md entries for C4, C8, C10, C11, C12 and the back-door panic; vault log; update memory `gm-game-new-fixes-c-1202`.

## Facts and traps from 12-02 (don't rediscover)

- New `class_name` (e.g. `Ep2HeistFilm`) needs `--import` before scripts using it parse; restore tracked `*.import` after
  (`git checkout -- $(git ls-files -m '*.import')`).
- Hiding a GLB by moving the file doesn't work (import cache) — switch the path off in code for "before" renders.
- `SkeletonModifier3D` results are only readable inside `Skeleton3D.skeleton_updated` (Godot 4.3) — `band_play.contact_gap()`.
- `Ep2TownFolk.play_clip()` of a gesture lasts ONE frame (step() snaps back to the base clip) — use `gesture()` or `hold_clip()`.
- Full ElevenLabs bank regen rewrites hand-patched entries (logan_handoff) — patch only new entries. Library voices need the paid
  `elevenlabs.key` account (the logan account is free: 402). Renegade's voice X0KF3ROqwE8cLCsWuhs6 is on NONE of the three keys.
- Packs: index.pck ~188 of 190 MB; ep2_extras.pck margin ~0.4 MB after C4+C8 (verify in CI log `EXTRAS_PACK:`).
- The film is OFF in headless runs (`Ep2HeistFilm.path()` returns "") so gates test the in-engine theft.
- Runpod: none of ours left. b/b2/b3 pods (umntorlpwc1rtt, fwvagzrjqsq6n1, 4ak4lqgo7vel4m) are the founder's call — don't touch.
- Muapi balance $13.79; no more film spend without asking.
