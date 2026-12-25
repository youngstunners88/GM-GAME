#!/usr/bin/env bash
# Install the pinned Godot editor, and with "templates" the web export templates. Exports GODOT_BIN for later steps.
set -euo pipefail
DIR="${RUNNER_TEMP:?}/godot"
mkdir -p "$DIR"; cd "$DIR"
API=https://api.github.com/repos/godotengine/godot-builds/releases/assets
RELEASE=https://github.com/godotengine/godot-builds/releases/download/4.3-stable
fetch() { # url file sha512 fallback
  local auth=()
  [ -z "${GH_API_TOKEN:-}" ] || auth=(-H "Authorization: Bearer ${GH_API_TOKEN}")
  if [ ! -f "$2" ] || ! echo "$3  $2" | sha512sum -c --status -; then
    curl -fsSL --retry 5 --retry-delay 5 --retry-all-errors --connect-timeout 30 --max-time 300 --retry-max-time 180 \
      "${auth[@]}" -H "Accept: application/octet-stream" -o "$2" "$1" \
      || curl -fsSL --retry 5 --retry-delay 10 --retry-all-errors --connect-timeout 30 --max-time 300 -o "$2" "$4"
  fi
  echo "$3  $2" | sha512sum -c -
}
fetch "$API/186100020" editor.zip \
  fd52bb4ba8acc30ca5accd1c566d470ad7282f891ccc0995dfafabcf92bcf76280ce182bf9d80ebd885f3ed2165d01e1fc3f2928436b15498dfbd98656c2a45a \
  "$RELEASE/Godot_v4.3-stable_linux.x86_64.zip"
unzip -qo editor.zip
BIN="$DIR/Godot_v4.3-stable_linux.x86_64"; chmod +x "$BIN"
[ -z "${GITHUB_ENV:-}" ] || echo "GODOT_BIN=$BIN" >> "$GITHUB_ENV"
if [ "${1:-}" = templates ]; then
  fetch "$API/186099742" templates.tpz \
    476366caf0fd45a8f24136cf9cf1dc0bc2b96f7c82d53e5f82200b55aefd07b286d283fd6f1ce29e0de70648c5a51d3b12f96c6d4fafd4e8c4878ecda6406d6a \
    "$RELEASE/Godot_v4.3-stable_export_templates.tpz"
  T="$HOME/.local/share/godot/export_templates/4.3.stable"; mkdir -p "$T"
  unzip -qoj templates.tpz 'templates/*' -d "$T"
fi
"$BIN" --version
