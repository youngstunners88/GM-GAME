# PROMPT — Ep2: Inferno arms (no zebra), original grazing cows + grass/hay, Sheriff greet NOW
**Date:** 2026-12-17  
**Source doc (founder):** https://docs.google.com/document/d/1DT1Od_ZJZuknEewu82bvqetj4CmD9x7mLu0bYEZn7bs  
**Repo:** youngstunners88/GM-GAME (master)  
**Play:** https://youngstunners88.itch.io/smokerealm  
**Rule:** Claude Code does NOT have access to Grok cloud files. Everything needed is either in this repo or named by full path below. Do not invent paths.

---

## 0. HARD RULES (read first)

1. These three items are **REPEATS**. FIX THE SHIT 5 already claimed them (K1, K4). Founder hard-refresh still rejects. Do not mark FIXED on headless alone.
2. One mesh / one texture path for Inferno everywhere. Do not spawn a second Inferno body or a second texture sheet.
3. Do not change unrelated systems (auction people, Grand Hotel, ridge, guns, music).
4. STATUS stays OPEN until founder hard-refresh. Attach browser/itch frames, not only headless boards.
5. Prefer the existing forge scripts and tests listed below. Extend them; do not rewrite from scratch.

---

## 1. FOUNDER WORDS (exact)

| # | Quote |
|---|--------|
| R1 | “Why is there always an new issue with Inferno’s arms!!! Fucking fix this shit. He’s not a fucking zebra!!!” |
| R2 | “We need to see the original cows on the way past Dude’s ranch with Inferno so that its clear that they were always grazing there initially before the UFO. There should also be a patch of grass and some hay.” |
| R3 | “Why is the Sheriff delayed again!!!!! I told you about this 100 times you cunt!!!!” |

---

## 2. RECENT COMMITS TO READ FIRST (do not re-break)

| Commit | What it claimed | Why it still fails |
|--------|-----------------|--------------------|
| `9ec40f2` (2026-12-16) | FIX THE SHIT 5 K1 + K5: Inferno texture + Dude face | Founder still sees zebra arms → texture/UV or pack exclusion regressed again |
| `0fda85b` (2026-12-15) | Excluded `inferno_bull_rigged_tpose_ref.jpg` from web pack as “test-only” | That exclusion left Inferno untextured in the shipped build. K1 put the sheet back lossy. Do not exclude it again. |
| `6d1cbc3` (2026-12-15) | K4 dairy cow + friend, Sheriff doorway greet | Founder still reports Sheriff delay and wants original grazing cows *before* UFO visible with grass/hay |
| Ledger | `docs/founder-feedback/2026-12-15_fix_the_shit_5/FIX_THE_SHIT_5.md` | Full measured causes + what was changed |

Read the ledger before touching files.

---

## 3. FILE MAP (exact paths — start here)

### Inferno arms / texture (R1 — zebra)

| Role | Path |
|------|------|
| Rigged body (single source) | `src/episode2/assets/inferno_bull_rigged.glb` |
| Texture sheet the importer samples | `src/episode2/assets/inferno_bull_rigged_tpose_ref.jpg` |
| Import settings | `src/episode2/assets/inferno_bull_rigged_tpose_ref.jpg.import` |
| Forge — arm UV fix | `tools/ep2_forge/fix_inferno_arms_k1.py` |
| Forge — even arm fur | `tools/ep2_forge/inferno_arm_fur_even.py` |
| Forge — UV snap | `tools/ep2_forge/inferno_arm_uv_snap_k1.py` |
| Gate | `tests/ep2_inferno_delts_test.gd` + `.tscn` (must stay 17 checks, 0 FAIL) |
| Turntable boards | `docs/captures/fix-the-shit-5/k1_inferno_turntable_board.jpg`, `k1_inferno_hideout_board.jpg` |
| Export filter (must NOT exclude the sheet) | `.github/workflows/export-game.yml` — search `inferno_bull_rigged_tpose_ref` |

**Root cause pattern (already measured):**  
(1) Sheet excluded from web pack → untextured.  
(2) Upper-arm UV islands stretched / flipped → zebra / marble when viewed from side or back.  
Fix path: keep sheet in pack (lossy 0.72 + mips), re-run the three forge scripts if UV stretch returns, prove with delts gate + side/back turntable frames.

### Cows + grass/hay before UFO (R2)

| Role | Path |
|------|------|
| UFO abduction actor | `src/episode2/actors/ep2_ufo_abduction.gd` |
| Cow GLB | `src/episode2/assets/ufo/ranch_cow.glb` |
| Holstein texture | `src/episode2/assets/ufo/ranch_cow_CowHolstein.png` |
| Moo SFX | `src/episode2/assets/ufo/cow_moo_taken.ogg`, `cow_moo_taken2.ogg`, `cow_moo_friend.ogg` |
| Blender rebuild | `tools/ep2_blender/build_ufo_cow.py` |
| Gate | `tests/ep2_ufo_cow_test.gd` (38 checks) |
| Town / road placement | `src/episode2/chamber/ep2_gold_town.gd` (road past Dude / stables) |
| Dude yard | `src/episode2/chamber/ep2_stable_yard.gd` |

**Required behaviour:**  
- At least one Holstein (black-and-white dairy) is **already grazing** on the road past Dude’s ranch while Inferno and Lil Blunt approach.  
- Visible **patch of grass + some hay** next to those cows so it reads as a normal pasture, not a prop that appears only for the abduction.  
- UFO then takes one cow; the second stays, startles, stares at sky, and moos for its friend (existing K4 friend logic).  
- Do not replace the Holstein with a brown longhorn again.

### Sheriff delayed (R3)

| Role | Path |
|------|------|
| Town chamber / Sheriff spawn | `src/episode2/chamber/ep2_gold_town.gd` |
| Voice bank / lines | `src/episode2/audio/town_voice_bank.gd` |
| Gate | `tests/ep2_sheriff_greet_test.gd` + `.tscn` (6 checks — first line must start in the doorway) |
| Prior claim | FIX THE SHIT 5 K4: speak the moment Lil Blunt fills the doorway; conversation must **not** lock control |

**Required behaviour:**  
Sheriff’s first greeting line starts **the frame** Lil Blunt’s body intersects the office doorway volume. No timer, no “wait until fully inside”, no control lock that freezes the player while he talks. Player keeps walking in while the line plays.

---

## 4. SKILLS TO LOAD (Claude Code)

### Must use (already in repo or this cloud session)

| Skill | Path / name | Owns |
|-------|-------------|------|
| ep2-world-sanity-guard | `.claude/skills/ep2-world-sanity-guard/SKILL.md` | Five world rules that keep breaking (solids, one-world, path behind you, no stupid lines, no pause on greet) |
| ep2-fix-the-shit-5-1215 | `.claude/skills/ep2-fix-the-shit-5-1215/SKILL.md` | Router for the 2026-12-15 residual set |
| gm-game-founder-executor | (project skill) | Shortest path to green Definition of Done; no false FIXED |
| gm-game-episode2-toolkit-router | (project skill) | Do not load every Ep2 skill at once |

### New skill created for this job (cloud → copy into repo)

| Skill | Path on this cloud | Copy into repo as |
|-------|--------------------|-------------------|
| ep2-inferno-arms-cows-sheriff | `artifacts/skills-for-claude/ep2-inferno-arms-cows-sheriff/SKILL.md` | `.claude/skills/ep2-inferno-arms-cows-sheriff/SKILL.md` |

That skill is the single owner for R1+R2+R3. Load it first.

### Do NOT load / do NOT invent

- Episode 1 boss-chase, seam, Blaze, Fable, Claim Jumper skills  
- New music / vault / Smoke Lounge skills  
- Any skill that would touch auction hall people or Grand Hotel in this session

---

## 5. EXECUTION ORDER

1. `git log --oneline -20` and confirm you are on current master (or a branch off the latest `9ec40f2` / post-auction merges).  
2. Read `docs/founder-feedback/2026-12-15_fix_the_shit_5/FIX_THE_SHIT_5.md` end to end.  
3. Load skill `ep2-inferno-arms-cows-sheriff`.  
4. **R1 Inferno arms**  
   - Confirm `inferno_bull_rigged_tpose_ref.jpg` is **not** in the export exclude list.  
   - Run / extend `tests/ep2_inferno_delts_test` — must remain 17 checks, 0 FAIL.  
   - If side/back still zebra: re-run the three forge scripts, re-export GLB + sheet, re-gate.  
   - Capture side + back turntable frames.  
5. **R2 Cows + grass/hay**  
   - Place original Holstein(s) grazing on the Dude-ranch road **before** UFO trigger.  
   - Add grass patch + hay prop next to them (reuse existing town/ground materials if possible; no new 190 MiB assets).  
   - Keep friend-cow stare/moo logic.  
   - Gate: `ep2_ufo_cow_test` still 38/38 + new placement checks.  
6. **R3 Sheriff**  
   - Doorway volume → first line starts immediately.  
   - No control lock.  
   - Gate: `ep2_sheriff_greet_test` 6/6.  
7. Update `STATUS.md` with: what changed, exact files, gate lines, “NOT founder-verified — hard-refresh required”.  
8. Push branch, let CI run the three gates. Do not claim LIVE until butler + founder hard-refresh.

---

## 6. DEFINITION OF DONE (all three)

| Item | Pass condition |
|------|----------------|
| R1 | Inferno arms continuous dark fur from every angle in shipped web build; delts gate 17/17; no zebra stripes; sheet still in pack |
| R2 | On approach to Dude with Inferno, at least one Holstein is already grazing on grass with hay visible **before** UFO beam; friend cow remains after |
| R3 | Sheriff first line starts in doorway the same frame Lil Blunt enters the volume; player keeps walking; greet gate 6/6 |

**Founder hard-refresh on itch is the only acceptance.** Headless green is necessary but not sufficient.

---

## 7. WHAT NOT TO TOUCH

- Auction hall new people / Tommy gang  
- Grand Hotel / Scarlett / Daisy  
- Ridge prebuild / lake trail hand-over (already fixed in K8)  
- Dude face (K5) unless a regression appears while fixing Inferno  
- Export pack size limit (keep main + extras under CI caps; sheet is already lossy)

---

## 8. CLOUD → CLAUDE CODE HANDOFF

Claude Code cannot see this cloud folder.  
Copy these two files into the repo before starting the session:

1. This prompt → `docs/founder-prompts/PROMPT_EP2_INFERNO_ARMS_COWS_SHERIFF_2026-12-17.md`  
2. The skill → `.claude/skills/ep2-inferno-arms-cows-sheriff/SKILL.md`

Then open a fresh Claude Code session with only:

> Load `.claude/skills/ep2-inferno-arms-cows-sheriff/SKILL.md` and execute `docs/founder-prompts/PROMPT_EP2_INFERNO_ARMS_COWS_SHERIFF_2026-12-17.md`. Do not load other Episode 2 skills unless the toolkit router says so.

---

End of prompt.
