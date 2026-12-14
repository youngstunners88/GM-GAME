---
name: ep2-fix-the-shit-4-1214
description: Router for the founder's FIX THE SHIT 4 notes (2026-12-14, J1-J16) - Inferno's delts, Inferno in the fire pot, the slow Sheriff, the RESERVE hotel, the drinking donkey, the Sharps part, the Logan's Lake arrival glitch, the Sharps card, floating corpses, the continuous ridge with shootable river rocks and a log jam, Logan's speech pause, the mount whistle, the world shifting after mounting, the mountain in the road, the duplicated auction hall, and Lil Blunt's sleeveless arms. Use at the start of any J-item and to know which skill, file and gate each one goes to. TRIGGER on "fix the shit 4", "J1".."J16", the 12-14 doc.
argument-hint: "J<n> | triage | ship"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# FIX THE SHIT 4 (2026-12-14)

His words and images: `docs/founder-feedback/2026-12-14_fix_the_shit_4/FIX_THE_SHIT_4.md` (verbatim, image per item, and the
intake's shipped/not-shipped analysis). Session entry: `prompts/PROMPT_FIX_THE_SHIT_4_2026-12-14_CLOUD_SESSION.md`.

Nine of sixteen items are repeats. Every repeat was either **shipped with a passing gate and still wrong on his screen**, or
**fixed on a branch that never reached master** (J16). So for every item:

1. Run `ep2-stranded-fix-audit` first (is it already done somewhere? is the live build what master says?).
2. Reproduce it from **his eye, on the real session path, on the web renderer**, matching his image. If you cannot reproduce it,
   you are looking at the wrong moment: find his.
3. Write the gate so it **fails on today's build** for the reason he gave (mutation check: revert the fix, see it fail).
4. Before/after capture board from his angle. "Not founder-verified" in STATUS until he says so.

## Item -> skill -> where to start

| id | skill(s) | start here (verify, do not trust) |
|---|---|---|
| J1 Inferno's side delts | `ep2-character-motion-qa`, `ep2-bull-rest-pose`, `ep2-tripo-mesh-surgery`, `blender-asset-qa` | `prompts/PROMPT_AUDIT_H9_H11_HANDOFF_2026-12-13.md` (H9 section); `src/episode2/assets/inferno_bull_rigged.glb`, `ep2_bull_rest_arm.gd`; measurements on branch `claude/bold-allen-bs4cyp` `dab983a4`. His images show a **texture** fault (a dark, smeared, untextured-looking deltoid) as well as shape: check UV islands/weights on the deltoid in Blender before any pose change |
| J2 Inferno in the fire pot | `ep2-world-common-sense`, `ep2-spatial-fit-proof` | hideout lava river: `src/episode2/chamber/smelting_facility.gd` / `hideout_dressing.gd` (grep `brazier`), Inferno's waypoint before the hop. Move his mark or the bowl; prove with a bounding-box overlap check for every frame of his approach |
| J3 Sheriff slow to acknowledge | `ep2-world-presence-and-consumables`, `ep2-prebuild-frame-budget` | `gold_town.gd` office beat (the Sheriff's greet trigger, its distance/look checks and any voice load). Target: he turns and speaks within ~0.5 s of Lil Blunt entering his range in the doorway |
| J4 hotel | `ep2-reserve-hotel` | the RESERVE building in `tools/ep2_blender/build_town_kit.py` |
| J5 donkey drinks | `ep2-town-background-life`, `ep2-character-performance` | `src/episode2/actors/ep2_farmer_trip.gd` / `ep2_road_cart.gd`: while parked by the trough the donkey loops head-down-drink / head-up-look, muzzle actually in the water (contact check) |
| J6 Sharps part | `ep2-armory-guns`, `ep2-solid-models`, `ship-visual-proof` | H7 (`92530c7c`, `ep2_sharps_no_stray_sight_test`) removed a different part. Find **his** part: render the first-person Sharps at his image's angle, locate the circled blade at the scope's front ring, identify its mesh/vertex group. Remove it, nothing else |
| J7 Logan's Lake arrival | `ep2-prebuild-frame-budget`, `ep2-no-blackouts`, `ep2-world-is-one-place` | the hand-over INTO `logans_lake.gd` (from the trail and from the ridge return): per-frame camera delta + frame-time probe across the swap |
| J8 Sharps card | `ep2-weapon-selector-icons` | `tools/ep2_blender/render_weapon_icons.py`; default (Q-J8): gun only, no hands, framed like the Winchester card |
| J9 corpses | `ep2-corpses-lie-down` | |
| J10 continuous ridge | `ep2-river-run-escort` | |
| J11 Logan's speech pause | `ep2-prebuild-frame-budget`, `ep2-streamed-extras-web`, `ep2-voice-duck` | the return-to-Logan talk (H5 takes from extras `298e35b3`): a first play that loads/decodes on the main thread. Preload before the approach; measure the frame time at the first line |
| J12 mount whistle | `ep2-voice-barks`, `ep2-one-horse-one-world` | the [E] mount at the lake (and every mount): Lil Blunt whistles, the drinking horse lifts its head, turns to him, then he mounts. Never a hard cut of the drink clip |
| J13 the world shifts after mounting | **`ep2-world-is-one-place`** (the skill he asked for), `ep2-one-world-no-e-teleport`, `ep2-revisit-route-integrity` | his image: mounted at the AUCTION: TRAIL FORK sign, the path gone; behind him Logan is standing |
| J14 mountain in the road | `ep2-auction-road-f9`, `ep2-world-is-one-place` | `src/episode2/chamber/auction_road.gd` desert leg: move the road out of the rock, or cut a real tunnel (portal, interior, lights, lit exit). A sweep of the whole road centreline against every rock collider must find 0 hits |
| J15 duplicated auction hall | `ep2-world-common-sense`, `ship-gap-diagnosis` | `src/episode2/chamber/ep2_auction_house.gd` (`src.duplicate()` sites), `extras/auction/grand_dress.gd`: count instances per character id at runtime; every person exists once |
| J16 sleeveless arms | `ep2-lil-blunt-hands-arms` (on branch, merge it), `ep2-founder-bow`, `ep2-prop-contact-animation` | **Merge first**: `claude/bold-allen-bs4cyp` (the lock). `claude/shipment-push-arms` reached master 12-14 (`d8375ab5`): reconcile the two pushes in `logans_lake.gd` |

## Order
Wave A (already built, just stranded): J16. Wave B (repeats, shipped and still wrong): J13, J15, J9, J6, J14, J7, J10, J1.
Wave C (new): J11, J12, J3, J2, J5, J8, J4. Ship each item alone as soon as it is proven.
</content>
</invoke>
