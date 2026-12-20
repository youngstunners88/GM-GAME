#!/usr/bin/env bash
# Grades encodes of one clip against a reference: SSIM, PSNR, size, bitrate and
# single-thread decode time (a proxy for the browser's CPU cost), all at one size.
# Usage: video_quality.sh REFERENCE ENCODE [ENCODE...]   (env CMP=1280:720)
set -euo pipefail
[ $# -ge 2 ] || { echo "usage: $0 REFERENCE ENCODE [ENCODE...]" >&2; exit 2; }
CMP="${CMP:-1280:720}"
ref="$1"; shift
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
ffmpeg -v error -y -i "$ref" -an -vf "scale=${CMP}:flags=lanczos,format=yuv420p" -r 24 -c:v ffv1 "$tmp/ref.mkv"
printf '%-28s %9s %7s %8s %9s %8s\n' file size_MB Mbps SSIM PSNR_dB dec1t_s
for f in "$@"; do
  graph="[0:v]scale=${CMP}:flags=lanczos,format=yuv420p,setpts=PTS-STARTPTS[a];[1:v]setpts=PTS-STARTPTS[b]"
  ssim=$(ffmpeg -i "$f" -i "$tmp/ref.mkv" -lavfi "$graph;[a][b]ssim" -f null - 2>&1 | grep -o 'All:[0-9.]*' | tail -1 | cut -d: -f2)
  psnr=$(ffmpeg -i "$f" -i "$tmp/ref.mkv" -lavfi "$graph;[a][b]psnr" -f null - 2>&1 | grep -o 'average:[0-9.inf]*' | tail -1 | cut -d: -f2)
  bytes=$(stat -c %s "$f")
  dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f")
  t0=$(date +%s.%N); ffmpeg -v error -threads 1 -i "$f" -f null -; t1=$(date +%s.%N)
  awk -v n="$(basename "$f")" -v b="$bytes" -v d="$dur" -v s="$ssim" -v p="$psnr" -v t0="$t0" -v t1="$t1" \
    'BEGIN{printf "%-28s %9.1f %7.2f %8s %9s %8.2f\n", n, b/1048576, b*8/d/1e6, s, p, t1-t0}'
done
