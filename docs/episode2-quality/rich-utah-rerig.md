# Episode 2: Rich and Utah replacement

Local branch `codex/rich-utah-rerig`, based on `f96e8fd3`. Not deployed and not founder-verified.

## Provenance and scope

| Character | Founder source | Source → game triangles | Joints | Clips | Game GLB bytes |
|---|---|---:|---:|---:|---:|
| Rich | `New Rich.glb` | 4,998,572 → 30,041 | 65 | 14 | 1,753,040 |
| Utah | `new Utah.glb` | 4,919,704 → 23,609 | 65 | 16 | 1,628,688 |

- Utah: the entire replacement model uses the founder mesh and texture maps; shoulders, elbows, wrists, feet, and individual fingers were fitted to the existing Mixamo-named game skeleton.
- Rich: the founder body and outfit are retained. Mesh sections found that neighboring fingers shared geometry, so the fused hands were replaced with separately articulated wrist-to-finger topology from the locally installed MPFB2 MakeHuman HM08 base asset, licensed CC0. Its mesh header identifies the September 2020 CC0 release. Only the hand geometry is used; no MPFB2 code or third-party animations are embedded. Colors are sampled from the founder texture and baked into the hand surfaces; shoulders blend continuously into the sleeves, and head accessories stay rigid.
- Both: meshoptimizer via the safe wrapper, Blender 5.2.2, and game-compatible texture downsizing. Bone names and original clip names are compared before installation. Scratch sources, renders, and editable Blender files are kept outside the repository.
- Runtime: the replacement Rich already faces the game’s normal forward direction. Removed only the Rich exception from `SIDEWAYS_EXPORTS`. The held pose keeps both wrists on a shared prop frame while leaving visible bend in both elbows, without retiming the sequence. The lid clears his new head/hat hull and closes at lower peak speed within the same stage window. His smoke anchor uses the new mouth prop. The existing regression counts the settled elbow angle as well as contact and frame-to-frame movement.
- Prior references: [G2](../founder-feedback/2026-12-09_fix_the_shit_2/findings/G2_round2.md) traced distinct walking, hand-over, and put-back animation transitions; [H10](../founder-feedback/2026-12-12_fix_the_shit_3/findings/WAVE_B.md#h10-rich-is-still-spastic-the-way-he-holds-the-rifle-4th-time) recorded the solved support-hand slide and the remaining nearly straight elbow.

## SHA-256
- `New Rich.glb`: `81add926d7e7566d57685f319bedece161619bc3ab758453fa852565d392094d`
- `new Utah.glb`: `6017655d712b182650b7d9b9bac2cfd8d841f62a69f18c2426eeecbaac0ec21f`

## Verification evidence

- Utah: all 16 named clips and all 65 joints decoded from the optimized asset. The two-story Armory and its introduction passed. In the Utah crank run: 2,025 tracking samples, printed maximum crank wrist shortfall 0.000 m. The Day 88 shipment carry also passed with both replacements.
- Rich: all 14 named clips and all 65 joints retained. The grip regression passed 253 checks. The held-portion test sampled 1,121 frames: both wrists within 0.7 cm, largest elbow bend angle 151°. The original 175° counter hold is documented in H10.
- The optimized streamed extras pack measured 188,245,376 → 189,167,072 bytes (179.52 → 180.40 MiB); limit 199,229,440 bytes (190 MiB).
- Five checkpoints of each retained clip were rendered in Blender. Review sheets and editable `.blend` files are in the local SmokeRealm-mocap rerig workspace, not in the game pack. The rendered Armory images use Godot 4.3 Compatibility. No public or founder verification is claimed.
- After the last blend adjustment, the whole-town motion regression passed all 22 checks. The scoped Armory jitter regression passed after the lid fix.

## Day 88 river dock follow-up

- The wider dock regression initially caught a left-arm jump on both replacement rigs while they approached the crane. Both jumped at the same phase of the imported `Walk` clip, before either touched the crate. Extending the idle crossfade did not remove it. The dock now uses the same locally generated planted gait as the Armory for the replacement rigs; fallback models still use their existing walk.
- Godot 4.3, real 30 fps pose samples: all eight upper-arm and forearm bones passed the per-frame limits. All four palm centers stayed within 5 mm of their bail bars across the 378-frame carry. Rich speaks on first contact; Utah speaks during the carry. The handoff, crane and warehouse receipt complete.
- Player-camera captures span hook contact, lift, both hands on the crate, carry and receipt. The dock evidence is saved alongside the editable rigs in the local SmokeRealm-mocap `rerig/gameplay-review/day88-dock/` folder. This was a local handoff replay, not a founder playtest.

## Armory shoulder follow-up

- The expanded town gate now covers both upper arms and both forearms. It caught a 5.3 cm movement of Rich’s left shoulder in one frame while turning back from the case. Letting his torso straighten once the prop clears the case, rather than waiting for the lid clearance to force the correction, reduced the largest left shoulder step in the intro to 3.3 cm. The stage durations and hold targets are unchanged.
- The expanded whole-town gate passed all 22 checks. The focused jitter test passed for both arms and kept 4.3 cm of clearance at the hat and lid. The 253 grip checks and seven sustained hold checks passed; both wrists stayed within 0.7 cm over 1,121 held frames.
- Godot player-camera stills of the corrected lift and hold are saved with the local rig review, under `rerig/gameplay-review/armory-final/`. All 30 clips were compared by name and sampled in Blender; the scripted Godot captures cover the key interactions, not each complete source clip.
