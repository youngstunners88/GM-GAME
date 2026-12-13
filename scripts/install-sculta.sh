#!/bin/bash
# Install Sculta (headless parametric 3D modeling: CLI + MCP server) at a pinned version.
#
#   bash scripts/install-sculta.sh            # npm WASM build: `sculta` + `sculta-mcp` on PATH (~1.3 MB, no deps, no install scripts)
#   bash scripts/install-sculta.sh --native   # also build the Rust binaries from the pinned tag -> `sculta-native`, `sculta-native-mcp`
#
# Why --native exists: the npm/WASM build refuses `load("file.glb")` ("filesystem import disabled in sandboxed mode").
# Only the native binary can read an existing model. Everything else is identical.
#
# Idempotent. Pinned 0.4.6 (published 2026-12-07; audited 2026-12-13: zero dependencies, no npm lifecycle scripts,
# the only child process is an optional local `blender` call for .blend export). GPL-3.0: a DEV TOOL ONLY - never ship
# its wasm/binaries inside the game export. The meshes it writes are ours.
# Skill: .claude/skills/sculta-cad-props/SKILL.md
set -euo pipefail

VER="0.4.6"
TAG_COMMIT="48d3a9879a6b3662c47b7647edee0e91d1ef3d6c"   # git rev-parse v0.4.6^{commit}
SRC="${SCULTA_SRC:-$HOME/src/sculta}"
BIN_DIR="$HOME/.local/bin"

if [ "$(sculta --version 2>/dev/null || true)" = "sculta $VER" ]; then
	echo "sculta $VER already installed"
else
	npm install -g "sculta-3d@$VER" >/dev/null
	echo "installed $(sculta --version)"
fi

if [ "${1:-}" = "--native" ]; then
	if [ "$(sculta-native --version 2>/dev/null || true)" = "forma $VER" ]; then
		echo "sculta-native $VER already installed"
		exit 0
	fi
	command -v cargo >/dev/null || { echo "cargo not found - native build needs Rust" >&2; exit 1; }
	[ -d "$SRC/.git" ] || git clone -q https://github.com/wrong-nebula/sculta.git "$SRC"
	git -C "$SRC" fetch -q --tags origin
	git -C "$SRC" checkout -q "v$VER"
	[ "$(git -C "$SRC" rev-parse HEAD)" = "$TAG_COMMIT" ] || { echo "tag v$VER does not match the pinned commit - refusing" >&2; exit 1; }
	(cd "$SRC" && cargo build --release --locked -q)
	mkdir -p "$BIN_DIR"
	# upstream's crates still build as forma / forma-mcp; renamed here so they do not shadow anything
	cp "$SRC/target/release/forma" "$BIN_DIR/sculta-native"
	cp "$SRC/target/release/forma-mcp" "$BIN_DIR/sculta-native-mcp"
	echo "installed sculta-native ($("$BIN_DIR/sculta-native" --version))"
fi
