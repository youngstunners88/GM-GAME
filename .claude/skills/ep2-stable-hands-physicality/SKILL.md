---
name: ep2-stable-hands-physicality
description: Physical, continuous work by the people at Dude's stables and anywhere a person must really touch a horse or a prop - mounting and riding in one motion, boots in stirrups, hands on reins, brushing a horse with the brush on its coat, lifting, carrying and setting down hay that stays where it is put, walking with no glide and through nobody. Also owns Dude's rebuilt face, the stable kit (saddle, bridle, bales, manger, barn) and the BuilDeFi shelter. TRIGGER on "rides awkwardly", "doesn't mount in one motion", "glides", "the hay disappears", "brush the horses", "more physicality", "Dude's face", "BuilDeFi shelter", or any new job that puts hands on something.
---

# Stable hands: bodies that touch what they work with

## The three rules
1. **An action is a pure function of one clock.** `pose(clock)` gives the same body every time, so the reverse action (dismount,
   setting down) is the same function run backward, a hand-over resumes mid-movement from one saved number, and nothing can pop.
2. **Contacts are laid over the clip, in the thing's own space.** Advance the clip, move the horse, then
   `Ep2ContactRig.begin()` and `seat / square / upright / foot / hand / look`. Horse contacts go through `Ep2HorseFrame.on("spine")`,
   so they follow its breathing, grazing and stride. A planted foot uses the ground transform, never the horse's.
3. **A prop is one object that is always somewhere.** Hay is counted: shelter store + stack + arms + manger. It changes hands on the
   frame the palms are on it, and only the horse at the manger makes it smaller, slowly.

## Where things are
| Job | File |
|---|---|
| Two-bone IK, soles, grips | `src/episode2/actors/ep2_contact_rig.gd` |
| Horse coat table, bone anchors, hoof speed | `ep2_horse_frame.gd` |
| Keyed tracks that stop dead on a repeated key | `ep2_motion_track.gd` |
| Dude: tack, reins, cinch check, mount, seat | `ep2_dude_rider.gd` |
| Stable hand: jobs, bales, brushing, path finding | `ep2_stable_hand.gd` |
| The yard, ride line, barn, shelter, collision | `src/episode2/chamber/ep2_stable_yard.gd` |
| Kit meshes | `tools/ep2_blender/build_stable_kit.py` -> `src/episode2/extras/town/stable_kit.glb` |
| Dude's face | `tools/ep2_forge/dude_face_rebuild.py` (`--check <glb>`) |

## Numbers that must agree
- Ground speed / clip natural speed = `speed_scale`. Natural speeds: Dude 1.14, stable hand 0.88, `horse_walk` 0.693 m/s. Any other ratio skates.
- Outside the yard every horse goes through `ep2_horse_gait.gd` `drive(anim, speed)`: it picks walk, long walk, trot or gallop and the rate. Never set a
  horse's `speed_scale` from your own guess of what a clip covers; `covers(clip)` knows. Gate: `ep2_horse_gait_test`.
- A capped turn slows the legs with the ground (`pace` in `Ep2TownFolk.step`).
- The ankle sits above the toe joint: pass `foot()` the direction of the SOLE; it adds the drop itself.
- Fingers curl toward `palm_normal`. A hand that looks open while "gripping" is curling backward: check the sign before the pose.
- A horse is steered (heading, capped turn, slower in the bend), backs off a rail before it turns, and stops for people.
- Trough drinkers (`Ep2HorseTroughNeck`, yard `DRINKERS`): the horse stands nose-on, body middle 0.95 m from the trough's, in `horse_stand`.
  Do not use `horse_graze` at a trough: it drops the nose between the forefeet. The neck angles, the 0.95 m and the rim height go together;
  change one and rerun the physicality test, which measures the skin against the planks and the water.

## Adding a job
1. Give it a clock and a pose function; a stand position and a facing in `post()`.
2. Ease in from where he stopped walking (`_settle`), and pose the arrival frame too, or his arms drop for one frame.
3. Put what it blocks into `obstacles`, so the planner goes round it. Leave 0.35 m between a work spot and anything solid.
4. Save its state in `snapshot()`; restore must give the same joints on the next frame.
5. Add its contact and its speed limit to `tests/ep2_stable_physicality_test.gd`.

## Prove it
- `tests/ep2_stable_physicality_test.tscn` (69 checks, about 40 s): joint jumps, boots on treads, seat, hoof speed, bristles on hair,
  brush in hand, palms on the bale, hay conserved, clearance, a hand-over in the middle of every action.
- Look: `tools/ep2_shots/stable_hands_shot.tscn` with `mode=mount | ride | hand | close | behind | trough`. The yard alone builds in seconds.
  Always crop in on hands and feet: a wide shot hid an open rein hand and a boot 8 cm above its stirrup.
- Numbers for a rider's joints: `mode=rider`.

## Tack: a ridden horse is never bare
- Any horse somebody rides, led or captured, gets `Ep2HorseTack.put_on(horse)` where the room builds it. Sale horses wear only the bridle. Any other mesh
  hung on a horse needs the meta `Ep2HorseCoat.NOT_COAT`, or the next coat is painted over it.
- The saddle of the sale has one owner at a time (`Ep2SaddleSale.owner_now`: rack, dude, blunt, horse) and the closing line waits until Dude holds it out.
  It hangs on the yard's own line with the action `horse_deal`, never on words: another deal says "That settles it" too.
- A room with a horse answers `_reins()`: `[horse, leading]` while he has hold of it, `[]` otherwise. `Ep2ReinHand` does the rest: left glove on the leather,
  gun in the right hand (`Ep2Viewmodel.one_handed`), reins over the horn while he reloads or draws the bow.
- A new gun that needs both hands goes in `Ep2OneHand`; a scanned one also needs its `LEFT_FROM` cut.
- Look: `tools/ep2_shots/mounted_reins_shot.tscn` (every gun), `stable_hands_shot.tscn` with `mode=sale`. Contact rules: skill `gm27-contact`.

## Do not
- Do not call `folk.step()` on a mounted man (it puts his feet on the floor), or freeze a rider by stepping with zero.
- Do not name a person's prop `Horse*`: the law takes it for a horse to aim at.
- Do not patch Dude's face texture. Edit `dude_face_rebuild.py` and rebuild from the original GLB.
