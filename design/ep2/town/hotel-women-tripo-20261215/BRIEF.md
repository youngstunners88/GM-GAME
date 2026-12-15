# Grand Hotel window women - Tripo brief (2026-12-15)

Follow-up to FIX THE SHIT 4 J4. Today the three window women reuse the town's generic adult models
(`townswoman_lady` twice, `townswoman_dressmaker` once). Goal: three distinct, glamorous 1880s saloon-hotel
showgirls made in Tripo (web app, founder's account in Chrome), then brought in through `ep2-tripo-folk-to-game`.

Tone lock (`ep2-reserve-hotel`): confident, lively, period dress (corset, ruffles, feathers, fan). Never explicit:
fully dressed, no nudity, no lingerie-only looks.

## Tripo prompts (text-to-model, then Tripo's auto-rig, humanoid, T-pose)
1. **hotel_belle_ruby** (window 0, lady's voice): "Full body 1880s Wild West saloon hotel showgirl, young adult woman,
   ruby red satin corset dress with black lace ruffles, knee-length layered skirt with black stockings and buttoned ankle
   boots, red ostrich feather in an updo of dark curly hair, folding black lace fan, choker necklace, confident smile,
   realistic proportions, game character, T-pose, PBR".
2. **hotel_belle_violet** (window 1, dressmaker's voice): same base, "violet and gold brocade corset gown, puffed short
   sleeves, long gloves, auburn hair pinned up with a purple feather and pearl pins, beauty mark".
3. **hotel_belle_teal** (window 2, hotel_belle voice): same base, "teal and cream striped bustle dress, white lace
   shawl over the shoulders, blonde ringlets, small tilted top hat with a teal feather, cameo brooch".

Only the waist up shows at the window, so the face, hair and bodice matter most; spend the texture there.

## Budget (measured 2026-12-15)
- Current models: ~3.0 MB GLB each. Extras pack has ~2.1 MB headroom, main pack ~0.5 MB.
- Target per new model after `gltfpack_safe.sh ... 0.3` + 1K textures: <= 1.0 MB, 12-16k tris. Three new = ~3 MB, so
  retire the duplicated `townswoman_lady` use at the hotel only (the street still uses it) and trim elsewhere first if
  `scripts/pack-gate-fresh.sh` says it does not fit.

## Wiring
`src/episode2/chamber/ep2_grand_hotel.gd` `WOMEN` rows -> the new model names; heights ~1.64-1.68 m. Clips come from the
shared town set (Idle, Greet, Cheer, Clap, Talk). Proof: face close-up (85 mm) from the street angle + the existing
`tests/ep2_grand_hotel_test.tscn`.

## Superseded (same day)
The founder supplied his own two Tripo models ("hotel woman" = Daisy, "Hotel woman 2" = Scarlett) for the parlour in Room 1, rigged with
`tools/ep2_motion/rig_onto_town_skeleton.py`. The window women keep the town models; the prompts above stay for a later pass.
