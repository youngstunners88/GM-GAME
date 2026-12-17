# FIX THE SHIT 6 - fresh cloud session entry (2026-12-17)

Paste this whole file as the first message of a new session on `youngstunners88/GM-GAME`.

## 0. Before anything (10 minutes, no code)
1. `git fetch origin && git merge origin/master` into your branch. Two other sessions shipped today. One did the R2 cows, Inferno's
   arms and the Sheriff's greeting (`628540ea`: `ep2_ufo_abduction.gd`, `woods_quad.gd`, `gold_town.gd`, the Inferno GLB). The other
   did the auction hall's new people (`feat/ep2-auction-new-people`: `src/episode2/extras/auction/*`, people GLBs). Keep both sides of
   any conflict (CLAUDE.md parallel rule). Never touch Inferno's files or the auction crowd lists in this round.
2. If your clone is shallow (`git rev-parse --is-shallow-repository` says `true`), deepen it before any "is it stranded" check:
   `git fetch --filter=blob:none --shallow-since=2026-11-20 origin`. A shallow clone makes every branch look 1,400 commits ahead.
3. Read ONLY:
   - `.claude/skills/ep2-fix-the-shit-6-1217/SKILL.md` (router: carrier files, gates, leads per item)
   - `docs/founder-feedback/2026-12-17_fix_the_shit_6/FIX_THE_SHIT_6.md` (his words, his 8 images, the shipped-or-not audit)
   - `.claude/skills/ep2-world-sanity-guard/SKILL.md`
   - `sed -n 1,40p STATUS.md`
   Then, per item, only the files in that item's row. Never read the whole repo, or whole files over 1,500 lines: grep and use offsets
   (`token-efficiency`).

## 1. The audit is done; do not redo it
Nothing for L1-L9 is stranded on a branch. Every earlier fix (K4 cow, K5 face, K8 lake, F9 oaks, F12 claim sign) is on master and
live. So each repeat is either WRONG THING or REGRESSED, as the ledger table says. Re-check only one thing: run
`gh api "repos/youngstunners88/GM-GAME/actions/runs?branch=master&per_page=5"` to see what is live now.

## 2. Order (repeats he is angriest about first; ship each one when it is done, not in a batch)
1. **L5** Logan's Lake back to sand. A regression from `7051544f` (K8 `adopt_trail` lends the trail's desert floor). Smallest change
   with the biggest effect. Keep K8's road and firs behind him.
2. **L4** Dude's face, third time. Capture on a real web export at his framing first, then fix.
3. **L7** Move the CLAIM OFFICE board onto the cart's body.
4. **L8** The auction oaks: fix the crowns, and hang apples in them.
5. **L2** Remove the post (confirm it is the drop-off NoticeBoard by capture first; update the bill count in its gate).
6. **L9** The door guard's boots on the porch boards.
7. **L6** Fort Knox fully on its plateau.
8. **L1** Scarlett & Daisy: no torn dress, hair or face (re-weight; keep his models).
9. **L3** A real cow that looks and moves like one (paid generation: state the cost before calling Meshy/Tripo).
10. **L10** (not in his words; in his images): the first-person white horse's torn head. Do NOT fix it. Report it and ask him.

## 3. Done means (per item)
- His image and your capture of the same moment on one board (`ep2-reference-match-loop`), saved under
  `docs/captures/fix-the-shit-6/`. A green headless gate alone is not done (K5 and F9 were both "green" and both came back).
- A gate check that FAILS on the old code (mutation-check it once), wired into `.github/workflows/export-game.yml` with its count.
- `bash scripts/ship-check.sh`, commit, push, `scripts/ship-to-master.sh`, then prove master's CI ran "Deploy to itch.io via butler"
  with success. Never ask whether to ship (CLAUDE.md "NEVER ASK TO SHIP"). Never force-push master; front-page lock and security
  sentinel stay on.
- Mark the item's row in `FIX_THE_SHIT_6.md` (status, commit, proof path) and one STATUS.md line: "IN CODE / LIVE, not
  founder-verified".

## 4. Traps already paid for
- `gdparse` is syntax only. Run the real gate scenes with `timeout`, a fresh `XDG_DATA_HOME=$(mktemp -d)`, and
  `flock /tmp/gm-godot.lock` around `--import`/export. grep the output for `SCRIPT ERROR` (a dead coroutine still prints ALL PASS).
- A new `class_name` needs `--import` before anything sees it. Indentation is per file (check before you edit).
- Streamed extras: a GLB or texture you change must still be in the pack the web build loads (`scripts/check-ep2-extras-pack.sh`;
  K1 was lost to an exclude filter). The pack must stay under 190 MiB (`ep2-3d-tools`).
- Headless Blender only (`blender-headless-render-safety`); `scripts/install-blender.sh` if it is missing.
- Run the sentinel AFTER `git add`.

## 5. Report to the founder (short)
One line per item: what was wrong (the cause, in plain words), what changed, and the board path. Say "live" only after the itch
deploy proof. End with the L10 question about the horse's head.
