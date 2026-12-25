#!/usr/bin/env bash
# Release presence gate for the Episode 2 town (skill ep2-townfolk-presence).
# "On master" is not "in the build": the townspeople, the openings kit, Rich & Utah, the jail and Logan live in the STREAMED
# ep2_extras.pck, and a pack that silently lost one of them ships a town with the old puppets / blank boards / no lake.
# This fails the build unless every path the game asks the pack for is really inside the files that get deployed.
#   scripts/check-ep2-extras-pack.sh [web/game]   (default web/game; run after the extras are packed)
# Godot stores each pck entry's path as plain text, so grep -a on the pack is a faithful "is it in there" test.
set -u
cd "$(git rev-parse --show-toplevel)"
dir="${1:-web/game}"
extras="$dir/ep2_extras.pck"
main="$dir/index.pck"
fail=0
miss() { echo "✗ MISSING from $1: $2"; fail=1; }

[ -f "$extras" ] || { echo "✗ $extras does not exist - Episode 2's new art would not reach players"; exit 1; }
[ -f "$main" ]   || { echo "✗ $main does not exist"; exit 1; }

# 1. every extras path the loader names (kit with openings, Armory, Rich, Utah, jail, accomplice)
mapfile -t named < <(grep -oE 'res://src/episode2/extras/[A-Za-z0-9_./-]+\.(glb|png|jpg)' src/episode2/ep2_extras.gd | sort -u)
# 2. everything under extras/ that the repo ships (people, Logan, lake) - a file removed from the pack is a symptom
mapfile -t onrepo < <(git ls-files 'src/episode2/extras/*' | grep -E '\.(glb|png|jpg)$' | sed 's#^#res://#')
# kept in the repo on purpose, not in the download: must really be absent, and nothing in the game may ask for it
mapfile -t home < <(grep -vE '^#|^[[:space:]]*$' tools/ep2_extras/not_shipped.txt)
stays_home() { local h; for h in "${home[@]}"; do [[ "$1" == "$h"* ]] && return 0; done; return 1; }
for h in "${home[@]}"; do
  grep -aqF "$h" "$extras" && { echo "✗ $h is listed as not shipped but is in ep2_extras.pck"; fail=1; }
  grep -rqF "$h" src --include='*.gd' --include='*.tscn' --include='*.tres' && { echo "✗ the game names $h, which is listed as not shipped"; fail=1; }
done
for p in "${named[@]}" "${onrepo[@]}"; do
  rel=${p#res://}
  stays_home "$rel" && continue
  grep -aqF "$rel" "$extras" || miss "ep2_extras.pck" "$rel"
done
mapfile -t roster < <(python3 - <<'PY'
import re
from pathlib import Path
source=Path('src/episode2/actors/ep2_town_people.gd').read_text().split('const ROSTER: Array = [',1)[1].split('\n]',1)[0]
for name in re.findall(r'"file": "([^"]+\.glb)"',source): print('src/episode2/extras/people/'+name)
PY
)
[ "${#roster[@]}" -ge 13 ] || { echo "✗ public roster has fewer than thirteen supplied figures"; fail=1; }
for rel in "${roster[@]}"; do
  grep -aqF "$rel" "$extras" || miss "ep2_extras.pck" "$rel"
done
# Canonical stable rigs stream from assets/town; their remaps must be in extras,
# and must not accidentally pull the imported character families into main.
for stem in dude_stable_owner stable_assistant; do
  rel="src/episode2/assets/town/$stem.glb.import"
  grep -aqF "$rel" "$extras" || miss "ep2_extras.pck" "$rel"
  if grep -aqF "$rel" "$main"; then
    echo "✗ stable rig unexpectedly bundled in main: $rel"; fail=1
  fi
done
printf '%s\n' "${onrepo[@]}" | grep -q 'extras/lake/logan.glb'      || { echo "✗ Logan (extras/lake/logan.glb) is not in the repo's extras"; fail=1; }
printf '%s\n' "${onrepo[@]}" | grep -q 'extras/folk/rich_armory2.glb' || { echo "✗ Rich v2 (extras/folk/rich_armory2.glb) is not in the repo's extras"; fail=1; }
printf '%s\n' "${onrepo[@]}" | grep -q 'extras/folk/utah_armory2.glb' || { echo "✗ Utah v2 (extras/folk/utah_armory2.glb) is not in the repo's extras"; fail=1; }

# Official Jack Hammer must ship; a stale JPEG remap would win the old loader's extension search.
rel="src/episode2/extras/town/posters/town_posters_builder.gd"
grep -aqF "$rel" "$extras" || miss "ep2_extras.pck" "$rel"
rel="src/episode2/extras/town/posters/wanted_billboard.gd"
grep -aqF "$rel" "$extras" || miss "ep2_extras.pck" "$rel"
rel="src/episode2/extras/town/posters/poster_jack_hammer.png.import"
grep -aqF "$rel" "$extras" || miss "ep2_extras.pck" "$rel"
if grep -aqF 'src/episode2/extras/town/posters/poster_jack_hammer.jpg' "$extras"; then
  echo "✗ retired Jack Hammer JPEG still resolves in extras"; fail=1
fi

# The hotel must mount the agreed architecture/signage and all three hosts rather than silently fall back.
hotel=(town/grand_hotel_refit.glb town/grand_hotel_lexy.jpg
       people/hotel_window_garnet.glb people/hotel_window_peacock.glb people/hotel_window_violet.glb)
for asset in "${hotel[@]}"; do
  rel="src/episode2/extras/$asset.import"
  grep -aqF "$rel" "$extras" || miss "ep2_extras.pck" "$rel"
done

# 3. the scenes the player flow runs through must be in the main pack (chamber chain: town -> the ride -> Logan's Lake)
for s in gold_town lake_trail logans_lake; do
  grep -aqF "src/episode2/chamber/$s.tscn" "$main" || miss "index.pck" "src/episode2/chamber/$s.tscn"
done
# 4. the player flow actually leads to the lake: the town's last beat hands off to the ride (fix pack 2026-10-27), the ride hands off
#    to the lake, and the session root can build both
grep -q 'next_chamber": "lake_trail"' src/episode2/chamber/gold_town.gd          || { echo "✗ gold_town no longer hands off to lake_trail"; fail=1; }
grep -q 'next_chamber": "logans_lake"' src/episode2/chamber/lake_trail.gd        || { echo "✗ lake_trail no longer hands off to logans_lake"; fail=1; }
grep -q '"lake_trail": preload' src/episode2/session/ep2_session_root.gd         || { echo "✗ Ep2SessionRoot has no lake_trail chamber"; fail=1; }
grep -q '"logans_lake": preload' src/episode2/session/ep2_session_root.gd         || { echo "✗ Ep2SessionRoot has no logans_lake chamber"; fail=1; }

[ $fail = 0 ] && echo "✓ ep2 presence gate: ${#named[@]} named + ${#onrepo[@]} shipped extras are in ep2_extras.pck; town and lake scenes are in index.pck" || echo "✗ ep2 presence gate FAILED - the build would ship without part of the Episode 2 town"
exit $fail
