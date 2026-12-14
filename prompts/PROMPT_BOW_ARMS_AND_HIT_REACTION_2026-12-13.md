# Build session: the bow arms hold together (H11, bow half) + Lil Blunt reacts when he is shot (H14)

Two founder items, one session, one commit each. Founder's words (2026-12-12, `docs/founder-feedback/2026-12-12_fix_the_shit_3/FIX_THE_SHIT_3.md`):
"I want Lil Blunt's arms to be proper when he hold the bow and arrow ... The poles on his arms are unacceptable." And 2026-12-13:
**"Lil Blunt needs to respond to getting shot whether it is by bears or anyone."**

Read first: `CLAUDE.md` (common-sense rule, ship rules), `prompts/PROMPT_AUDIT_H9_H11_HANDOFF_2026-12-13.md` (where H11 was left),
skills `ep2-founder-bow`, `ep2-prop-contact-animation`, `ep2-spatial-fit-proof`, `ep2-rifle-always-visible`, `ep2-hit-reaction-logic`,
`ep2-world-common-sense`, `ep2-voice-barks`, `see-it-yourself`. The push half of H11 (`logans_lake.gd` cargo hands) is NOT this session.

---

## Part 1: the bow arms are one coherent hold (H11)

### What is on screen now (measured, not guessed)
Capture `docs/captures/audit-2026-12-13/H11/h11_bow_arm_pole_now.jpg` (`tools/ep2_shots/bow_vm_shot.tscn`, frames hip / draw 1/3 / full / loose):
- **Hip and early draw:** the bow arm is a long, thin, straight, flat-green cylinder from the bottom-right corner up to the glove. No elbow,
  no upper arm, no shoulder; it reads as a stick holding a bow. That is the "pole".
- **Full draw:** better only because most of the tube is off-screen; the string hand floats beside the riser with a separate short cuff stump
  that does not connect to anything.
- The two arms do not belong to one body: different lengths, different exit points, no shared shoulder line.

### Carriers (in code)
- `tools/ep2_blender/build_founder_bow.py` section 5b grows a straight tapered tube from the Tripo sleeve's flat cut along the arm's own axis.
- `src/episode2/chamber/ep2_bow_view.gd`: `make_founder()` (~l.104, canted ~50 deg), `_founder_forearm()` (~l.182, string hand),
  `_founder_bow_sleeve()` (~l.197, bow arm, `BOW_SLEEVE_BACK`), `sleeve_mesh()` (~l.275: one straight extrusion, no joint),
  `_pose_founder()` (~l.375: the string hand only exists from 30-50 % draw, so the hold has no right arm at rest).

### Target: a coherent hold (one body, two arms, every frame)
The rifle's arms are the standard the founder has not complained about: reuse their construction, not a third sleeve style.
1. **Two-segment arms with an elbow.** Each arm = forearm + upper arm meeting at an elbow joint, solved by a tiny 2-bone IK
   (shoulder anchor fixed in camera space, hand target = glove on the grip / fingers on the string, elbow pole hint down-and-out).
   The sleeve is skinned or rebuilt per frame along the two segments with a rounded elbow; never one straight tube.
2. **Shared shoulders.** Left shoulder anchor ~(-0.20, -0.32, +0.05) and right ~(+0.20, -0.32, +0.05) in camera space (start values,
   measure against the Winchester arms' exit points and match them). Both upper arms leave the frame at the bottom edge at a natural
   angle (30-60 deg from vertical), never from the corner pixel along the screen diagonal.
3. **Bow arm:** near-straight but not locked (elbow 160-175 deg), rotated so the inner elbow faces down-right (a real archer's hold, keeps
   the forearm out of the string path). Bracer stays on the forearm.
4. **String hand present in all phases:** at rest it lies on the arrow nock / string at low tension (hand relaxed, elbow low); on draw the
   elbow rises and travels back to anchor near the jaw (elbow at or slightly above arrow height at full draw); on loose the fingers open,
   the hand flies back 5-8 cm and drops, then returns to nock. No hand popping in at 30 %: if the near plane cuts the forearm, move the
   anchor/camera cant, do not hide the hand.
5. **Same cloth, same green, same cuffs** on both arms (keep the 2026-11-14 leafy-green mottle and leather cuff), elbows with a fold.
6. Keep the bow's own canted read, the GM logo, the limb `draw` blend shape, the string, the arrow and the selector icons unchanged
   (`render_weapon_icons.py` must not need a re-render; if it does, re-render and run `ep2_weapon_icons_test`).

### Proof (done = all of these)
- `ep2-spatial-fit-proof` numbers per phase (rest, 1/3, 2/3, full, loose, re-nock): glove-to-grip and fingers-to-string gaps <= 1 cm, elbow angle
  in range, no vertex nearer than the near plane, both arm exit points on the bottom edge and within 15 % of the Winchester's.
- New capture board `docs/captures/bow-arms-2026-12-13/` from the real renderer: the same four frames as the H11 capture plus re-nock and a
  walking/strafing bob frame, before vs after on one board. Look at it yourself (`see-it-yourself`) before saying anything.
- A gate in `tests/ep2_bow_test.gd` (move, do not delete, existing asserts): every phase has BOTH arms present, each arm has an elbow node
  with angle in range, no arm segment longer than its anatomical length (catches the tube coming back). Mutation-check it: put the
  straight `sleeve_mesh` back and see the gate fail.
- Hip-fire and the bow on a phone (`ep2-mobile-touch`) still frame correctly at 19.5:9 and 4:3.

---

## Part 2: Lil Blunt reacts when he is shot or hit (H14, new)

### What happens now (measured)
Every hurt path is the same three things: `Ep2FpsHud.hurt()` (a 0.55 s red-orange screen flash), `_sfx("damage")`, one heart off.
Only `woods_quad.gd::_hurt` adds a voice (`vo_hurt`). Nothing moves: no camera kick, no viewmodel jolt, no sense of where it came from.
Being shot by a rider at 60 m, clawed by a bear and hit by an arrow all look identical and mild. The hurt paths:
- `river_cover.gd::_hurt_player(from)` (~l.3041): ridge watcher rifles (~l.2054, `w["muzzle"]`), bear swipe (~l.2484, no `from`),
  bear arrows (~l.2551, `ar["from"]`), Hammer's mounted men (~l.2622, `folk` position).
- `lake_trail.gd::_hurt_player()` (~l.1749), `woods_quad.gd::_hurt(cause)` (~l.2958), `smelting_facility.gd` (~l.1135),
  `miner_shaft.gd` (~l.281), `runner_graybox.gd` (~l.488), Logan's draw in `logans_lake.gd::_tick_logan_draw` (already a scripted fall;
  leave it, but route its hit through the same reaction for the first frames).
- `auction_road.gd` and `gold_town.gd` override `_on_player_shot` but have no hurt path: if anyone can shoot him there (Hammer's men on the
  road, a duel loss), wire them in too. Search `_health -=` / `.hurt()` again before starting; the list must be complete.

### Target: one shared reaction, scaled by cause, used by every room
Build `Ep2HitReaction` (new, `src/episode2/chamber/ep2_hit_reaction.gd`) owned by `Ep2Interlude` (`interlude_base.gd`) and called by every
hurt path with `(cause: String, from: Vector3 = INF)`; causes at least `bullet`, `arrow`, `claw`, `blunt`. Each hit gives, together:
1. **Camera kick away from the source:** pitch up + yaw away from `from` (bullet 3-5 deg, arrow 2-3 deg, claw 6-9 deg with a sideways roll),
   critically damped spring back over 0.25-0.4 s. It is added on top of look input, never steals the aim for longer than the spring.
2. **Viewmodel jolt:** the held weapon (rifle, revolver, bow, Gatling) drops and twists 4-8 cm, then recovers; a bow draw in progress is
   spoiled (arrow stays nocked, draw resets) on a bullet or claw, kept on an arrow graze. The weapon never leaves his hands (`ep2-rifle-always-visible`).
3. **Where it came from:** a short red directional arc on the HUD edge pointing at `from` (2D, fades in 0.8 s); no arc when `from` is INF.
4. **His voice:** a grunt from `vo_hurt`, `vo_hurt_2`, `vo_hurt_3` (`src/assets/sounds/voice/`), rotated so the same take never plays twice in a
   row, rate-limited (one per 1.2 s) and ducked under nothing (it is short). Keep the woods' road line from Inferno.
5. **Impact sound by cause:** bullet thud / arrow thunk / claw swipe (existing SFX first; `ep2-voice-barks` / `game-audio-forge` for gaps).
6. **Body:** a 0.15-0.25 s stagger (move speed x0.4, no sprint) on bullet and claw; a claw also shoves him 0.6-1.0 m away from the bear
   (`Ep2ShotLine`/`ep2-shot-truth` collision rules: never through a wall or off the ridge edge). On the horse: the horse flinches instead of him
   staggering (`lake_trail._hurt_horse` path stays separate).
7. **Last heart:** the existing fail / `_auto_bud_revive` / `_downed` logic is unchanged; the reaction plays first so the death is readable.
8. Low health (1 heart): the screen edge keeps a faint pulse and his breathing is heard until healed (Chill Bud) - common sense, not a bar.

Constraints: no change to damage numbers, invulnerability windows, hit chances or fail rules (H12 ridge pacing is a separate item).
Blocked shots (`_wall_blocks`, `_in_cover`) give a near-miss instead: a dust puff / crack and a smaller 1 deg kick, no heart, no grunt.

### Proof (done = all of these)
- `tests/ep2_hit_reaction_test.gd`: for every hurt path above, a hit calls the reaction (count the call sites; a new `_health -=` without
  it fails the gate), the camera returns within 0.4 s, the weapon is still held, the grunt does not repeat back-to-back, a blocked shot gives
  no heart loss and no grunt. Mutation-check: remove the call in one room, see it fail.
- A short real-renderer capture (`game-film-proof`) of being hit by a ridge rifle, a bear arrow and a bear claw: frames show the kick, the
  arc pointing the right way and the recovery. Look at it yourself.

---

## Ship rules
One commit for Part 1, one for Part 2. STATUS.md newest first, marked "not founder-verified". `scripts/ship-to-master.sh`. Say LIVE only after
master CI + butler + `node scripts/live-itch-probe.mjs --extras` shows the BUILD tag. Log in the `GM Game/` vault as usual.
