#!/usr/bin/env bash
# Side-by-side zoomed crops of the same frame from several encodes, for eyeballing blocks.
# Usage: compare_board.sh SECONDS OUT.png ENCODE [ENCODE...]
#   env CROP=640:540:640:300 (w:h:x:y, taken after scaling every input to 1920x1080)
set -euo pipefail
[ $# -ge 3 ] || { sed -n 2,4p "$0"; exit 2; }
t="$1"; out="$2"; shift 2
CROP="${CROP:-640:540:640:300}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
args=(); i=0
for f in "$@"; do
  label="$(basename "$f")"; label="${label//:/_}"
  ffmpeg -v error -y -ss "$t" -i "$f" -frames:v 1 \
    -vf "scale=1920:1080:flags=bicubic,crop=${CROP},drawtext=text='${label}':x=10:y=10:fontsize=26:fontcolor=white:box=1:boxcolor=black" \
    "$tmp/$i.png"
  args+=(-i "$tmp/$i.png"); i=$((i+1))
done
if [ "$i" -eq 1 ]; then cp "$tmp/0.png" "$out"; else ffmpeg -v error -y "${args[@]}" -filter_complex "hstack=inputs=$i" "$out"; fi
echo "$out"
