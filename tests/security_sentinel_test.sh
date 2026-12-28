#!/usr/bin/env bash
# The security sentinel finds planted keys: runs it in a small throwaway repository.
# Usage: bash tests/security_sentinel_test.sh [path of the sentinel to test]
set -uo pipefail
sentinel=$(realpath "${1:-$(dirname "$0")/../scripts/security-sentinel.sh}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
key=$(printf 'ab12%.0s' {1..16})
failed=0
checks=0

fresh() {
  rm -rf "$tmp/repo"
  mkdir -p "$tmp/repo/scripts" "$tmp/repo/src" "$tmp/repo/docs/a" "$tmp/repo/assets"
  cp "$sentinel" "$tmp/repo/scripts/security-sentinel.sh"
  git -C "$tmp/repo" init -q
}

expect() { # label, PASS or FAIL, check id
  git -C "$tmp/repo" add -A
  local got
  got=$(bash "$tmp/repo/scripts/security-sentinel.sh" --json | grep -o "\"id\": \"$3\", \"severity\": \"critical\", \"status\": \"[A-Z]*\"" | grep -oE 'PASS|FAIL')
  checks=$((checks + 1))
  if [ "$got" = "$2" ]; then echo "  [PASS] $1"; else echo "  [FAIL] $1: wanted $2, got ${got:-nothing}"; failed=$((failed + 1)); fi
}

fresh; echo "nothing" > "$tmp/repo/src/a.gd"
expect "a clean repository passes" PASS SEC-005
fresh; echo "var k = \"$key\"" > "$tmp/repo/src/a.gd"
expect "a key in a script" FAIL SEC-005
fresh; echo "var k = \"0x$key\"" > "$tmp/repo/src/a.gd"
expect "a key that starts with 0x" FAIL SEC-005
fresh; echo "é${key}é" > "$tmp/repo/src/a.txt"
expect "a key between accented letters" FAIL SEC-005
fresh; echo "k $key" > "$tmp/repo/src/a file.txt"
expect "a key in a file with a space in its name" FAIL SEC-005
fresh; echo "k $key" > "$tmp/repo/.hidden.txt"
expect "a key in a hidden file" FAIL SEC-005
fresh; echo "k ${key}ab" > "$tmp/repo/src/a.txt"
expect "66 digits are not a key" PASS SEC-005
fresh; echo "\"sha256\": \"$key\"," > "$tmp/repo/assets/town-audio-generated.json"
expect "a published checksum in the audio receipt" PASS SEC-005
fresh; echo "\"other\": \"$key\"," > "$tmp/repo/assets/town-audio-generated.json"
expect "any other field in the audio receipt" FAIL SEC-005
fresh; echo "api_key = \"$(printf 'Zz9%.0s' {1..8})\"" > "$tmp/repo/src/a.gd"
expect "an api key in a script" FAIL SEC-001
fresh; echo "x 0x$(printf 'ab12%.0s' {1..10})" > "$tmp/repo/src/a.gd"
expect "a wallet address in a script" FAIL SEC-004

echo "SECURITY_SENTINEL: $checks checks, $failed failed"
[ "$failed" -eq 0 ]
