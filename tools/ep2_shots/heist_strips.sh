#!/bin/bash
# The heist's three 10-frame contact strips (U9, 2026-11-29): the grab, the boarding, the departure, rendered in real time
# (--fixed-fps 30: one game tick per frame) and tiled into one sheet each with ImageMagick.
#   bash tools/ep2_shots/heist_strips.sh [out_dir]       (Linux without a display: runs under xvfb-run when it is installed)
set -euo pipefail
out=${1:-.farm/heist_strips}
extra=${2:-}                     # "driver": the driver is shot first and Jack takes the box
mkdir -p "$out"
godot=${GODOT:-.godot-cache/Godot_v4.3-stable_linux.x86_64}
run=()
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then run=(xvfb-run -a -s "-screen 0 1280x720x24"); fi
"${run[@]}" "$godot" --path . --rendering-method gl_compatibility --fixed-fps 30 res://tools/ep2_shots/auction_house_shot.tscn -- out="$out" strips $extra
for s in grab board depart; do
  montage "$out"/strip_${s}_*.png -tile 5x2 -geometry 480x270+2+2 -background '#111' "$out/sheet_${s}.png"
  echo "sheet: $out/sheet_${s}.png"
done
