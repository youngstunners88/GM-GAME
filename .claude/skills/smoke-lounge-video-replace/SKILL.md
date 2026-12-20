---
name: smoke-lounge-video-replace
description: Replace the Smoke Lounge brand video asset while preserving full-screen COVER mute loop playback. Use when founder supplies a new $SMOKE LOUNGE clip, $SL.MOV, smoke_lounge.ogv, or asks to swap the lounge intro or brand video without redesigning secret_realm playback.
---

# Smoke Lounge video replace

## Non-negotiables (do not redesign)

Playback in `src/level/secret_realm.gd` is already correct:

- Path constant `LOUNGE_VIDEO` = `res://src/assets/video/smoke_lounge.ogv`
- COVER fit (fills viewport; crop overflow)
- `loop = true`
- `volume_db <= -40` (prefer -80)
- Source encode uses `-an` (no audio stream)
- Lounge ambient continues underneath
- Stop on `_exit_tree`
- Gate `tests/s11_lounge_video_test.gd`

**Replace the three files above, nothing else.** Do not switch to mp4/webm for HTML5.

## Encode recipe

Use the `video-upscale` skill. Three files come from one founder original:

```bash
tools/video_upscale/upscale_video.sh SRC film/smoke_lounge_hd.ogv hd1080          # streamed, desktop
tools/video_upscale/upscale_video.sh SRC film/smoke_lounge_hd720.ogv hd720        # streamed, touch
tools/video_upscale/upscale_video.sh SRC src/assets/video/smoke_lounge.ogv packed # packed fallback, <= 6.5 MB
```

The packed clip plays at once; `src/level/lounge_video_hd.gd` fetches the HD file (copied next to the game by
`export-game.yml`) and `secret_realm.gd` crossfades to it. index.pck has no room for a bigger packed clip.

## Gates before FIXED

1. `tests/s11_lounge_video_test.gd` — asset exists, VideoStreamTheora, COVER, muted, layer
2. Security Sentinel
3. Butler reports **fresh** data (not 0 B)
4. STATUS notes hard-refresh required on itch Smoke Lounge

## Out of scope

- Stake CONFIRM / Assay Scale (PR #36 domain) unless this branch must rebase
- Boss chase
- Changing loop vs one-shot unless founder explicitly orders it
