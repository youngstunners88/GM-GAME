# Active assets
Paths below are relative to src/episode2. See [system map](SYSTEM-MAP.md) and the root ASSET_MANIFEST.md for wider context.

| Path | Runtime consumer and scope |
|---|---|
| extras/armory/showcase/war_pick_icon.png | Ep2WeaponSelector.pick_icon, shared by the FPS HUD and selector. HUD draws a simple pick while unavailable. |
| extras/armory/showcase/war_pick_held.glb and assets/weapons/pickaxe_fp.glb | Ep2Viewmodel held tool and alternative first-person model. |
| extras/town/auction_house.glb | Ep2AuctionHouse.KIT in auction_road. Town uses Auc_Building via far_shell(false). The trail also includes the painted signs. |
| extras/stockpile/crew/crew_weighmaster.glb and extras/stockpile/crew/crew_carrier.glb | Gold Town crew_man.setup, skinned workers using extras/stockpile/crew/crew_clips.res. |
| extras/audio/town/yard_row_scale_0_1.ogg and extras/audio/town/yard_call_bring_0.ogg | Stockpile 3D takes via audio/town_voice_bank.gd. Regenerate audio/ep2_lip_tracks.gd with tools/ep2_lips/tracks.py when recordings change. |

No alternate low-detail worker models were added. Confirm availability through Ep2Extras.has when working on web builds.
