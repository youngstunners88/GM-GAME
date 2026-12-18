# FIX THE SHIT 7 - fresh cloud session entry (2026-12-18)

Paste this whole file as the first message of a new session on `youngstunners88/GM-GAME`.
The founder's doc (Google Doc `1rJkM8LZpELjP7GXplsXVP7H6F6AoYu49EzGxF4rpJsA`) is already transcribed with its 7 images into the repo.
You do not need Drive. If the files in section 1 are missing from your clone, the prep was not pushed: re-run the intake from the doc
(Drive `download_file_content` with `exportMimeType: application/zip`; the plain-text reader returns NOTHING because every word is a
caption under an image) and rebuild them from Appendix A.

## 0. Before anything (10 minutes, no code)
1. `git fetch origin && git merge origin/master` into your branch (CLAUDE.md parallel rule). If the clone is shallow
   (`git rev-parse --is-shallow-repository` = `true`): `git fetch --filter=blob:none --shallow-since=2026-11-25 origin` before any
   "is it stranded" check (a shallow clone makes every branch look 1,400 commits ahead).
2. Other work in flight. Do not drop it, do not redo it:
   - `codex/ep2-dec18-verified-candidate` and `codex/ep2-dec18-hotel-and-handoffs` (not on master at prep time). They touch
     `ep2_session_root.gd` (scene hand-offs: maybe M4), `gold_town.gd`, `ep2_grand_hotel.gd`, the lake-trail shoulders, and
     `5591d377` "give foreground dialogue priority" (M8). Read their diffs for your item's files before editing those files. If they
     land on master mid-session, merge and keep both sides.
   - L10 (`1a4e3c62`, the ridden horse welded whole) was in CI (`a7307538`, in progress at 16:13 UTC) while he wrote this doc.
3. `gh api "repos/youngstunners88/GM-GAME/actions/runs?branch=master&per_page=6"`: note which SHA is LIVE now (last run with a
   successful "Deploy to itch.io via butler"). Write it in `fix7_state.json` `played_build` if it changed.

## 1. Read ONLY these (then, per item, only that item's row)
- `.claude/skills/ep2-fix-the-shit-7-1218/SKILL.md`: router (carrier files, gates, skills, leads), item order, the State rules
- `docs/founder-feedback/2026-12-18_fix_the_shit_7/FIX_THE_SHIT_7.md`: his words verbatim, his 7 images, the shipped-or-not audit
- `docs/founder-feedback/2026-12-18_fix_the_shit_7/fix7_state.json`: where each item stands. The only place a state changes
- `.claude/skills/ep2-world-sanity-guard/SKILL.md`, `.claude/skills/ep2-world-common-sense/SKILL.md`
- `sed -n 1,40p STATUS.md`
Never read the whole repo, or whole files over 1,500 lines (`river_cover.gd` 4,328, `logans_lake.gd`, `woods_quad.gd`): grep and
offsets (`token-efficiency`). Look at his image for the item (`images/m*.jpg`) before opening code.

## 2. The items (his words, then the measured lead; verify every lead before acting)
| # | His words (short) | Lead | Skill |
|---|---|---|---|
| M7 | "fix these fucking trees so that they are huge rounded and have fucking red apples" (4th ask) | `auction_oak.gd`: 0.12 m apples hung UNDER the leaves; lopsided card crowns. Gate on HIS frame (roundness, size, red blobs), not counts | `ep2-apple-oaks-read-from-road` |
| M3 | "holding the rifles upside down ... more of hammer's men here on top that have winchesters" | `ep2_hammer_loadout.gd arm_long_gun`: `Basis(x, d.cross(x), d)`, `x = d.cross(UP)` -> gun's up = world DOWN (180 deg roll). Every caller. Then more WIN posts on the ridge top (`river_cover.gd` ~l.1976-2060) | `ep2-npc-long-gun-hold` |
| M8 | "voices of these characters is too soft ... music is overpowering ... not able to proceed until they're done" | `auction_road.gd _next_gate_line`: 3D voice `unit_size 9`, no duck, no halt (`GATE_TALK_S` only starts lines) | `ep2-held-dialogue-gate` |
| M6 | "Make this clearer ... the character on the horse moves properly not just gliding ... mustnt move through the other man who is standing" | CLAIM OFFICE board legibility; `_wagon_shift` slides cart+donkey+driver 7.5 m SIDEWAYS through the officer at `at(CLAIM_S+0.5, 3.4)` | `ep2-vehicles-move-real` |
| M5 | "all of the horses And to some extent the people have transparent spots ... same skill you used to fix the guns in Rich and Utah's" | = `7b57448b`: weld seams before decimate + double-sided copies + open-edge + ray audits. L10 did `horse.glb` (in flight). Sweep donkeys + ~78 people GLBs | `ep2-seam-weld-sweep` |
| M4 | "pause glitch when Lil Blunt mounts his horse again after the river battle" | Measure E->seated per frame at the lake after day-88 (`logans_lake.gd _mount`, auction_road prebuild, the ridge's lent horse reparent). > 100 ms frame = the glitch | `ep2-prebuild-frame-budget`, `ep2-no-blackouts` |
| M1 | "Inferno is so crouched when he's on the bike ... afterwards he should relax" | One posture everywhere (`ep2_bull_hip_fire.gd _lean_to_bars` + `woods_quad.gd BULL_LEAN`). Add `QuadPosture {ALERT, CRUISE}` | router leads, `ep2-character-performance` |
| M2 | "shoulder ... missing the roundness and there is like a gold coloration issue" | Shoulder-cap UVs hitting gold texels on the sheet; deltoid cap flattened (weights/J1 patch). Keep K1/R1 and the 17 delts checks | `ep2-inferno-arms-cows-sheriff` |

Order: M7 -> M3 -> M8 -> M6 -> M5 (after L10 is live and a LIVE capture still shows holes) -> M4 -> M1 -> M2.
Ship each one when it is done. Never batch.

## 3. Clean state (no exceptions)
- **The fix's state:** `fix7_state.json` moves one step at a time, `OPEN -> CAUSE_FOUND -> IN_CODE -> GATED -> SHIPPED -> LIVE`.
  `FOUNDER_VERIFIED` is his alone. Only one item is `IN_CODE` at a time. Every step carries its evidence (measured cause, gate name +
  mutation result, master SHA, CI run id). Mirror each change in the ledger's Status table and one STATUS.md line.
- **The game's state:** each new behaviour is one enum owned by one room, saved and restored on revisit (`ep2-revisit-route-integrity`),
  asserted in its gate: `QuadPosture {ALERT, CRUISE}` (M1), `GateTalk {APPROACH, HALTED, TALKING, RELEASED}` (M8),
  `CartMove {BLOCKING, CLEARING_WAIT, PULLING_OUT, PARKED}` (M6). No loose booleans across rooms. No timers standing in for
  "the audio finished" (use `finished`).

## 4. Done means (per item)
- His image and your capture of the same moment on one board (`ep2-reference-match-loop`) under `docs/captures/fix-the-shit-7/`.
  A green headless gate alone is not done (F9/L8 apples and K5/L4 face were "green" and came back).
- A gate check that FAILS on the old code (mutation-checked once), wired into `.github/workflows/export-game.yml` with its count.
- `bash scripts/ship-check.sh`, commit, push, `scripts/ship-to-master.sh`, then prove master's CI ran "Deploy to itch.io via butler"
  with success. Never ask whether to ship (CLAUDE.md "NEVER ASK TO SHIP"). Never force-push master; the front-page lock and the
  security sentinel stay on.

## 5. Traps already paid for
- `gdparse` is syntax only. Run real gate scenes with `timeout`, a fresh `XDG_DATA_HOME=$(mktemp -d)`, `flock /tmp/gm-godot.lock`
  around `--import`/export; grep output for `SCRIPT ERROR` (a dead coroutine still prints ALL PASS). New `class_name` -> `--import`.
- Indentation is per file: check before you edit.
- A GLB/texture you change must still be in the pack the web build loads (`scripts/check-ep2-extras-pack.sh`; K1 lost Inferno's
  sheet to an exclude filter). Pack < 190 MiB (`ep2-3d-tools`). Headless Blender only (`blender-headless-render-safety`;
  `scripts/install-blender.sh`).
- Run the sentinel AFTER `git add`. Paid generation (Meshy/Tripo/Muapi): state the cost first.

## 6. Report to the founder (short)
One line per item: what was wrong (the cause, in plain words), what changed, the board path, and "live" only after the itch deploy
proof (else "pushed / deploying"). Say plainly if M5's horse was already fixed by L10 and he played the build before it.

## Appendix A - if the prep files are missing
Create, in this order: the ledger (`FIX_THE_SHIT_7.md`, his words verbatim from the doc, images saved as `images/m1..m8_*.jpg`),
`fix7_state.json` (8 items, all `OPEN`), the router skill `ep2-fix-the-shit-7-1218` (table in section 2 + State section 3), and
the five component skills named in section 2 (`ep2-apple-oaks-read-from-road`, `ep2-npc-long-gun-hold`, `ep2-held-dialogue-gate`,
`ep2-vehicles-move-real`, `ep2-seam-weld-sweep`), then add a CLAUDE.md routing row and a `default.md` manifest row.
