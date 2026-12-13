# PROMPT: Audit, bug-fix and refinement of the work shipped 2026-12-08 -> 2026-12-13

Written 2026-12-13 from a read-only survey of `origin/master`, every recent branch and master's CI.
Every fact below was checked when this was written; **re-check each one before you act on it** (other
sessions keep shipping to master).

## Your job, in one paragraph

The founder is not confident that the last few days of work actually shipped, works, and holds
together. You (1) **prove** what is live and what is not, (2) **audit** every change from the window
for regressions and breakage between features that were built by different sessions, (3) **fix** what
is broken, (4) **finish** the items that were left open, and (5) **refine** the rough edges, then ship
everything and give the founder one short, true report. Nothing is "done" until it is on master, CI
has deployed it to itch, and you have seen it yourself in a capture.

## Read first (and only this, to begin)

1. `CLAUDE.md` (rules: ALWAYS-SHIP, ALWAYS-SHIP-LIVE, PARALLEL-SESSION, COMMON-SENSE, FRONT-PAGE lock,
   VAULT-LOG, MODEL-ADVICE).
2. `.claude/context-manifests/default.md`, then `shooter.md`. Load only what they list. Never load the
   full repo. Use the `token-efficiency` skill: grep + offset reads, `STATUS.md` head only (it is ~50 KB).
3. The three founder-feedback rounds in the window, and their skills:
   - FIX THE SHIT 1 (2026-12-06, F1-F14): `docs/founder-feedback/2026-12-06_fix_the_shit/`,
     skill `ep2-fix-the-shit-1206`.
   - FIX THE SHIT 2 (2026-12-09, G1-G10): `docs/founder-feedback/2026-12-09_fix_the_shit_2/`,
     `prompts/PROMPT_FIX_THE_SHIT_2_ROUND2_HANDOFF_2026-12-09.md`, skill `ep2-fix-the-shit-2-1209`.
   - FIX THE SHIT 3 (2026-12-12, H1-H13): `docs/founder-feedback/2026-12-12_fix_the_shit_3/FIX_THE_SHIT_3.md`,
     `findings/WAVE_A.md`, `WAVE_B.md`, `WAVE_C.md`, `findings/founder_questions.md`,
     `prompts/PROMPT_FIX_THE_SHIT_3_2026-12-12_BUILD_SESSION.md`, `prompts/PROMPT_FIX_THE_SHIT_3_ROUND2_2026-12-12.md`.
4. Skills you will need: `always-ship-live`, `live-itch-terminal-proof`, `ship-gap-diagnosis`,
   `ep2-ship-gate-traps`, `see-it-yourself`, `ep2-world-common-sense`, `ep2-revisit-route-integrity`,
   `ep2-state-transition-audit`, `ep2-bone-jitter-probe`, `ep2-spatial-fit-proof`, `ep2-shot-truth`,
   `ep2-one-horse-one-world`, `parallel-session-build`.

## Starting state (verified 2026-12-13)

- **Master:** 91 commits since 2026-12-08. Head `5faba2dc` ("STATUS: H4, H5 LIVE in BUILD 2026-12-13-1f2d485").
- **CI:** the last 7 master runs of "Export Godot Game to Web" succeeded; the latest (run `49084403997`,
  `1f2d485e`) ran "Deploy to itch.io via butler" successfully. Two runs in the window failed and were
  superseded: `48480798151` (`5a829ae2`) and `48595092585` (`09a27b0f`, gate B6, the Sharps grip
  3.7 cm out of Rich's hand; fixed in `e4704588`). Confirm nothing from the failed runs was lost.
- **Itch:** https://youngstunners88.itch.io/smokerealm (butler target `youngstunners88/smokerealm:html5`).
  Not yet probed by a player-level check in this survey: do that first (step 1).

### Branches with work that is NOT on master

| Branch | Ahead of master | What it holds | Action |
|---|---|---|---|
| `claude/upbeat-bardeen-e3z04h` | 4 (no common history with master) | `1c6dab3f` "FIX THE SHIT 2 round 2 handoff - founder answers (G7 confirmed, G3 unclear, Armory Sharps lesson not fixed)": 7 lines added to `docs/founder-feedback/2026-12-09_fix_the_shit_2/findings/founder_questions.md` + edits to that skill, CLAUDE.md, STATUS.md | Diff its content against master's copies. If master lacks the founder's answers, **cherry-pick the content by hand** (not a merge: the histories are unrelated). |
| `claude/trusting-knuth-mv24cz` | 3 | `91d7f13a` a STATUS line "ridge + Rich fixes live (e4704588)" + a CI build commit | Check master's STATUS has that entry; add it if missing. |
| `claude/stoic-hamilton-xz4h4j`, `claude/rich-hand-grip-fixes-1fd40a` | 1 each | only a CI `web/game/index.html` build-stamp commit | Nothing to ship. |
| `claude/fix-the-shit-*`, `admiring-franklin`, `brave-ramanujan`, `fix-the-shit-2-prep` | ~2700 (no common history) | old branches from before master's history was rewritten | Do **not** merge. Only check, for each `fix-the-shit-f*` branch, that its F-item's code is on master (grep the files its last commits touched). List any real gap. |

Never delete anyone's branch. Report stale ones in the final report instead.

### Founder items and their state (as written in STATUS and the findings)

All of these are marked "not founder-verified".

- **FIX THE SHIT 3:** done and shipped: H2, H3, H4, H5, H6, H7, H8, H10, H12, H13.
  **Not started (no commit names them): H1 Dude's face is broken (`images/h1_dude_face.png`),
  H9 Inferno's shoulders, H11 Lil Blunt's arms ("poles") on the bow and when he pushes the Shipment
  into the river.** The Shipment push still takes control away for 7.5 s; per WAVE_A it gets redone
  together with H11 so the player keeps control (founder rule: no pause transitions).
- **Open founder questions:** Q-G3 (which Borchardt: 1/2/3/4/none), Q-H6 (was the 7.5 s push the
  pause he meant?), Q-H4 (is the fixed dismount the glitch he saw?). Q-H2 is closed ("the trees are
  fine"). Do not guess the answers; keep the current behaviour and carry the questions into the report.
- **FIX THE SHIT 2:** G1-G10 round 1 + round 2 shipped 2026-12-09/10, then many Rich + Sharps
  follow-ups (port-arms hold, case lowered, lift/put-back paths, auto spine lean, muzzle never upright
  in front of his face). Several 2026-12-10 commits are labelled **"WIP ... not shipped, gates pending"**
  (`7b1e6520`, `0b266731`, `5f33e534`, `5b5b7afd`, `abe30164`, `e8f88fe6`, `0c9f4913`, `a0414d02`)
  and later reached master through merges. Verify that each WIP piece was finished and gated, not
  shipped half-done.
- **Other work in the window:** the UFO cow on the road to Dude's (`40fe3569`), the lake -> ridge
  "one ground" hand-over (`6adab03e`), Rich's hat clearing the Sharps case lid (`f3e2a327`), Sculta
  tool install, Runpod rate-limit-off skill, Blender install script, security sentinel SEC-005 exemption
  (`ad056276`).

## The work, in order

### 1. Prove what is live (before changing anything)
- `git merge origin/master` into your branch. `bash scripts/ship-check.sh`.
- Run `scripts/live-itch-probe.mjs` and `scripts/check-ep2-extras-pack.sh` against itch. Record the
  live BUILD tag and confirm it matches master's latest deployed commit.
- For each item above, find the commit, confirm it is an ancestor of `origin/master`, and confirm the
  **asset or take it needs is in the shipped pack** (the H5 Logan voice takes nearly missed the extras
  pack: `298e35b3`). Files that exist in the repo but are excluded from the export do not exist for
  players (`ship-visual-proof`, `ep2-streamed-extras-web`).
- Output: a ledger table `docs/episode2-quality/audit-2026-12-13/LEDGER.md`:
  item | commit(s) | on master | in pack | live tag | gate/test | captured | verdict
  (LIVE / IN CODE ONLY / BROKEN / NOT STARTED).

### 2. Audit for regressions and collisions
The window had at least five parallel sessions merging into master. Look for where their work collides:
- **Run the full gate battery** (`gate-battery-runner`) and every test added or edited in the window:
  `git log origin/master --since=2026-12-08 --name-only --format= -- tests/ | sort -u`. One heavy Godot process at a
  time (7 GB RAM); use the Runpod gate pod (`ep2-runpod-gate-pod`) if the laptop is too slow, and switch
  it off afterwards (`ep2-runpod-rate-limit-off`).
- **Reminder of the gate traps** (`ep2-ship-gate-traps`): `gdparse` is syntax-only and passes files a
  real export rejects, so run a real headless export; the security sentinel scans `git ls-files`, so
  run it after `git add`.
- **Play the whole path with a bot and film it from his eye** (`see-it-yourself`, `game-film-proof`):
  town -> Minister -> Dude's (UFO cow, the wood behind the stables) -> mount -> Logan's Lake (dismount,
  the Logan talk, the Shipment push) -> ride out of the lake -> ridge (persistent fight, Winchester men)
  -> river / Day-88 -> dock -> the auction road -> the auction. Then **go back** through every finished
  room (`ep2-revisit-route-integrity`): the 2026-12-10 solid-signposts change already trapped him in
  the lake once (H8).
- Hot spots where several sessions touched the same thing; check each one explicitly:
  - Rich + the Sharps in the Armory (about 30 commits in 3 days): no twitch, both hands on the rifle,
    barrel never across his face, muzzle never upright, hat clear of the lid, put-back smooth.
    `ep2-bone-jitter-probe` + `ep2-spatial-fit-proof`, with numbers.
  - Weapons: H6 (only his own key changes the gun) vs older code that sets a gun on room entry;
    H3 Borchardt vs the G3 change; H7 Sharps sight removed but the scope (zoom, lens, reticle) still works.
  - The horse: one horse, one world (H4 + G7 + H8): no swap, no colour change, no walking through
    people, mount/dismount anywhere he can stand.
  - Lake -> ridge hand-over: one ground (`6adab03e`) together with H8 lake exits and H12's persistent fight.
- Apply `ep2-world-common-sense` to everything you film: people do not walk through each other, shot
  men fall, nobody walks away and straight back.

### 3. Fix what is broken
For every BROKEN row: find the root cause (not the symptom), fix it, add or tighten a gate so it
cannot come back silently, and capture before/after. Keep both sessions' features on any conflict.
Never touch the founder-locked front page (`scripts/front-page-lock.sh list`).

### 4. Finish the open FIX THE SHIT 3 items
- **H1 Dude's face:** compare `images/h1_dude_face.png` with a capture of the current face; find the
  carrier (mesh, material, shape keys, bone weights; `ep2-tripo-mesh-surgery`, `ep2-solid-models`) and fix it.
- **H9 Inferno's shoulders:** measure what is wrong (deformation, pose, weights) across his clips
  (`ep2-character-motion-qa`, `ep2-bull-rest-pose`), fix it, and prove it frame by frame.
- **H11 Lil Blunt's arms ("poles"):** proper arms and hands on the bow (draw, nock, loose) and on the
  Shipment push, and redo the push so **he keeps control** (no 7.5 s cut-away). `ep2-founder-bow`,
  `ep2-prop-contact-animation`.

### 5. Refine
With the ledger green, take the rough edges you found while filming (pop-in, stalls, a missing sound,
a stiff transition, a glyph box), and fix the ones that are cheap and safe. Use
`ep2-prebuild-frame-budget` for stalls. List the ones you leave, with the reason.

## Rules for every change
- One commit per item, with a clear message naming the item id. Update `STATUS.md` (newest first,
  plain language, "not founder-verified"). Log in the vault `GM Game/Work Log/<date>.md` (VAULT-LOG rule).
- Ship each verified change with `scripts/ship-to-master.sh`. Say **LIVE** only after master's CI run
  succeeded, its "Deploy to itch.io via butler" step succeeded, and the live BUILD tag matches.
  Before that, say "pushed / deploying".
- Proof boards and captures go in `docs/captures/audit-2026-12-13/<item>/`.
- Do not change behaviour the founder locked or answered (Q-H2: the trees stay). Do not answer his open
  questions for him.
- If the context fills up, write a handoff under `prompts/` with the ledger state and exactly what is
  next, and ship it before you stop.

## Done means
1. `LEDGER.md` exists, every row has a verdict backed by a commit, a gate and a capture, and no row is
   BROKEN or IN CODE ONLY.
2. H1, H9, H11 are fixed and LIVE, or blocked with a specific stated reason.
3. The stranded founder answers from `upbeat-bardeen` are on master (or proven already there).
4. The full gate battery passes on master and the itch BUILD tag matches master.
5. A short founder report (one line per item: LIVE + board path, or open + the one question; the live
   BUILD tag; the stale-branch list; the three open questions Q-G3, Q-H6, Q-H4), ending with the
   model-advice line.
