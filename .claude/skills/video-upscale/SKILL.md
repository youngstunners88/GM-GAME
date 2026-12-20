---
name: video-upscale
description: Upscale, clean and re-encode any in-game video (Smoke Lounge brand video, cutscenes, films) so it stops looking pixelated / blocky / blurry, and prove it with numbers and side-by-side crops. Use when the founder says a video is pixelated, low quality, blocky, blurry or "upscale it", or before shipping any new .ogv.
---

# Video upscale

Tools: `tools/video_upscale/` — `upscale_video.sh` (encode), `video_quality.sh` (SSIM/PSNR/size/decode cost),
`compare_board.sh` (zoomed side-by-side crops), `lounge_capture.tscn` (real in-engine screenshot of the lounge).

## 1. Diagnose before encoding: which kind of "pixelated"?

```bash
ffprobe -v error -show_entries stream=codec_name,width,height -show_entries format=duration,bit_rate -of default=nw=1 FILE.ogv
```

| Symptom | Cause | Fix |
|---|---|---|
| 8x8 / 16x16 square blocks, smeared smoke, mushy faces | **bitrate starvation** (Theora below ~2.5 Mbps at 720p on busy footage) | re-encode from the ORIGINAL at a higher rate — this is the usual one |
| soft, even, no blocks | low resolution stretched to the window | higher-res encode; ML upscale only if the original is itself low-res |
| hard stair-step pixels | nearest-neighbour filter on the player | `texture_filter` on the VideoStreamPlayer / its parents must be linear |

Grain, smoke and fog are the most expensive things for Theora: they eat bits and turn into blocks first.

## 2. Always start from the founder's original

Never upscale the shipped `.ogv` — it already lost the detail. The originals live in the founder's Google Drive
(the Smoke Lounge one is `SL.mov`, 1920x1080 HEVC). Find it with the Drive search tool
(`mimeType contains 'video/' and title contains '...'`), then fetch the bytes with curl (the Drive download
tool returns base64 into context and cannot carry tens of MB):

```bash
curl -sSL -o SRC.mov "https://drive.usercontent.google.com/download?id=<FILE_ID>&export=download&confirm=t"
```

Work in the scratchpad; the source never goes into the repo.

## 3. Encode

```bash
tools/video_upscale/upscale_video.sh SRC.mov OUT.ogv hd1080   # 1920x1080 @ 5 Mbps   (streamed, desktop)
tools/video_upscale/upscale_video.sh SRC.mov OUT.ogv hd720    # 1280x720  @ 3.5 Mbps (streamed, touch)
tools/video_upscale/upscale_video.sh SRC.mov OUT.ogv packed   # 960x540   @ 1 Mbps   (inside index.pck)
```

Pipeline: (ML 4x upscale when the source is smaller than the target and `realesrgan-ncnn-vulkan` is on PATH)
-> `hqdn3d` temporal denoise -> lanczos COVER scale/crop -> `cas` sharpen -> Theora at a target bitrate, `-an`, 24 fps.
Overrides: `RATE`, `MAXRATE`, `DENOISE`, `SHARPEN`, `FPS`, `ESRGAN`, `ESRGAN_MODEL`.

- Use a **target bitrate**, not `-q:v`. Theora `-q:v 7` on the lounge footage produced 63 MB at 1080p.
- Downscaling a starved encode (packed profile: 540p) gives fewer, smaller blocks for the same bytes.
- No GPU in the cloud container: Real-ESRGAN on CPU is impractical for 1000+ frames. For a low-res-only source, run
  the ML pass on the Runpod pod (`ep2-cloud-gpu-runpod`) and feed its frames/ffv1 output back into this script.

## 4. Budget — where the file can live

- `index.pck` sits at ~189 of its **190 MiB CI gate**. Anything packed must not grow; the lounge's packed clip
  (`src/assets/video/smoke_lounge.ogv`) is capped at 6.5 MB by `tests/s11_lounge_video_test.gd`.
- Big video ships as a **plain file next to the game**: put it in `film/` (`.gdignore`'d — never imported or packed),
  copy it into `web/game/` in `export-game.yml`, `git reset` the copy in the CI commit step, and fetch it at runtime
  (`src/level/lounge_video_hd.gd`, same pattern as `src/episode2/cinematic/ep2_heist_film.gd`: JS fetch ->
  `engine.copyToFS('/tmp/...')` -> `VideoStreamTheora.file = '/tmp/...'`). Itch's per-file cap is 200 MB.
- Decode is CPU, single thread on the web build (non-threaded export). Check `dec1t_s` from `video_quality.sh`:
  1080p @ 5 Mbps cost ~2.6x the old 720p clip, fine on desktop; touch devices get 720p.

## 5. Prove it (before calling it FIXED)

```bash
tools/video_upscale/video_quality.sh SRC.mov OLD.ogv NEW.ogv           # SSIM up, size and decode cost known
tools/video_upscale/compare_board.sh 22 board.png OLD.ogv NEW.ogv       # look at the crop yourself
G=.godot-cache/Godot_v4.3-stable_linux.x86_64                           # scripts/bootstrap-godot.sh installs it
xvfb-run -a -s "-screen 0 1920x1080x24" $G --rendering-driver opengl3 --rendering-method gl_compatibility \
  --resolution 1920x1080 res://tools/video_upscale/lounge_capture.tscn -- out=/abs/path/game.png hd=1 at=8
$G --headless res://tests/s11_lounge_video_test.tscn
```

Measured on the Smoke Lounge clip at 1280x720 vs the original: old shipped encode SSIM 0.864 (1.1 Mbps);
hd720 0.918; hd1080 0.922.

## Traps

- `godot --headless --import` rewrites dozens of unrelated `.import` files: `git checkout` every `.import` you did
  not mean to change before committing (`ship-visual-proof`).
- `set -o pipefail` + `ffmpeg ... | grep -q` fails (SIGPIPE): capture the output first.
- JavaScriptBridge.eval strings must be pure literals (security sentinel INJ-003): pass values via `window` fields.
- Godot 4.3 Theora cannot seek: the HD clip crossfades in from frame 0 rather than resuming mid-clip.
