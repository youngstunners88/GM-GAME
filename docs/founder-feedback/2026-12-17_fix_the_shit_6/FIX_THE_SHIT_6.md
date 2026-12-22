# FIX THE SHIT 6 (founder doc "CUNT!!!", created 2026-12-17 12:33 UTC)

Source: Google Doc `1hWu0BHCdyMPIrJJyDEUlfe9r7ovBvpF7VBYN6lzmszU`. In the doc each image comes before its caption. The images are
saved here in `images/` (JPEG copies of his PNGs, same framing). His blue circles are in the images.

**The build he was playing:** master `9df3fb83` (CI run 50036828800, itch deploy success, ~11:30 UTC). It already had FIX THE SHIT 5
(K1-K8, including the K5 Dude's-face fix `9ec40f2a`, live since 2026-12-16 04:42). Commit `628540ea` (R1-R3: Inferno's arms, Holsteins
grazing on the ride in, Sheriff at the doorway) landed at 13:46, **after** he wrote this doc, so he has not seen R2's cows.

## His words, verbatim, with his images

| Id | Image | His words |
|---|---|---|
| L1 | `images/l1_hotel_women_deformed.jpg` (Grand Hotel parlour: Scarlett & Daisy, the "company till dawn - 0.5 BTC" prompt) | "These women are totally deformed" |
| L2 | `images/l2_remove_this_post.jpg` (town street by the boardwalk and a horse: a blank plank board on two posts, circled) | "Remove this post" |
| L3 | - | "The cow is trash. It doesnt move properly and it doesnt even look like a cow." |
| L4 | `images/l4_dude_face_still_scarred.jpg` (Dude at the stables, a mark at the corner of his mouth / his left cheek circled) | "Dude's face is still scared fucked up!!!" |
| L5 | `images/l5_lake_back_to_sand.jpg` (Logan's Lake on arrival: sand ground with a strip of grass, the bison, Logan on the jetty) | "The lake and the grass at Logan's lake is back to the sand!!! Fucking fix this!!!" |
| L6 | `images/l6_fort_knox_leaning.jpg` (from the open grass trail: Fort Knox on the horizon, its left end circled) | "Fort Knox is leaning over the fucking edge of its foundation. Correct this!!!" |
| L7 | `images/l7_claim_sign_move_this.jpg` (auction road CLAIM beat: the CLAIM OFFICE board on its post standing in front of the donkey wagon) | "I told you to move this you faggot!!!!" |
| L8 | `images/l8_auction_trees_apples.jpg` (riding to the auction grounds: the two landmark oaks either side of the gate, circled) | "I told you to fucking fix the trees and place apples in them you cunt!!!!" |
| L9 | `images/l9_door_guard_in_floor.jpg` (auction hall porch: the gold-Tommy guard beside the door, his boots circled) | "Why's he standing in the floor!!!!" |

Not in his words but in his images (do not spend on it before L1-L9; ask him): **L10** the first-person white horse's head and neck
are torn, spiky white shards (`l7_...jpg` and `l8_...jpg`, bottom right / centre).

## Shipped or not? (audit 2026-12-17, `ep2-stranded-fix-audit`)

The cloud clone is shallow. `git branch -r --no-merged` against it reported every branch as 1,400 commits ahead, which is wrong. After
`git fetch --filter=blob:none --shallow-since=2026-11-20`, only two branches that share history with master hold commits master lacks:
- `claude/trusting-knuth-mv24cz`: one STATUS line. Noise.
- `new-fixes-b-characters` (B5 "feet: sole offset", 2026-11-30): master already carries a reworked version (`Ep2SpatialFit.sole_offset`,
  `Ep2TownFolk._sole_off`, `tools/ep2_shots/town_feet_shot.gd`). Do not merge it blind. Use it as a reference for L9 only.

**So none of these 9 is stranded work.** Every earlier fix touching them is live. They are repeats because the fix did the wrong
thing, or a later commit broke it:

| Id | State | Evidence |
|---|---|---|
| L1 | NEW (a fault in J4's parlour work) | Scarlett & Daisy are Tripo meshes rigged onto the town skeleton (`269c29e2`, then made smaller by `0377135d`: "3 clips at 15 fps, no tangents/LODs/shadow meshes"). The dress and hair tear into spikes, and Daisy's face is bent out of shape. This is skinning (weights), not texture. |
| L2 | NEW | Most likely the drop-off **NoticeBoard** (`town_posters_builder.gd` `_notice_board`, `Ep2TownPosters.BOARD_POS = (-7, 0, 1405.6)`, yaw PI/2): two posts and a plank, seen from behind with its bills edge-on. Confirm with a capture before you delete anything. |
| L3 | SHIPPED, STILL WRONG (K4) | The cow is `ranch_cow.glb` built in code by `tools/ep2_blender/build_ufo_cow.py` (no rig, so code moves the whole body). R2 (`628540ea`, after his doc) added grazing copies on a pasture. |
| L4 | SHIPPED, WRONG THING, 3rd time (H1 12-12, K5 12-16) | K5 turned off the normal map through `Ep2SeamLight`, lit back faces and toned the grin bar. He played the build that had K5, and the mark at the corner of the mouth is still there. |
| L5 | **REGRESSED by `7051544f` (K8, 12-15)** | `logans_lake.gd adopt_trail()` reparents the trail's whole `_visuals` into the lake room. That includes the trail's own desert floor (`lake_trail.gd` ~l.330-350, a PlaneMesh with `trail_sand.gdshader` + `tex_desert.jpg`). The sand now lies over the lake's grass. `tests/ep2_lake_ecotone_test` does not test the lake once the trail is lent. |
| L6 | NEW | `ep2_gold_town.gd` ~l.454-470: the rock plateau is a CylinderMesh (top radius 30, bottom 46, height `FORT_HILL_H` 20) centred at `FORT_POS + (0, h/2, -6)`. The fort sits at `FORT_POS` (no -6), so on one side its walls reach past the plateau's top edge and hang over the slope. |
| L7 | SHIPPED, STILL WRONG (F12 12-07 put the board "on the wagon") | `auction_road.gd _build_wagon()` (~l.650-675): `Ep2PaintedSign.board("CLAIMOFFICE", ...)` on two posts at wagon-local (0, 2.15, 0). The fused Tripo cart's model is not centred on `_wagon`, so the board stands in the road beside the cart. The earlier "move this" is not in the repo's notes (most likely he said it in chat). |
| L8 | SHIPPED, STILL WRONG (F9 12-09: oaks without LOD pop) + **apples NEVER BUILT** | `src/episode2/extras/auction/oak/auction_oak.gd` (built in code: tubes + `oak_leaves.png` cards). From the road the crowns read as flat cut-out cards with chopped edges. No commit or note mentions apples. |
| L9 | NEW (from `5053276d`, 12-16, the disguised guards) | `auction_road.gd DOOR_GUARD = ["DoorGuardGold", "hammer_tommy_gold", Vector3(-2.6, 0.12, 1.3)]`. 0.12 is the hall's inside floor (`crowd_extras.gd FLOOR_Y`). The porch boards where he stands are higher, or the model's soles sit below its origin. |

## Status per item

| Id | Status | Commit | Proof |
|---|---|---|---|
| L5 | LIVE (itch 2026-12-17 19:18 UTC, master 713a1aeb), not founder-verified | `74153bc` | Cause: the trail floor's two shaders (`trail_sand`, `trail_ecotone`) tested "where is the lake" in WORLD space; K8 moves the trail's visuals into the lake room, where world space is the lake's frame, so the lake came out ~100 m off and the desert floor lay over the water and grass. Now tested in the trail's own frame, and the floor steps out of the lake's ground while lent. Board `docs/captures/fix-the-shit-6/L5_lake_board.jpg` (his / old build / fixed). Gate `tests/ep2_fix6_test` L5 (fails 11/15 on the old shaders). |
| L6 | LIVE (itch 2026-12-17 19:18 UTC, master 713a1aeb), not founder-verified | `74153bc` | Plateau centred under the fort's footprint (was 21.5 m off), top radius 37 m: every wall corner >= 2.8 m inside. Board `docs/captures/fix-the-shit-6/L6_fort_board.jpg`. Gate L6. |
| L7 | LIVE (itch 2026-12-17 19:18 UTC, master 713a1aeb), not founder-verified | `74153bc` | The board was on posts at the wagon's origin, which in the diagonal Tripo cart is the shafts: in the road. Now one painted board nailed to each side panel of the cart body (measured from the mesh). Board `docs/captures/fix-the-shit-6/L7_claim_board.jpg`. Gate L7 (checks the cart mesh's own vertices). |
| L9 | LIVE (itch 2026-12-17 19:18 UTC, master 713a1aeb), not founder-verified | `74153bc` | The road's `_person` set `position` only, so the guard's floor stayed the road's 0 and his sole fix sank his boots 12 cm under the porch boards. Now `use_height` + `place()` like the hall's doorman. Board `docs/captures/fix-the-shit-6/L9_door_guard_board.jpg`. Gate L9 (soles within 3 cm of 0.12). |
| L1 | LIVE (itch 2026-12-17 19:18 UTC, master 713a1aeb), not founder-verified | `c2a3f1d` | Cause: the rig put Scarlett's arm joints at 1.55 m, above her head (1.41), and skinned Daisy's coat panels to her arms, so every gesture tore the dress into spikes. Re-rigged both on his own meshes and textures (`rig_onto_town_skeleton.py` with ARM_TAIL + the new ARM_DROP: arm weights only near the arm). Same size, same Greet/Idle/Talk clips. Board `docs/captures/fix-the-shit-6/L1_hotel_women_board.jpg`. Gate `tools/ep2_forge/hotel_women_rig_check.py` (the old GLBs FAIL). |
| L2 | LIVE (itch 2026-12-17 19:18 UTC, master 713a1aeb), not founder-verified | `c2a3f1d` | Confirmed by capture: the drop-off NoticeBoard, seen from behind. Removed (`Ep2TownPosters.NOTICE_BOARD = false`); the bills stay on the buildings. Board `L2_post_removed_board.jpg`. Gate `tests/ep2_wanted_rebalance_test` (41: no board within 1.2 m of the spot). |
| L4 | LIVE (itch 2026-12-17 19:18 UTC, master 713a1aeb), not founder-verified | `c2a3f1d` | Three causes: a grey-white sliver on the cheek and a pale chip at the mouth corner (texture), and the dark drip, which was a crack in the face shell showing the shadowed inside of the head (the K5 back-face light cannot reach it). Painted in skin and beard tone, and a 2-triangle patch closes the crack behind it. Board `L4_dude_face_board.jpg`. Gates `dude_face_l4_cheek.py --check`, `dude_face_l4_patch.py --check` (both FAIL on the old files); K5 still passes. |
| L8 | LIVE (itch 2026-12-17 19:18 UTC, master 713a1aeb), not founder-verified | `c2a3f1d` | The crowns read as cut-outs because the leaf card's alpha ran to the square edge; now feathered to 0. Apples: 60+ per oak hang on stems from branch joints under the leaf mass, plus windfalls on the ground (separate MultiMesh, crown budget unchanged). Board `L8_oaks_apples_board.jpg`. Gate `ep2_fix6_test` L8 (11/13 fail on the old code). |
| L3 | LIVE (itch 2026-12-18 14:08 UTC), not founder-verified | `e6dbc59f`, `f840316c` (extras pack), master `c8b30a0c` | Founder OK'd the Meshy spend. Meshy text-to-3d Holstein (preview `01a28881-e654-7766-b375-68a2b5ac1e48`, refine `01a28883-7712-7365-8870-7c7a1c5158b3`, 60 credits; a first take with the head baked 90 deg to the camera was rejected). `tools/ep2_blender/rig_meshy_cow.py`: +X facing, 1.60 m, 22-bone skeleton, region-gated weights (stress poses clean: no hoof slivers, brisket flap or torn tuft). `Ep2CowRig` drives it: graze (bites, sweep, head-up chew, hoof shifts, ear flicks, tail bursts), alert, sky, struggle. Boards `L3_cow_board.jpg`, `L3_cow_rig_poses.jpg`; shot `tools/ep2_shots/cow_l3_shot.tscn`. Gate `ep2_ufo_cow_test` 53/0. |
| L10 | LIVE (itch 2026-12-18 16:25 UTC), not founder-verified | `1a4e3c62`, master `a7307538` | Founder said fix it (2026-12-18). Cause: `tools/ep2_blender/horse_game.py` collapse-decimated the glTF import with its UV-seam verts unwelded, so `src/episode2/assets/town/horse.glb` shipped torn (7,668 open edges, 361 pieces; source `horse_rigged.glb` is closed). Weld before decimate; rebuilt 7k tris, 0 open edges, 579 KB. Board `L10_horse_head_board.jpg`, shot `tools/ep2_shots/horse_head_l10_shot.tscn`. Gate `ep2_one_horse_one_world_test` 23/0 (new closed-mesh check). |

## L2 reopened (2026-12-22)

The founder circled the same board again. Its top sits below his eye line (1.55 m) and it has no shingle cap; the removed NoticeBoard
topped out at 2.8 m. So L2 most likely removed the wrong object. A geometry scan of `gold_town` and `woods_quad` at setup found no
free-standing two-post plank board. Next: get the spot from him (a wider shot), or scan the rooms reached later in a run.
