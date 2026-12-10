---
name: ep2-fix-the-shit-2-1209
description: Router and done-gate for the founder's 2026-12-09 notes "FIX THE SHIT 2" (G1-G10) - Inferno's rifle left at the Sheriff's, Rich still spastic, the "fake" Borchardt (image1), Rich + Utah speaking late at the dock, the mount -> auction road glitch, the world morphing at the first mount, the horse that swaps and turns brown, the far bear that will not die, dumb bears, and Hammer's men (shot through rock, one rider, ridge rifles, checkpoints, the Day-88 pursuit). Use FIRST on any of those; it gives the files, the leads, the owning skill, the delusional bar and the proof for each.
argument-hint: "plan | item <G1-G10> | proof"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# FIX THE SHIT 2 (founder notes 2026-12-09)

Sources: `docs/founder-feedback/2026-12-09_fix_the_shit_2/FIX_THE_SHIT_2.md` (his words, verbatim) and
`images/image1.png`. Session entry: `prompts/PROMPT_FIX_THE_SHIT_2_2026-12-09_BUILD_SESSION.md`. Findings go in
`docs/founder-feedback/2026-12-09_fix_the_shit_2/findings/` (the folder has a `.gdignore`: commit JPG proof, never
PNGs that Godot would import).

Six of the ten items are **repeats** of FIX THE SHIT 1 items that STATUS.md calls LIVE (F4, F7, F9, F10 and
the B1/F14 era). Read `.claude/skills/ep2-fix-the-shit-1206/SKILL.md` "The repeat method" and follow it: reproduce on
the real play path, find why the last fix did not hold, fix the cause, gate it, mutation-check it.

Every item has a **delusional bar** written with `.claude/skills/be-delusional/SKILL.md`: an order-of-magnitude
target, a hard invariant, and a proof bar with an honest floor. Hold the bar. If you hit the honest floor, stop there
and prove the floor with numbers; never fake the target.

## State (update this table in the same commit as each ship)

| # | Item | Repeat of | Owning skills | State |
|---|---|---|---|---|
| G1 | Inferno's rifle stays behind when he leaves Lil Blunt at the Sheriff | B1 (rifle grip) | `ep2-handoff-props`, `ep2-world-common-sense` | IN CODE + gated (`ep2_props_follow_test`, 3289d6f); shipping |
| G2 | Rich is still spastic | B6, **F4**, F10 | `ep2-bone-jitter-probe`, `ep2-character-performance` | IN CODE + gated (`ep2_rich_everywhere_test`, 5c9693a): one-frame clip flash at walk waypoints; **round 2: the Sharps lesson** (set-down step, put-back body step + head reversal) IN CODE + gated, intro now strict; **round 2b: the hand-over** (hands off the rifle, rifle vanish, whip) + 4 rifle checks (`findings/G2_round2.md`) |
| G3 | The Borchardt: "I want the real version" (image1) | weapon consistency 2026-11-05 | `ep2-armory-guns`, `ep2-armory-new-stock` | IN CODE + gated (`ep2_weapon_consistency_test`, 0b55aa4): founder's held C93; Q-G3 |
| G4 | Rich + Utah speak once they hold the Shipment | **F10** (reverses its order) | `ep2-speech-no-subtitles`, `ep2-fort-knox-arc` | IN CODE + gated (`ep2_day88_dock_test`, 3289d6f) |
| G5 | After mounting, the road to the auction is not the same; he cannot get there | **F9** (shipped 2026-12-09) | `ep2-one-horse-one-world`, `ep2-auction-road-f9`, `ep2-revisit-route-integrity` | not reproduced on branch; every route reaches the gate (d6233f6); likely the G6/G7 hand-off; Q-G5 |
| G6 | Dude -> forest road: the first mount changes the topography; one constant world | world-presence 2026-10-29 | `ep2-one-horse-one-world`, `ep2-state-transition-audit` | IN CODE + gated (`ep2_mount_session_test`, 9b1b594) |
| G7 | Picking a horse swaps it with another; mounting turns it brown; no select, just mount | **F7**, 2026-11-22 rail fix | `ep2-one-horse-one-world`, `ep2-lake-trail-residuals` | IN CODE + gated (`ep2_one_horse_one_world_test` + `ep2_mount_session_test`, d878eb9 + 9b1b594) |
| G8 | A bear shot from a distance only dies when you get closer | - | `ep2-shot-truth`, `ep2-living-woods` | IN CODE + gated (`ep2_shot_truth_test`, d878eb9) |
| G9 | Bears: grass noise alerts them at once; more vicious; better movement | 2026-11-29 senses | `ep2-vicious-bears`, `ep2-living-woods`, `ep2-character-performance` | IN CODE + gated (`ep2_vicious_bears_test`, c0aecf6): grass alert + vicious; round 2: the charge stride no longer skates (slide 4.7 -> 0.4 m/s, `G9.md`); walk/turns open (Q-G9) |
| G10 | Hammer's men: shot through rock, too stupid, one rider, ridge Winchesters + Sharps, fight gated on checkpoints, rigorous Day-88 pursuit | F10, F14 | `ep2-hammer-pursuit`, `ep2-shot-truth`, `ep2-gunplay-feel` | rock half IN CODE + gated (`ep2_shot_truth_test`, d878eb9, 18161e4 cover rocks); riders (4, two per ambush), ridge Sharps + Winchesters (6 posts), guns-at-once 1/1/2/3 by gate, no ridge fire before the overlook IN CODE + gated (`ep2_hammer_pursuit_test`); Sharps men hold + drop the scoped Sharps |

**Round 1 LIVE in build `2026-12-09-0bcece1`** (master 0bcece15, itch deploy 2026-12-09 20:01 UTC, butler "Pushed to"). Every "IN CODE + gated" above ships in it; none is founder-verified. Founder after round 1: G7 confirmed; G3 phrase not recognised (show him the files); **the Armory Sharps lesson twitch was never fixed** - round 2 starts there: `prompts/PROMPT_FIX_THE_SHIT_2_ROUND2_HANDOFF_2026-12-09.md`.

## Order (cheapest proof first, shared causes once)

1. **G8 + the "through rock" half of G10** together: one cause family (shot resolution). `ep2-shot-truth`.
2. **G7, then G6, then G5**: the horse, then the world at the mount, then the road after it. `ep2-one-horse-one-world`.
3. **G1, G4, G2**: small, cast-level, each one gate.
4. **G3**: needs the founder's own file; see below.
5. **G9**, then the rest of **G10**: the AI work, the biggest.

## Per item: where to start, leads, delusional bar

Line numbers are from master `d40a60b` (2026-12-09); re-grep the symbol if a line moved.

### G1 Inferno's rifle stays behind
- Start: `src/episode2/actors/ep2_bull_hero.gd` 112-133 (`rifle.top_level = true`, placed in world space from
  `_sync_rifle` on `skeleton_updated`), `src/episode2/chamber/gold_town.gd` 2382 (`_bull_task = "riding_off"`), 2416
  (`_bull.visible = false`), 2924 (`"leaving"`), 584.
- Lead (verify, do not assume): the prop is `top_level` and only moves when the skeleton updates. If he leaves in a way
  that stops skeleton updates (hidden, culled, a riding pose without `skeleton_updated`) or is freed without the prop,
  the rifle stays where it was drawn last. Check every exit path he takes from the Sheriff's, not just one.
- Bar: **0 orphan props in the whole of Episode 2.** Sweep every `top_level` prop that follows a bone (`grep -rn
  "top_level = true" src/episode2`) and assert, for every actor exit (hide, free, ride off, room hand-over), that its
  props go with it. Invariant: his two-hand grip (B1 gate) and the hip-fire still pass. Proof: a test that walks every
  exit and finds no prop more than 0.5 m from its bone, or visible while its owner is not.

### G2 Rich is still spastic
- Start: `tests/ep2_rich_jitter_test.gd` (F4 gate, armory intro only), `src/episode2/actors/ep2_arm_ik.gd`
  (`coherent`), `src/episode2/actors/ep2_pose_inertia.gd`, `src/episode2/chamber/river_cover.gd` (`_tick_carry`,
  `_folk_walk`, the dock walk 1238-1243, 3067-3072), `gold_town.gd` 759 / 874-891 (armory pose, Sharps lift).
- Find WHERE he saw it first: the armory intro (F4's gate), the dock carry (F10), or Rich walking in town. Capture
  Rich in every scene he is in at `--fixed-fps 30` and run the jitter probe on each.
- Bar: **every Rich frame in the game under the F4 ceiling, not just the armory intro.** Generalize the gate to every
  scene Rich appears in (systematization). Invariant: palms still on the bars at the dock (2 cm), he still faces Lil
  Blunt. Proof: per-scene max bone angular step, before and after, in `findings/`.

### G3 The Borchardt (image1)
- His words: "I dont want this fake version even though its improved!!! I want the fucking real version". In image1
  the gun has a revolver cylinder: a real C93 has none (toggle lock, magazine in the grip).
- Files: `src/episode2/chamber/ep2_armory_gun_view.gd` `HELD` (53) and 147-181, `ep2_armory_racks.gd` 17,
  `src/episode2/extras/armory/borchardt_c93.glb` (Tripo, the "improved" one), `extras/armory/showcase/borchardt.glb`
  and `borchardt_held.glb` (the founder's own files), `extras/armory/meshy/borchardt.glb`,
  `design/ep2/armory/WEAPON_CONSISTENCY.md`, `tests/ep2_weapon_consistency_test.gd`.
- Lead: "the real version" most likely means **his own supplied model** (`showcase/borchardt.glb`, which the Tripo
  file was generated from), held in the Remington's hand at the size the weapon-consistency work fixed. Check which
  file the first-person view loads now, render all three side by side at his view, and use his. If none of the three
  is a real C93 (no cylinder), write that in `findings/G3.md` with the board and add the question to
  `findings/founder_questions.md`; do not invent a fourth model.
- Bar: **the first-person gun, the rack, the stranger's draw and the drop are one file**, a real C93 silhouette (no
  cylinder), at the consistency size. Invariant: `ep2_weapon_consistency_test` passes. Proof: an A/B board beside
  image1 at his view.

### G4 Rich + Utah speak once they hold the Shipment
- F10 made them carry, set it down, turn, THEN speak. He now says they are "delayed": they should start speaking once
  they hold it. This is a founder change of order, not a regression: the new rule wins.
- Files: `river_cover.gd` 143-153 (the F10 comment, `LINE_GAP`), `_tick_dock` 2868-2897, `_tick_carry`, `_lines_said`,
  `line_after_carry` (215), `_hand_off_line`; gate `tests/ep2_day88_dock_test.gd` pins the old order.
- Bar: **Rich's first word within 0.3 s of both of his palms landing on the bar** (palm contact as the F10 gate
  measures it), Utah's after his with `LINE_GAP`, both while carrying; 0 s of silence between "both hold it" and the
  first line. Invariant: no subtitles (`ep2_no_subtitles_test`), the carry still reaches the door, palms still under
  2 cm. Proof: change `ep2_day88_dock_test` to assert the new intent (say so in the commit) and log the timestamps.

### G5 / G6 / G7 the horse, the world at the mount, the road after it
See `.claude/skills/ep2-one-horse-one-world/SKILL.md`. That skill carries the files, the leads and the bars.

### G8 A far bear only dies up close
See `.claude/skills/ep2-shot-truth/SKILL.md` (the "far hit" half).

### G9 Bears
See `.claude/skills/ep2-vicious-bears/SKILL.md`.

### G10 Hammer's men
See `.claude/skills/ep2-hammer-pursuit/SKILL.md`, and `ep2-shot-truth` for the rock.

## Done means (per item)

- Reproduced first, on the real play path (`Ep2SessionRoot` + `Ep2Playtest`, never a hand-assembled room), with a
  capture or a probe number in `findings/G<n>.md`.
- A gate that fails on the old build and passes now, **pinned in `.github/workflows/export-game.yml`**, mutation-checked.
- A before/after board at his view (beside image1 for G3).
- Shipped (`ep2-ship-gate-traps`, then `always-ship-live`): "Deploy to itch.io via butler" green and its log line
  `Pushed to https://youngstunners88.itch.io/smokerealm`. STATUS.md entry "not founder-verified", this table updated,
  the vault log (`GM Game/Work Log/<date>.md`).
