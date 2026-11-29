# New Fixes 2026-11-29 — Session B of 3: characters, rigs, hands, spatial fit

You are fixing part of the founder's "New Fixes" report. Sessions A (rollback, economy, hits, text, audio, video)
and C (town buildings, routes, auction) run in parallel on their own branches. **Do only the items below.**

## Before you start
1. `git fetch origin master && git merge origin/master`. Read `CLAUDE.md`, then
   `.claude/context-manifests/default.md`. Load only what each item names.
2. Read `docs/founder-feedback/2026-11-29_new_fixes.md` and look at the images in
   `docs/founder-feedback/2026-11-29_new_fixes/`. The founder's tone is angry because several of these are repeats.
   Every fix must be **measured and captured**, never only reasoned about.
3. Skills for every item: `ep2-world-common-sense`, `see-it-yourself`, `ep2-character-performance` (plus its
   `ep2-prop-contact-animation`, `ep2-rest-aware-retargeting` and `ep2-character-motion-qa` components), and
   `ep2-npc-reality-awareness`.
4. **Shipped check (done 2026-11-29):** all branch work up to today is already on master, so these bugs are in master.
   One exception is B10: the floating fern fix in `ad74e89` was deploying in CI run 46233270119 when this brief was
   written. Confirm it went live before you start that item.

## Item 0 first: build the spatial-fit skill and probe (founder demanded this)
Founder: "Create a skill that prevents you from making these stupid spatial mistakes ... the playwright agent should
detect this and make you make adjustments."
- Create `.claude/skills/ep2-spatial-fit-proof/SKILL.md` and a probe that measures, not eyeballs, these checks:
  - **Containment:** an actor's AABB lies inside its enclosure (lift cage, seat, saddle, quad seat, bed, doorway
    clearance).
  - **Ground contact:** each foot or hoof bone is within ±3 cm of a downward ray hit on the floor or terrain; for a
    lying body, its torso.
  - **Interpenetration:** actor capsules and meshes do not overlap other actors, walls or props.
  - **Hand-to-prop contact:** each hand bone is within a tolerance of its grip marker on the rifle, the handlebars,
    the reins or an instrument.
- Run it in headless Godot over every story beat that places an actor. Run it in the browser through the existing
  Playwright harness (`scripts/lib/pw.mjs`, `window.__gm`, `gm-game-touch-flow-verification`). A failure prints the
  actor, the beat and the error in cm, and fails the gate. Add it to CI.
- Use this probe to prove every item below.

## Items

### B1. Inferno holds his gun wrong, and "Inferno is absolutely trash" (image01, image02)
He carries the rifle loose at the hip, and his hands do not hold it.
- Files: `src/episode2/actors/ep2_bull_hero.gd`, `ep2_bull_hip_fire.gd`, `ep2_bull_rest_arm.gd`. Skills:
  `ep2-bull-props-visible`, `ep2-bull-repose-hero`, `ep2-bull-rest-pose`.
- He needs a proper two-handed grip: the right hand on the wrist of the stock with a finger by the trigger guard, the
  left hand on the fore-end. Do this in the carry, idle, walk and fire poses. Use IK targets on grip markers.
- If the rig or model cannot do this, re-rig it in Blender (`blender-character-rigging`) or regenerate it
  (`ep2-gpu-character-regenerate`). Report which route you took and why.

### B2. Inferno does not hold the handlebars while he drives (image03)
"I think you need to really rig this character better." Pin both hands to the quad's grips with IK for the whole
ride, including steering lean. Prove it with the hand-contact check. Files: `woods_quad.gd` (the ride) and
`ep2_town_quad.gd` (the town quad).

### B3. Inferno and Lil Blunt walk through each other at the elevator doorway
This doorway "is still extremely buggy". Files: `smelting_facility.gd` (`portal_*`), `mine_lift.gd`
(`portal_begin/view`), `ep2_session_root.gd` (`_drive_portal`). Skill: `ep2-open-door-portal`.
- The two characters must not overlap. One waits, or steps aside, or they go through in order.
- The interpenetration check must stay at 0 cm for the whole walk-through. Test it both ways: with the player
  leading and with Inferno leading.

### B4. Inferno stands partly outside the lift (image02)
Place him fully inside the cage for the whole ride, using the containment check. Then sweep every other place where
an actor is put inside something: the lift, the quad seat, the saddles, the surrey benches, the saloon chairs.

### B5. People float, bodies do not touch the ground, some people walk in the air (image13)
- Snap every Episode 2 NPC to the ground each frame with a downward ray, covering porch boards and steps as well as
  terrain.
- Corpses settle onto the ground with their torso in contact.
- Covers `ep2_town_people.gd`, the bandits and bodies, and the stockpile workers.

### B6. Rich still moves erratically (image12)
"His movements are shit and unusual." Measure joint angular velocity over a 10 s capture to find the jitter. Likely
causes are a per-frame look-at fighting the animation, blend thrash, or retarget noise. File:
`src/episode2/actors/ep2_rich_joint.gd`. Skills: `ep2-armory-npc-autonomy`, `ep2-character-motion-qa`. Fix the
cause; do not damp the symptom. Show the before and after numbers.

### B7. Arm movement for the bartender and the duel opponent
- The bartender (image06; the saloon in `gold_town.gd`) needs real arm work: wipe the bar, pour, set down a glass,
  lean on the bar.
- The man Lil Blunt faces in the duel (`ep2-quickdraw-duel`) needs better arm motion: hand hovering over the holster,
  the draw, the recoil, the fall.
- Keep any contact with a prop honest: the hand is on the glass or the gun.

### B8. The horse must walk INTO the water to drink (image14)
`src/episode2/chamber/logans_lake.gd` ~L61-68 sets `HORSE_DRINK` as "forefeet on the bank, muzzle over the
shallows". The founder wants the horse in the water. Walk it in until its front legs stand in the shallows, then
lower its head until the muzzle touches the surface. Add ripples where the hooves and muzzle meet the water. It must
stay mountable (E) and must not spoil the lake water shader. Skill: `ep2-lake-trail-residuals`.

### B9. The hands on the Sharps look awful (image15)
Fix the first-person hands on the Sharps 1874: the right hand round the wrist, the left hand under the fore-end, no
floating fingers. Use the same check on every gun in the selector. Files: `src/episode2/chamber/ep2_armory_gun_view.gd`
(`HELD`), `ep2_viewmodel.gd`. Read `design/ep2/armory/WEAPON_CONSISTENCY.md`, then run
`tools/ep2_shots/weapon_consistency_shot.tscn` and `sharps_scope_shot.tscn`.

### B10. Leaves hover in the forest
Today's `ad74e89` removed the fern floating in the lift shaft. After that build is live, check the woods floor and the
road for any leaves or foliage that still hover. Snap all scattered foliage to the ground with the ground-contact
check. File: the scatter in `woods_quad.gd`, which stays inside the prebuild frame budget (`ep2-prebuild-frame-budget`).

## Done means
Each item has a before and after capture plus a spatial-fit probe result with numbers. The probe runs in CI. Also:
STATUS.md entry, vault log entry, `scripts/ship-to-master.sh`, and a proven master deploy before you say "live".
Files you share with A and C: `woods_quad.gd`, `gold_town.gd`. Merge master before shipping, and keep both sides on
any conflict.
