# Skill: ep2-inferno-arms-cows-sheriff

**Owner of three founder residuals (2026-12-17):**
1. Inferno arms must not look like a zebra (texture/UV continuous dark fur).
2. Original Holstein cows grazing with grass + hay on the road past Dude’s ranch *before* the UFO.
3. Sheriff greets the moment Lil Blunt fills the office doorway (no delay, no control lock).

**Source doc:** https://docs.google.com/document/d/1DT1Od_ZJZuknEewu82bvqetj4CmD9x7mLu0bYEZn7bs  
**Prompt:** `docs/founder-prompts/PROMPT_EP2_INFERNO_ARMS_COWS_SHERIFF_2026-12-17.md`  
**Prior ledger:** `docs/founder-feedback/2026-12-15_fix_the_shit_5/FIX_THE_SHIT_5.md`

---

## When to load

Trigger phrases: Inferno arms, zebra, Inferno texture, delts, UFO cow, grazing cows, grass hay ranch, Sheriff delayed, Sheriff greet, doorway delay, FIX THE SHIT 5 K1/K4 repeat.

Load this skill **before** any other Episode 2 skill for this job.  
Do not load boss-chase, seam, Blaze, Fable, Claim Jumper, or auction-people skills.

---

## Linked skills (use, do not duplicate)

| Skill | Why |
|-------|-----|
| `ep2-world-sanity-guard` | World rules that keep regressing (solids, one environment, path behind you, no stupid lines, no greet pause) |
| `ep2-fix-the-shit-5-1215` | Router for the 12-15 residual set; K1/K4 are the parents of these repeats |
| `gm-game-founder-executor` | Shortest path to green Definition of Done; forbids false FIXED |
| `gm-game-episode2-toolkit-router` | Prevents loading the entire Ep2 skill pile |

---

## Exact files this skill owns

### R1 — Inferno arms (no zebra)

- `src/episode2/assets/inferno_bull_rigged.glb` — single body
- `src/episode2/assets/inferno_bull_rigged_tpose_ref.jpg` (+ `.import`) — sheet the importer samples
- `tools/ep2_forge/fix_inferno_arms_k1.py`
- `tools/ep2_forge/inferno_arm_fur_even.py`
- `tools/ep2_forge/inferno_arm_uv_snap_k1.py`
- `tests/ep2_inferno_delts_test.gd` / `.tscn` — **17 checks, 0 FAIL**
- `.github/workflows/export-game.yml` — sheet must **not** be in exclude_filter

**Forbidden:** excluding the sheet again, second Inferno mesh, inventing a new texture path.

### R2 — Grazing cows + grass/hay before UFO

- `src/episode2/actors/ep2_ufo_abduction.gd`
- `src/episode2/assets/ufo/ranch_cow.glb`
- `src/episode2/assets/ufo/ranch_cow_CowHolstein.png`
- `src/episode2/assets/ufo/cow_moo_*.ogg`
- `tools/ep2_blender/build_ufo_cow.py`
- `tests/ep2_ufo_cow_test.gd` — keep 38/38, add placement checks
- Placement: `src/episode2/chamber/ep2_gold_town.gd`, `src/episode2/chamber/ep2_stable_yard.gd`

**Required:** Holstein(s) already grazing on grass with hay visible on the Dude-ranch road while approaching with Inferno, *before* the beam. Friend cow stays after abduction.

### R3 — Sheriff immediate greet

- `src/episode2/chamber/ep2_gold_town.gd`
- `src/episode2/audio/town_voice_bank.gd`
- `tests/ep2_sheriff_greet_test.gd` / `.tscn` — **6 checks, first line in doorway**

**Required:** first greeting line starts the frame the doorway volume is entered; player keeps walking; no control lock.

---

## Execution contract

1. Read the prompt and the FIX_THE_SHIT_5 ledger first.
2. Confirm current master has `9ec40f2` (or later) so the last claimed fixes are present.
3. Fix in order: R1 → R2 → R3.
4. Run the three gates locally before push.
5. STATUS.md: “IN CODE, NOT founder-verified — hard-refresh required” + file list + gate lines.
6. Never claim FIXED / LIVE on headless only.

---

## Definition of Done

| Residual | Gate + visual |
|----------|----------------|
| R1 | `EP2_INFERNO_DELTS: 17 checks, 0 FAIL` + side/back frames show continuous fur, no stripes |
| R2 | `ep2_ufo_cow_test` still 38/38 + new checks that grazing Holstein + grass + hay exist before UFO trigger |
| R3 | `EP2_SHERIFF_GREET` (or equivalent) 6/6 — first line starts in doorway |

Acceptance = founder hard-refresh on https://youngstunners88.itch.io/smokerealm after butler push.

---

## Anti-patterns (this skill rejects)

- “Texture is fine in headless” while web pack excludes the sheet
- Brown longhorn instead of Holstein
- Cows that only appear when the UFO starts
- Sheriff greets after a timer or after the player has fully entered and stopped
- Marking any of the three FIXED without itch hard-refresh evidence

End of skill.

## M2 (FIX THE SHIT 7, 2026-12-18): the shoulder caps - gold streak and missing roundness
- The circled shoulder is his RIGHT (the founder's frame-left). The gold was the front projection of the suspender straps and
  stitching on vertices that face up, plus triangles straddling J1's arm remap: one corner on the fur band, the others across the
  sheet, interpolating every strap and buckle in between (the zig-zag).
- `tools/ep2_forge/fix_inferno_shoulder_m2.py` (run once on the shipped GLB; `--check` is the CI gate `EP2_M2_SHOULDER`, 4 checks):
  1) up-facing / non-front shoulder vertices onto a planar fur patch (every 8x8 block of the patch must be textured, or
  `ep2_inferno_delts_test`'s "is him" check calls it background); 1b) non-front shoulder vertices brighter than fur likewise;
  2) the stretched boundary walked outward; 3) a UV SEAM on the last boundary (duplicated vertices, same position / skin) so no
  triangle spans two charts; 0) Taubin smoothing of the cap (welded) for the roundness, normals rebuilt.
- Trap: counting "stretched" triangles is the wrong measure (a fur-to-fur boundary stretches harmlessly); count SMEARED ones
  (stretched AND sampling strap / brass / stitching on a dense barycentric grid: 7 samples step over a 3-texel stitch line).
- The leather patch on the right front delt was NOT a real strap (no strap geometry there). It is removed: skill `ep2-inferno-shoulder-paint`.
