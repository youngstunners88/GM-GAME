#!/usr/bin/env bash
# Everything about Inferno in one go, so a fix to one part of him cannot quietly break another.
#   bash tools/ep2_forge/inferno_gates.sh before            pictures of him as he is (run BEFORE touching anything)
#   bash tools/ep2_forge/inferno_gates.sh after             the same pictures, side by side with "before", and every gate
#   bash tools/ep2_forge/inferno_gates.sh gates             only the gates
# Needs godot on PATH (or GODOT_BIN), an imported project and xvfb-run. Pictures: .farm/inferno/
set -uo pipefail
cd "$(dirname "$0")/../.."
G="${GODOT_BIN:-godot}"; OUT="$PWD/.farm/inferno"; MODE="${1:-after}"; FAIL=0
mkdir -p "$OUT/log"
shots() {
  local o="$OUT/$1"; rm -rf "$o"; mkdir -p "$o"
  local run=(xvfb-run -a -s "-screen 0 1280x720x24" timeout 170 "$G" --rendering-method gl_compatibility)
  "${run[@]}" --resolution 700x700 --path . res://tools/ep2_shots/inferno_k1_turntable.tscn -- "out=$o/turn" > "$OUT/log/turn.log" 2>&1 &
  "${run[@]}" --resolution 700x700 --path . res://tools/ep2_shots/inferno_grip_shot.tscn -- "out=$o/hideout" scene=hideout > "$OUT/log/hideout.log" 2>&1 &
  "${run[@]}" --fixed-fps 60 --resolution 480x720 --path . res://tools/ep2_shots/bull_boots_shot.tscn -- "out=$o/walk.png" speed=2.2 > "$OUT/log/walk.log" 2>&1 &
  "${run[@]}" --fixed-fps 60 --resolution 480x720 --path . res://tools/ep2_shots/bull_boots_shot.tscn -- "out=$o/run.png" speed=4.4 > "$OUT/log/run.log" 2>&1 &
  wait
}
board() {
  python3 - "$OUT" <<'PY'
import os, sys
from PIL import Image
o = sys.argv[1]
def sheet(name, files, w, h):
    s = Image.new("RGB", (w * len(files), 2 * h))
    for i, f in enumerate(files):
        for k, d in enumerate(("before", "after")):
            p = os.path.join(o, d, f)
            if os.path.exists(p):
                s.paste(Image.open(p).convert("RGB").resize((w, h)), (i * w, k * h))
            else:
                print("MISSING", p)
    s.save(os.path.join(o, name), quality=88)
    print("LOOK AT", os.path.join(o, name), "(top: before, bottom: after)")
sheet("board_turn.jpg", ["turn/turn_%03d.png" % a for a in (0, 45, 90, 135, 180, 270)], 480, 480)
sheet("board_hideout.jpg", ["hideout/%s.png" % k for k in ("front", "his_left", "his_right", "aim_front")], 600, 600)
sheet("board_walk.jpg", ["walk.png"], 1920, 360)
sheet("board_run.jpg", ["run.png"], 1920, 360)
PY
}
gate() { # name, the line it must print, command...
  local n="$1" want="$2"; shift 2
  timeout 300 "$@" > "$OUT/log/$n.log" 2>&1
  if grep -q "$want" "$OUT/log/$n.log" && ! grep -qE 'SCRIPT ERROR|Parse Error' "$OUT/log/$n.log"; then echo "PASS $n"
  else echo "FAIL $n"; grep -E 'FAIL|SCRIPT ERROR|Parse Error|Error' "$OUT/log/$n.log" | head -6; return 1; fi
}
gates() {
  local p=() t
  while read -r t want; do gate "$t" "$want" python3 "tools/ep2_forge/$t.py" --check || FAIL=1; done <<'L'
inferno_look checks, 0 FAIL
fix_inferno_shoulder_m2 checks, 0 FAIL
fix_inferno_front_delt checks, 0 FAIL
inferno_bandana checks, 0 FAIL
inferno_back checks, 0 FAIL
inferno_finger_bones checks, 0 FAIL
inferno_back_joints checks, 0 FAIL
inferno_hidden_fur checks, 0 FAIL
inferno_neck_skin checks, 0 FAIL
inferno_arm_round checks, 0 FAIL
L
  for t in "ep2_inferno_delts_test checks, 0 FAIL" "ep2_bull_boots_test checks, 0 FAIL" "ep2_inferno_grip_test checks, 0 FAIL" "ep2_bar_drink_test checks, 0 FAIL" \
           "ep2_character_motion_test ALL PASS" "ep2_mouths_test ALL PASS" "ep2_hideout_corrections_test ALL PASS"; do
    gate "${t%% *}" "${t#* }" "$G" --headless "res://tests/${t%% *}.tscn" & p+=($!)
    if [ "${#p[@]}" -ge 3 ]; then wait "${p[0]}" || FAIL=1; p=("${p[@]:1}"); fi
  done
  gate ep2_spatial_fit_test "checks, 0 failed" "$G" --headless --fixed-fps 60 res://tests/ep2_spatial_fit_test.tscn & p+=($!)
  for t in "${p[@]}"; do wait "$t" || FAIL=1; done
  gate ep2_bar_arm_light_test "checks, 0 FAIL" xvfb-run -a -s "-screen 0 960x540x24" "$G" --rendering-driver opengl3 --rendering-method gl_compatibility \
    --audio-driver Dummy --fixed-fps 60 --resolution 960x540 res://tests/ep2_bar_arm_light_test.tscn || FAIL=1
}
case "$MODE" in
  before) shots before; echo "kept in $OUT/before" ;;
  after) [ -d "$OUT/before" ] || echo "NO BEFORE PICTURES: check out the old files, import, run 'before' first"; shots after; board; gates ;;
  gates) gates ;;
  *) echo "before | after | gates"; exit 2 ;;
esac
[ "$FAIL" = 0 ] && echo "INFERNO_GATES: ALL PASS" || echo "INFERNO_GATES: FAIL"
exit "$FAIL"
