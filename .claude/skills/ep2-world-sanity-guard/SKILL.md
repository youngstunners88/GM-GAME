---
name: ep2-world-sanity-guard
description: The founder's "intelligence skill that prevents this kind of stupidity" (FIX THE SHIT 5, 2026-12-15). A pre-ship checklist of the five world conventions the founder has had to repeat round after round - the world behind him never changes, no character walks through another or through a prop, nobody talks about something that is not there, nothing heavy happens during a conversation or a hand-over, and reactions are immediate. Use BEFORE calling any Episode 2 room, hand-over, NPC line, route or prebuild done, and whenever the founder says "I told you", "again and again", "the same thing", "convention", "stupid", "glitch", "pause", "walks through", "the path changed", "delayed".
---

# World sanity guard

The founder (2026-12-15, after four rounds): "What the fuck must i tell you the same thing again and again!!!!!!! Why are you altering the
convention of the world!!!!! ... Create an intelligence skill that prevents this kind of stupidity!!!!"

Every item below was a founder report that came back after being "fixed". Each one has a probe or a gate. **Run the probe, read its
numbers, and look at a real capture before you say a room is done.** A passing unit test of the code you just wrote is not evidence
that the world behaves.

## The five conventions

| # | Convention | How it was broken | The probe that catches it |
|---|---|---|---|
| 1 | **The world behind him never changes.** Turn round anywhere: what you just rode or walked through is still there, the same. | Riding into Logan's Lake hid and parked the trail; the lake room drew nothing of it, so the road and the firs vanished behind him (K8). Before: the ridge (H), the auction road (F9), Dude's yard (J13). | Render a look-round on BOTH sides of every hand-over: `tools/ep2_shots/lake_seamless_probe.tscn -- render=1 sweep=1`, `fix5_trail_back_shot.tscn`. The rule in code: the room you leave LENDS its visuals to the room you enter (`adopt_trail`, `adopt_lake`, `lend_lake`, `adopt_departure`) and gets them back on the way out (`return_trail`, `return_lake`). Never a copy, never nothing. Also `.claude/skills/ep2-world-is-one-place/SKILL.md`. |
| 2 | **Nobody walks through anybody or anything.** Characters, horses, bears, crates, stoves, his own seat. | Inferno walked through his own seat crate and the stable horse; bears walked through Lil Blunt (K2). | `Ep2Actor` has solid bodies: give every walker `obstacles` (the room's blocker circles) and `bodies` (people, the player), and `body_radius`. Gate: `tests/ep2_fix5_solid_bodies_test.tscn`. Any NEW prop a character can reach must be added to the room's blockers in the same commit. |
| 3 | **Nobody talks about something that is not there.** | He arrived at the lake on foot and told the horse to drink (K8); before, Logan offered water to a horse that had died. | Every line that names a thing (horse, gun, Inferno, the Shipment) is chosen from the live state at the moment it is said, never from the script order: `LakeTrailChamber.arrival_line_id()`, Logan's `HORSE_GONE_LINE`. Grep the line's text for a noun, then find the state check that guards it. |
| 4 | **Nothing heavy happens during a conversation or a hand-over.** No frame over ~33 ms while someone is talking or as a room changes. | The Day-88 ridge began building at Logan's greeting: 60-360 ms build steps inside his first line (K8 "glitch pause at Logan"). J7/J11/H5 were the same family. | `tools/ep2_shots/lake_seamless_probe.tscn` prints every frame over 1/30 s (GAP). `tools/ep2_shots/fix5_ridge_prebuild_timing.tscn` times each prebuild step. The rule: a room's resources are READ early (a warm list: `Ep2HideoutWarm`, `Ep2RidgeWarm`) and its build is REQUESTED as soon as the previous build ends, far from any speech (`LogansLakeChamber._want_ridge_early`). |
| 5 | **Reactions are immediate.** A person reacts to Lil Blunt the moment he could see him. | The Sheriff waited until he was inside, then until the sill (J3, K4). | `tests/ep2_sheriff_greet_test.tscn` measures seconds from the doorway to the first line. Any greeting trigger is "in the doorway / in sight", never "at the counter". A greeting that locks controls freezes him outside the door: greetings never block control. |

## Before you say "done"

1. Which of the five does this change touch? (Most touch 1 or 4.)
2. Run that row's probe. Paste the number into the commit message.
3. Capture the real renderer on both sides of the change and LOOK at it (`.claude/skills/see-it-yourself/SKILL.md`).
4. If the founder reported it before, run `.claude/skills/ep2-stranded-fix-audit/SKILL.md` first: was the earlier fix live, and did it
   fix the moment he is now describing?
5. Write the honest status: IN CODE / SEEN (captured) / SHIPPED / founder-verified. Never "fixed" for something only a gate saw.
