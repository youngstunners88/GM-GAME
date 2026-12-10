#!/bin/bash
# Install the project's pinned headless Blender (5.2.5 LTS, Linux x64) so every session has `blender` on PATH.
#
# Why a script and not the binary in git: Blender is ~400 MB unpacked; the repo and the itch pack must not carry it.
# This runs from the cloud environment's setup script on every fresh container (see .claude/skills/blender-install/SKILL.md),
# and by hand in any session where `blender` is missing:  bash scripts/install-blender.sh
#
# Idempotent: if the pinned version is already installed it only (re)links it and exits.
# Verified: the archive's SHA-256 is pinned below (from download.blender.org's blender-5.2.5.sha256) and checked before unpacking.
set -euo pipefail

VER="5.2.5"
SERIES="5.2"
SHA256="6a93f1316ea794dec3027129fbc05f48b368184be25a8f993dd0301a6020a204"
NAME="blender-${VER}-linux-x64"
URL="https://download.blender.org/release/Blender${SERIES}/${NAME}.tar.xz"
PREFIX="${BLENDER_PREFIX:-/opt}"
BIN_DIR="${BLENDER_BIN_DIR:-/usr/local/bin}"

link() {
	mkdir -p "$BIN_DIR"
	ln -sf "$PREFIX/$NAME/blender" "$BIN_DIR/blender"
	# a user-level link too, for shells whose PATH starts at ~/.local/bin
	mkdir -p "$HOME/.local/bin" && ln -sf "$PREFIX/$NAME/blender" "$HOME/.local/bin/blender"
}

if [ -x "$PREFIX/$NAME/blender" ]; then
	link
	echo "blender $VER already installed at $PREFIX/$NAME"
	exit 0
fi

# the old manual install place (2026-12-10 session) - move it instead of downloading again
if [ -x "$HOME/tools/$NAME/blender" ]; then
	mkdir -p "$PREFIX"
	mv "$HOME/tools/$NAME" "$PREFIX/$NAME"
	link
	echo "blender $VER moved from ~/tools to $PREFIX/$NAME"
	exit 0
fi

# runtime libraries the official build needs on a slim Ubuntu image (headless: no GUI, but X/GL libs are still loaded)
if command -v apt-get >/dev/null 2>&1; then
	missing=""
	for p in libxi6 libxxf86vm1 libxfixes3 libxrender1 libxkbcommon0 libsm6 libgl1 libegl1; do
		dpkg -s "$p" >/dev/null 2>&1 || missing="$missing $p"
	done
	if [ -n "$missing" ]; then
		(apt-get update -qq && apt-get install -y -qq $missing) >/dev/null 2>&1 || echo "warn: could not install:$missing"
	fi
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
echo "downloading $URL"
curl -sSfL --retry 4 --retry-delay 5 -o "$TMP/$NAME.tar.xz" "$URL"
echo "$SHA256  $TMP/$NAME.tar.xz" | sha256sum -c - >/dev/null
mkdir -p "$PREFIX"
tar -xf "$TMP/$NAME.tar.xz" -C "$PREFIX"
link
"$PREFIX/$NAME/blender" -b --factory-startup --version 2>/dev/null | head -1
