# Gold jacket: Renegade hands it over, Lil Blunt wears it from then on

Identity: builder on branch `claude/gold-jacket-20270102`. Follow `CLAUDE.md`, `src/episode2/CONTEXT.md`, the matching `.claude/ROUTING.md` rows (search: sleeve, arms,
viewmodel, renegade, auction, heist) and `ep2-world-common-sense`. Start with `python3 scripts/ship.py job`.

## Task
1. **The handover (changed: this replaces the earlier version).** When play comes back after the heist film, Renegade must not repeat the film: no
   "they took the pot", no "somebody stop them", no "fetch the Sheriff". The film has already said it. Remove `WOUND_LINE`, and the lines in `AFTER_LINES`
   that say the same again, from `ep2_heist_aftermath.gd`, with their recorded takes, gestures, lip tracks and test pins. Jack Hammer's "Drive!" stays.
   Instead Renegade takes off the golden coat, hands it to Lil Blunt and speaks about the coat: Hammer's men will now be shooting at him with machine
   guns, and it will protect him, not from everything but enough to ride through it. One or two short spoken lines, for example: "Take my coat. They'll
   turn those machine guns on you now." / "It won't stop it all. It'll keep you riding." A scuffed bullet mark shows that it has already held once.
   He cannot start the chase without the coat: a player who rushes to the horse is handed it on the way or at the rail, quickly. Never a trap, and never a long wait.
   No new recorded voice yet: captions through the normal speech path, with the exact final lines in `HANDOFF.md` so that the takes can be recorded.
2. **Lil Blunt wears it from then on.** One persistent story flag, off before the handover, on after it, kept through every later room, room change,
   death/retry, mount, Continue and save/load. A new game starts without it. Jumping straight to a later room with the playtest warp gives the state
   that the story would have at that point.
3. **First person, all nine equipped views**: Winchester 1886, golden Remington, Winchester 1887 coach gun, MP18, golden Thompson, Borchardt,
   Sharps, bear bow, pickaxe; plus the empty-hand, rein and push views. Gold cloth replaces only the exposed green sleeve behind the bracer.
4. **Third person**: every world model of Lil Blunt shown after the handover (ride, later films made in the engine, reflections or shadows if any)
   wears the same coat. Renegade is seen without the coat afterwards, in the costume that was under it.

## Context
- Pictures in this folder are the look to match, not textures to paste: `winchester_1886.jpg` is the agreed target, `board.jpg` all nine views,
  `bergmann_mp18_sleeve_detail.jpg` the clearest cuff, `renegade_gold_coat.jpg` the coat itself. Same cuff shape, white shirt edge, medallion
  scale, warm metallic cloth and quiet scrollwork in every view.
- First-person arms: `src/episode2/chamber/ep2_lil_blunt_arms.gd`, `ep2_view_hands.gd` (`SLEEVE_GREEN`), `ep2_viewmodel.gd`, `ep2_bow_view.gd`,
  `ep2_push_arms.gd`, `ep2_pick_display.gd`. Capture scene: `tools/ep2_shots/held_weapons_shot.tscn`.
- Renegade: `src/episode2/extras/folk/renegade.glb`. Auction and chase room: `src/episode2/chamber/auction_road.gd`.

## The coat protects him (new)
With the coat on, a bullet costs one twentieth of a heart; without it, a whole heart as before. The chase session builds this: the rule
`Ep2ArmoryState.bullet_cost()`, part-filled hearts in `ep2_fps_hud.gd`, the hits in the chase and in every other room where he can be shot.
Do not build any of it here. You own the flag `gold_coat`, the handover, the coat's look and the world models. The comment on the flag that says the
coat "stops nothing" is no longer true: reword it.

## Working beside the chase build
Branch `claude/hammer-chase-variety-20270102` is being finished by another session at the same time. It owns `ep2_elite_ride.gd`, `ep2_gang_wagon.gd`,
`ep2_ride_gun.gd`, `tests/ep2_hammer_chase_variety_test.*`, and in `auction_road.gd` the functions `_ready_gang`, `_tick_film`, `_on_heist_film_finished`,
`_remount`, `_on_beat_entered`. Read that branch before you touch `auction_road.gd`. Do not edit those files or functions. Put the handover in its own new
script and the coat in its own new costume script; `auction_road.gd` gets one or two hook lines only. If you need more than that, push what you have
and write the exact lines you need in `HANDOFF.md` in this folder; the other session will place them.

## Constraints
- Gloves, leaf bracers, hands, silhouette, weapons, their grips, poses and animations stay pixel-for-pixel the same. Never replace a weapon or rig.
- Already filmed story facts stay. No purchases, no paid generation, no third-party accounts.
- Build the cloth in the engine or Blender from what is in the repo. New art goes in `src/episode2/extras/`, textures lossy. Both packs stay under
  199,229,440 bytes; report the room left. If a recorded voice line cannot be made with what the repo already allows, use a subtitle and say so.
- Godot 4.3 only. Never weaken a gate. Never push to master.

## Done
- A test covers: flag off/on, handover reached by a slow and by a rushing player, all equipped views gold after and green before, Continue and
  save/load, Renegade without the coat. Registered in `.github/workflows/export-game.yml` with its exact check count.
- Captures from the player's camera at hip and aim for all nine views, before/after, plus the handover and one ride view, in this folder as one or two
  compact sheets, looked at and compared with the references.
- Work in steps that can each be pushed: (a) coat on the first-person arms behind the flag, (b) flag and persistence, (c) handover, (d) world models.
  Push after each. When all gates pass: `STATUS.md`, routing row, `python3 scripts/ship.py ready`. Say "live" only after the itch deploy is proven.
- Last line of the report: implemented | tested | deployed | public gameplay observed/not observed | unresolved.