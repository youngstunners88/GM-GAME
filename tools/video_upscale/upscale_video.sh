#!/usr/bin/env bash
# Upscale / clean / re-encode a video for Godot 4.3 (Ogg Theora, no audio, 24 fps).
#
# Usage: upscale_video.sh SOURCE OUT.ogv PROFILE
#   PROFILE  size        rate         use
#   hd1080   1920x1080   5 Mbps       streamed file, desktop
#   hd720    1280x720    3.5 Mbps     streamed file, touch devices
#   packed   960x540     1 Mbps       inside index.pck (fallback; keep it small)
#
# Pipeline: optional ML 4x upscale (Real-ESRGAN ncnn, only when the source is
# smaller than the target and the binary is on PATH) -> light temporal denoise
# (hqdn3d: removes source grain/blocks that Theora would waste bits on) -> lanczos
# scale with COVER crop -> contrast-adaptive sharpen -> Theora at a target bitrate.
#
# Env: ESRGAN=realesrgan-ncnn-vulkan  ESRGAN_MODEL=realesr-animevideov3
#      DENOISE=hqdn3d params  SHARPEN=cas strength  RATE / MAXRATE overrides  FPS=24
set -euo pipefail
[ $# -eq 3 ] || { sed -n 2,18p "$0"; exit 2; }
src="$1"; out="$2"; profile="$3"
case "$profile" in
  hd1080) W=1920; H=1080; RATE="${RATE:-5M}";    MAXRATE="${MAXRATE:-7M}";  SHARP="${SHARPEN:-0.3}";  DN="${DENOISE:-1.5:1.5:4:4}" ;;
  hd720)  W=1280; H=720;  RATE="${RATE:-3500k}"; MAXRATE="${MAXRATE:-5M}";  SHARP="${SHARPEN:-0.3}";  DN="${DENOISE:-1.5:1.5:4:4}" ;;
  packed) W=960;  H=540;  RATE="${RATE:-1000k}"; MAXRATE="${MAXRATE:-1400k}"; SHARP="${SHARPEN:-0}"; DN="${DENOISE:-2:2:5:5}" ;;
  *) echo "unknown profile: $profile (hd1080 | hd720 | packed)" >&2; exit 2 ;;
esac
FPS="${FPS:-24}"
command -v ffmpeg >/dev/null || { echo "ffmpeg not found" >&2; exit 1; }
encoders="$(ffmpeg -hide_banner -encoders 2>/dev/null)"
[[ "$encoders" == *libtheora* ]] || { echo "ffmpeg has no libtheora encoder" >&2; exit 1; }

IFS=x read -r SW SH < <(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$src")
echo "source ${SW}x${SH} -> ${profile} ${W}x${H} @ ${RATE}"

input="$src"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
ESRGAN="${ESRGAN:-realesrgan-ncnn-vulkan}"
if { [ "$SW" -lt "$W" ] || [ "$SH" -lt "$H" ]; } && command -v "$ESRGAN" >/dev/null; then
  echo "source is below target: ML 4x upscale with $ESRGAN"
  mkdir -p "$work/in" "$work/up"
  ffmpeg -v error -i "$src" -vf "fps=$FPS" "$work/in/%06d.png"
  "$ESRGAN" -i "$work/in" -o "$work/up" -n "${ESRGAN_MODEL:-realesr-animevideov3}" -s 4 -f png
  ffmpeg -v error -y -framerate "$FPS" -i "$work/up/%06d.png" -c:v ffv1 "$work/up.mkv"
  input="$work/up.mkv"
elif [ "$SW" -lt "$W" ] || [ "$SH" -lt "$H" ]; then
  echo "source is below target and $ESRGAN is not installed: lanczos + sharpen only (see the video-upscale skill)"
fi

VF="hqdn3d=${DN},scale=${W}:${H}:flags=lanczos:force_original_aspect_ratio=increase,crop=${W}:${H}"
awk -v s="$SHARP" 'BEGIN{exit !(s>0)}' && VF="$VF,cas=${SHARP}"
VF="$VF,format=yuv420p"
mkdir -p "$(dirname "$out")"
ffmpeg -v error -stats -y -i "$input" -an -vf "$VF" -r "$FPS" -c:v libtheora -b:v "$RATE" -maxrate "$MAXRATE" "$out"
ffprobe -v error -show_entries stream=codec_name,width,height -show_entries format=duration,size -of default=noprint_wrappers=1 "$out"
