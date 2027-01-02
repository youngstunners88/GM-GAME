# Lil Blunt's hands and arms — design lock (founder, 2026-12-13)

Founder, in his words (FIX THE SHIT 3, H11 and the 2026-12-13 follow-ups):

> "I want Lil Blunt's arms to be proper when he hold the bow and arrow and when he pushes the shipment into the river. The poles on his
> arms are unacceptable."
> "The arms must be exactly as his forearms when it comes to the convention already set. Why are you changing the texture and thickness
> and complexion"
> "lil Blunt has never had sleeves ever!! ... For episode 2 his thick forearms are clear from the weapons he hold as he is slight leafy and
> vascular like a boss ... So just extend that text he already has"
> "The bow arms are still trash and fraudulent. He has fucking gloves that don't change."
> "That's looking much better. ... All you need is to make sure if you need to expose more of the arm that it remains consistent with the
> forearm already produced"

> 2026-12-23, on the Sharps: "the problem is really the left forearm ... i dont like that you have made his arms poles. He is strong with
> slightly vascular forearms"

**This last one replaces "constant thickness" in rule 3 for any arm that shows its length:** the forearm tapers at the bracer, swells into
muscle and draws in at the elbow, with bold raised veins and a few leaves (`Ep2LilBluntArms.grow_forearm`; the Sharps wears it). The glove
model's own ragged arm stub is cut at the bracer. Since 2026-12-24 ("Fix bow and push arms") the
bow (`grow_forearm`, straight) and the Shipment push (`bend_arm`, bent at the elbow) wear it too. The saloon dart hand and the whiskey glass
followed the same day; `grow_arm`, the old even tube, is gone.

Since 2026-12-24 (founder: "Fix") the weapons scanned with the hands on them (Winchester 1886, 1887, MP18, Thompson) wear it too:
`tools/ep2_forge/part_scan_arm.py` gives the scan's own arm stub its own surface, first person leaves that out, and
`Ep2LilBluntArms.grow_on_scan` grows his arm from under the glove's cuff through the bracer (`SCAN_ARMS`: circles fitted to the scan). A replaced
model goes through `olive_gloves.py`, then `part_scan_arm.py`; the Winchester 1886 then through `winchester_1886_hold.py` (leaf on its bracer, thumb seen when aimed; gate `tests/ep2_weapon_details_test.tscn`). Gate: `tests/ep2_long_gun_arms_test.tscn`.

Glove colour, 2026-12-24. Asked which glove colour Lil Blunt should wear on every weapon, he answered:

> "Olive gloves everywhere"

His bow pictures show dark brown gloves; this decision outranks them. The olive is the one in `refs/founder_borchardt_glove_forearm.jpg`.

## References (his, in `refs/`)

| File | What it fixes |
|---|---|
| `refs/founder_borchardt_glove_forearm.jpg` | **THE first-person standard.** Dark olive leather glove, brown leather bracer with brass studs and the round brass leaf medallion, then his bare forearm: thick, green, leafy, veined. |
| `refs/founder_sharps_hold_behind.jpg`, `refs/founder_sharps_hold_left.jpg` | **How he holds the Sharps, and THE forearm** (2026-12-23): strong, tapered, a few thick forked veins, a mossy strip, a big leaf; leaves by the bottom-left corner. `refs/forearm_front_from_founder_refs.jpg` is that forearm drawn whole from these pictures (drawn by an image model from his pictures), the source `tools/ep2_forge/bake_forearm.py` bakes. |
| `refs/founder_archery_full_draw.jpg`, `refs/founder_archery_motion_frames.jpg`, `refs/founder_bow_hold_still.jpg` | **How he holds the bow** (founder 2026-12-13): left arm straight and braced from the bottom-left corner, bow near upright, arrow on the left fist, right fingers hooked on the string at the cheek, right arm out of frame behind the hand. |
| `refs/founder_lil_blunt_pixel_gun.jpg`, `refs/founder_lil_blunt_pixel_stand.jpg` | Episode 1 canon: bare muscular green leafy arms, brown gloves with a cuff. **No sleeves, ever.** |

## The rules

1. **One pair of gloves, never changed.** Every first-person pose (rifle, Remington, Borchardt, Sharps, Gatling, bow, the Shipment push,
   anything new) wears the SAME glove + bracer: `lil_blunt_gun_hand.glb` (`Ep2Extras.GUN_HAND`), its left hand built by
   `Ep2ArmoryGunView.left_hand` (mirrored geometry, the same material resources). Do not use a model's own Tripo gloves, re-tint a glove for
   one pose, or make a new glove mesh. **The bow's `RightHand` and `BowArm` gloves from the medieval-bow GLB are not his and must not be shown.**
   **Weapons whose own scan includes the hands** (Winchester 1886, Winchester 1887, MP18, Thompson, the pickaxe) keep their scanned grip, and
   their gloves wear this glove's leather: `tools/ep2_forge/olive_gloves.py` finds the glove, measures the leather on `lil_blunt_gun_hand.glb`
   and gives the glove that colour, roughness and metal (surface `LilBluntGlove`, which no gilding or polishing pass may touch).
   **One size:** the view of such a gun carries `reach` (`Ep2ArmoryGunView.MESHY_ANCHORS`, `Ep2ViewHands.FOUNDER_REACH`): it is drawn that much
   larger about his eye, so its gloves are his size and the aim does not move. Gate: `tests/ep2_held_grip_test.tscn`.
   Never pick a glove colour by eye. A replaced model goes through the tool again. Gate: `tests/ep2_olive_gloves_test.tscn` (every weapon).
2. **No sleeves.** Past the bracer he is bare forearm. Never `sleeve_mesh` / `ForearmCloth` / `FOREARM_CLOTH` / the build's `SleeveCloth` on
   his arms. (They are legacy: the rifle/Sharps `sleeve: true` hands and the bow still use them — see "Known violators".)
3. **The forearm is his own texture, extended.** Past the glove's cut the arm is grown from his own forearm skin:
   `src/episode2/assets/lil_blunt_forearm_skin_{albedo,normal}.png`, baked by `tools/ep2_forge/bake_forearm_skin.gd` from the gun hand's own
   atlas (the leafy, veined island; every texel is his, mirrored only to tile). Same thickness as the forearm at the cut (measured, not
   guessed), no flare, no folds, no colour change, no tone pass of its own.
4. **Arms are posed as a person's arms are, never as a pole.** The BOW arm is straight and braced (it leaves the bottom-left corner); the DRAW
   arm is out of frame behind the hand ("The motion is straight up point with the left arm as it braces forward while the right arm extends
   backward out of frame" - founder 2026-12-13). Arms that bend in life (the Shipment push) bend.
   Work order for the bow: `prompts/PROMPT_BOW_ARMS_COHERENT_HOLD_2026-12-13.md`.
   Earlier wording, kept for the push: **Arms bend.** Forearm a hand and a half long, an elbow, the upper arm toward his shoulder, leaving the frame. Never a straight tube
   from the glove to the corner of the frame (the "pole"). The end of an arm is never on screen.
5. **Prove it on screen.** Real renderer captures of every pose changed (bow: hip, draw 1/3, 2/3, full, ADS — `tools/ep2_shots/bow_vm_shot.tscn`;
   push — `tools/ep2_shots/fts3_capture.tscn mode=h11push`), set side by side with `refs/founder_borchardt_glove_forearm.jpg`, before saying
   done. Gate: `tests/ep2_arm_elbow_test.tscn`.

## Implementation

`src/episode2/chamber/ep2_lil_blunt_arms.gd` (`Ep2LilBluntArms`): `glove(left)`, `skin_material()` (the gun hand's own material, only its
albedo/normal swapped for the skin tile), `grow_forearm(...)` (straight) and `bend_arm(...)` (elbow).

**Bare hands (rope, Shipment), `Ep2PushArms`:** the glove was cut off a pistol, so a hand with no gun goes through `Ep2LilBluntArms.bare_fist` (grip
filling and spare trigger finger off, both ends of the fist lined with his leather) and `match_scene(env)` (no world shadow, matched to the room's
exposure as the guns are). `Ep2Viewmodel.BARE_KEY` turns the gun's own light down while the gun is put away. Gate, on a renderer:
`tests/ep2_bare_hands_light_test.tscn` (command in its header).

Board: `docs/captures/audit-2026-12-13/H11/h11_his_gloves_bare_forearms_2026-12-13.jpg`.

## Known violators (2026-12-13)

| Where | What is wrong | Fix |
|---|---|---|
| ~~Bow viewmodel~~ FIXED, ON MASTER 2026-12-14 (FIX THE SHIT 4 J16) | was the bow GLB's own gloves + cloth sleeves, then (12-13 branch) arms bent in front of the lens | `_his_string_hand` / `_his_bow_hand`: his gloves, `_riser_only` keeps the bow's wood; `Ep2LilBluntArms.grow_straight`: the left arm one straight braced arm aimed at his left shoulder every frame (`solve_arms`), the drawing forearm straight back out of the frame on the right; hold from his video (`hip_rotation`/`ads_rotation`, `vm_scale` 0.75) |
| ~~Shipment push~~ FIXED, ON MASTER 2026-12-14 (J16) | master's `Ep2PushArms` (player-driven push, H11+H6) still grew a cloth sleeve + cloth upper arm | `Ep2PushArms` wears `Ep2LilBluntArms.glove` and grows his skin past the bracer (`PUSH_FOREARM` 0.09), elbow (~95 deg) and upper arm to the shoulder, rebuilt when the elbow turns > 1 deg |
| ~~Pickaxe arm~~ CHANGED 2026-12-24 | `sleeve_mesh` cloth sleeve behind the scan's ragged stub | the muscled forearm out of the bracer (`Ep2LilBluntArms.SCAN_ARMS`), turning with the glove |
| ~~Winchester 1886, 1887, MP18, Thompson, pickaxe gloves~~ FIXED 2026-12-24 | gloves scanned with the gun, each its own leather (grey-brown; the Thompson's also gilded to near black; the pickaxe's browner) | his olive leather, measured from his own glove (rule 1) |
| ~~Thompson bracers~~ CHANGED 2026-12-24 | right wrist bare, left one a scan with a blank disc, gilded with the gun | the bracer of his own glove on both wrists (`Ep2LilBluntArms._wear_bracer`), leaf to his eye |
| ~~The hand that throws the saloon darts~~ FIXED 2026-12-24 | his own glove, but outside the light that follows his hands on a gun: near black in the room | on that light (`Ep2Viewmodel.VM_LIGHT_LAYER`), as the certificate hand is |
| ~~Rifle / Sharps sleeves~~ FIXED 2026-12-22 | cloth sleeve past the cut; the Sharps wore gloves cut from another scan with scraps of that rifle in them | the one pair of gloves and his forearm skin (`Ep2LilBluntArms`); `sharps_hands.glb` is no longer loaded |
| `Ep2ViewHands._arm` stand-in | Procedural arm when the gun hand pack is missing | Only when the extras pack is absent |
