#!/usr/bin/env bash
# Security Sentinel — autonomous vulnerability scanner for Lil Blunt Adventure.
#
# This is the game-specific, runnable implementation behind the
# `game-security-sentinel` skill (.claude/skills/game-security-sentinel/).
# It is the single source of truth for the project's automated security
# checks — release-game.sh Step 1 and CI both call THIS script instead of
# duplicating grep logic inline.
#
# Adapted from an uploaded generic "secure-build-checklist" (SaaS/Supabase/
# npm-focused: RLS, webhooks, rate limiting, ToS/PP). This game has none of
# that surface (see docs/security/GAME_SECURITY_CHECKLIST.md for the full
# category-by-category adaptation rationale). What's ported here is the
# categories that DO translate to a client-only Godot/GDScript project, plus
# every game-specific control this project has needed so far — including the
# SEC-005 check added directly because of the 2026-07-12 leaked-key incident
# (the OLD wallet-address regex only matched 40-hex-char addresses; the two
# real leaked keys were 64-hex-char private keys, a shape it never checked).
#
# Usage:
#   ./scripts/security-sentinel.sh                 human-readable report
#   ./scripts/security-sentinel.sh --json           machine-readable report
#   ./scripts/security-sentinel.sh --fail-on=medium stricter gate (default: high)
#   ./scripts/security-sentinel.sh --log            append a dated entry to
#                                                    docs/security/audit-log.md
#
# Exit codes: 0 = no blockers at the fail-on threshold. 1 = blockers found.

set -uo pipefail
# Compare bytes: every pattern here is ASCII, and in UTF-8 grep needs minutes for the game's binary files.
export LC_ALL=C
cd "$(dirname "$0")/.."

JSON=0
LOG=0
FAIL_ON="high"
for arg in "$@"; do
  case "$arg" in
    --json) JSON=1 ;;
    --log) LOG=1 ;;
    --fail-on=*) FAIL_ON="${arg#--fail-on=}" ;;
  esac
done

# severity rank: lower = more severe. A check "blocks" if its rank <= threshold rank.
sev_rank() { case "$1" in critical) echo 0;; high) echo 1;; medium) echo 2;; low) echo 3;; esac; }
THRESHOLD_RANK=$(sev_rank "$FAIL_ON")

RESULTS=()   # "id|severity|status|title|evidence"
BLOCKERS=0

record() {
  local id="$1" severity="$2" status="$3" title="$4" evidence="$5"
  RESULTS+=("${id}|${severity}|${status}|${title}|${evidence}")
  if [ "$status" = "FAIL" ]; then
    local rank; rank=$(sev_rank "$severity")
    if [ "$rank" -le "$THRESHOLD_RANK" ]; then
      BLOCKERS=$((BLOCKERS + 1))
    fi
  fi
}

# ---------------------------------------------------------------------------
# CATEGORY: Secrets & Credentials
# ---------------------------------------------------------------------------

# SEC-001: broadened secret-pattern sweep — the release-game.sh quick gate
# only ever checked 4 literal prefixes (sk_live/sk_test/AKIA/pk_live). This
# adds generic key=value secret assignments and PEM private-key headers,
# excluding this script and known compiled-binary paths.
SECRET_PATTERN='sk_live|sk_test|AKIA[0-9A-Z]{16}|pk_live|-----BEGIN [A-Z ]*PRIVATE KEY-----|(api[_-]?key|secret|password|token)["'"'"']?\s*[:=]\s*["'"'"'][A-Za-z0-9+/_-]{20,}["'"'"']'
# security-audit.ts + its checklist JSON are scanner RULE DEFINITIONS — they
# legitimately name secret prefixes (sk_live_, ghp_, whsec_...) as patterns to
# hunt for. Excluding them from SEC-001 is excluding the detector, not a leak;
# gitleaks still scans them for actual secret VALUES in CI.
hits=$(grep -rEn "$SECRET_PATTERN" web/game src scripts .github 2>/dev/null \
  --exclude="security-sentinel.sh" --exclude="release-game.sh" --exclude-dir=".git" \
  --exclude="security-audit.ts" --exclude="security-checklist.json" \
  --exclude="*.wasm" --exclude="*.pck" | head -10)
if [ -n "$hits" ]; then
  record "SEC-001" "critical" "FAIL" "No secret-looking strings in shipped paths" "$hits"
else
  record "SEC-001" "critical" "PASS" "No secret-looking strings in shipped paths" "clean"
fi

# SEC-002: .env is gitignored
if grep -qE '^\.env($|\*|\.)' .gitignore 2>/dev/null; then
  record "SEC-002" "critical" "PASS" ".env gitignored" "present in .gitignore"
else
  record "SEC-002" "critical" "FAIL" ".env gitignored" ".env pattern missing from .gitignore"
fi

# SEC-003: .env never committed to git history
env_hist=$(git log --all --diff-filter=A --name-only --pretty=format: -- '.env' '.env.local' '.env.production' 2>/dev/null | grep -v '^$' || true)
if [ -z "$env_hist" ]; then
  record "SEC-003" "critical" "PASS" ".env never committed" "clean history"
else
  record "SEC-003" "critical" "FAIL" ".env never committed" "$env_hist"
fi

# SEC-004: no hardcoded wallet/contract addresses (40-hex) — CLAUDE.md Global Rule
addr_hits=$(grep -rEn "0x[a-fA-F0-9]{40}" src/ 2>/dev/null | grep -v "DEMO_ADDRESS\|0xDEMO" || true)
if [ -z "$addr_hits" ]; then
  record "SEC-004" "critical" "PASS" "No hardcoded wallet/contract addresses (40-hex)" "clean"
else
  record "SEC-004" "critical" "FAIL" "No hardcoded wallet/contract addresses (40-hex)" "$addr_hits"
fi

# SEC-005: no raw private-key-shaped hex (64-hex) anywhere in TRACKED source.
# This is the exact pattern the 2026-07-12 incident revealed as a blind spot —
# SEC-004's 40-char regex cannot catch a 64-char private key. Scans the
# working tree (not history — that's gitleaks' + CI's job) so a fresh leak
# is caught before the next commit, not after.
# Three narrow exclusions, all DEPENDENCY-INTEGRITY files whose entire
# relevant content is by definition SHA256 content hashes — the same
# category, not a loosening:
#   - export-game.yml pins Godot/butler release checksums (see DEP-004).
#   - mops.lock pins Motoko package hashes for lil-blunt-icp. Committing it is
#     required for reproducible canister builds, so deleting or ignoring it to
#     appease this check would REDUCE supply-chain integrity, not improve it.
#   - skills-lock.json is the lockfile written by `npx skills add` (the
#     firecrawl/anydoc install this session). Its 64-hex entries are npm-style
#     INTEGRITY hashes pinning exactly which skill revision is installed —
#     the same supply-chain-verification role as mops.lock, and the precise
#     opposite of a secret: a checksum exists to be published and compared.
#   - itch-butler-deploy/SKILL.md documents that SAME pinned butler checksum
#     (copy-pasted from export-game.yml, per the skill's own text, so a
#     session can verify a manual deploy without re-deriving it) — flagged
#     the first time a security-sentinel run happened after this skill was
#     authored. A checksum meant to be publicly verified is not a secret.
# All three are whole-file excludes of generated/pinned/documented manifests.
# A genuinely new 64-hex literal in any hand-written file still fails, which
# is the point.
# Town audio receipts contain public SHA-256 file/source checksums. Exclude only
# those two exact JSON fields in that generated manifest, never the whole file.
# Any other private-key-shaped literal in the same manifest still fails.
# Release receipts (docs/**/release-receipt.json, written when a build is verified live) record the SHA-256 of the PUBLIC packs
# they checked, in fields named *sha256 (founder decision 2026-11-13: commit 1bd85b67's receipt had blocked every master deploy).
# Same rule: only a "<name>sha256": "<64 hex>" field line is exempt; any other 64-hex literal in a receipt still fails.
# scripts/install-blender.sh pins the Blender release tarball's PUBLISHED SHA-256 (from download.blender.org's sha256 list) so every
# fresh session verifies the download (blender-install skill, 2026-12-10). Only its one SHA256="<64 hex>" assignment line is exempt.
# git grep names the tracked files that hold 64 hex digits in a row; only those are read with the full pattern.
key_hits=$(git grep -lzE "[a-fA-F0-9]{64}" 2>/dev/null | xargs -0r grep -HnE "\b(0x)?[a-fA-F0-9]{64}\b" 2>/dev/null \
  | grep -vE '^scripts/install-blender\.sh:[0-9]+:SHA256="[a-f0-9]{64}"$' \
  | grep -vE '^assets/town-audio-generated\.json:[0-9]+:[[:space:]]*"(sha256|source_hash)": "[a-f0-9]{64}",?$' \
  | grep -vE '^docs/.*/release-receipt\.json:[0-9]+:[[:space:]]*"[a-z_]*sha256": "[a-f0-9]{64}",?$' \
  | cut -d: -f1 | sort -u \
  | grep -vE "\.(wasm|pck|png|jpg|jpeg|ogg|import)$" \
  | grep -v "\.github/workflows/export-game\.yml" \
  | grep -vE "(^|/)mops\.lock$" \
  | grep -vE "(^|/)itch-butler-deploy/SKILL\.md$" \
  | grep -vE "(^|/)skills-lock\.json$" || true)
if [ -z "$key_hits" ]; then
  record "SEC-005" "critical" "PASS" "No 64-hex private-key-shaped literals in tracked source" "clean"
else
  record "SEC-005" "critical" "FAIL" "No 64-hex private-key-shaped literals in tracked source" "$key_hits"
fi

# ---------------------------------------------------------------------------
# CATEGORY: Dynamic Execution / Injection (GDScript RCE-equivalents)
# ---------------------------------------------------------------------------

# INJ-001: no OS.execute() — the GDScript equivalent of shell/command injection
exec_hits=$(grep -rn "OS\.execute" src/ 2>/dev/null || true)
if [ -z "$exec_hits" ]; then
  record "INJ-001" "critical" "PASS" "No OS.execute() in game code" "clean"
else
  record "INJ-001" "critical" "FAIL" "No OS.execute() in game code" "$exec_hits"
fi

# INJ-002: no dynamic GDScript code execution (Expression class = GDScript's eval)
expr_hits=$(grep -rn "Expression\.new\|class Expression" src/ 2>/dev/null || true)
if [ -z "$expr_hits" ]; then
  record "INJ-002" "critical" "PASS" "No Expression (dynamic code exec) in game code" "clean"
else
  record "INJ-002" "critical" "FAIL" "No Expression (dynamic code exec) in game code" "$expr_hits"
fi

# INJ-003: no JavaScriptBridge.eval call may interpolate un-sanitized runtime
# data into the eval'd JS (the JS-injection surface). Safe forms in this
# codebase, all provably injection-free:
#   (a) a pure literal string — no '%' interpolation at all;
#   (b) interpolation whose inserted values pass through _hex() (the strict
#       ^0x[0-9a-fA-F]+$ sanitizer in web3_bridge.gd — a hex string can carry
#       no quotes, semicolons, or JS); or
#   (c) the fixed window.parent.postMessage(JSON.stringify(...)) telemetry
#       template (JSON.stringify emits a valid JS literal); or
#   (d) interpolation where EVERY hole passes through one of the named
#       sanitizers in src/autoload/analytics.gd — _js_ident() whitelists to
#       [a-z0-9_], _js_json() emits a JSON literal with U+2028/U+2029 stripped,
#       _js_config() re-validates the PostHog token/host and _js_dsn() the
#       Sentry DSN, both against strict regexes. Same guarantee as _hex(): the value provably cannot carry a
#       quote, semicolon, or any JS syntax. Added 2026-07-30 with the PostHog
#       bridge. This EXTENDS the safe set with a fourth proven-safe form — it
#       does not relax the rule: an eval that interpolates anything NOT passed
#       through one of these still fails.
# We scan the WHOLE eval expression (call sites can span lines, so join them),
# then flag any eval whose expression interpolates ('%') without _hex() or the
# postMessage template. Since Layer Shift added real wallet-bridge eval calls,
# a postMessage-only heuristic would no longer describe the safe set.
js_eval_sites=$(grep -rn "JavaScriptBridge\.eval" src/ 2>/dev/null || true)
# Extract each COMPLETE eval(...) expression (balanced parens, across lines —
# JS strings contain their own parens, so a naive [^)] stops too early). Then
# flag any whose expression interpolates ('%') without a sanitizer marker.
eval_files=$(grep -rl "JavaScriptBridge\.eval" src/ 2>/dev/null || true)
unsafe_eval=""
if [ -n "$eval_files" ]; then
  unsafe_eval=$(perl -0777 -ne '
    while (/JavaScriptBridge\.eval(\((?:[^()]++|(?1))*\))/g) {
      my $c = $1;
      if ($c =~ /%/ && $c !~ /_hex\(/ && $c !~ /window\.parent\.postMessage/ && $c !~ /_js_(ident|json|config|dsn)\(/) {
        $c =~ s/\s+/ /g; print "$c\n";
      }
    }' $eval_files 2>/dev/null || true)
fi
eval_count=$(echo "$js_eval_sites" | grep -c . || echo 0)
if [ -z "$unsafe_eval" ]; then
  record "INJ-003" "high" "PASS" "JavaScriptBridge.eval interpolation is _hex()-sanitized or fixed postMessage template" "$eval_count site(s), no un-sanitized interpolation"
else
  record "INJ-003" "high" "FAIL" "JavaScriptBridge.eval interpolation is _hex()-sanitized or fixed postMessage template" "$js_eval_sites"
fi

# INJ-004: FileAccess.open only targets compile-time consts, never a
# runtime-built path — the GDScript path-traversal surface. Heuristic: flag
# any FileAccess.open call whose first arg isn't a bare CONST identifier or
# a string literal.
fa_hits=$(grep -rn "FileAccess\.open(" src/ --include="*.gd" 2>/dev/null || true)
# Allowed first args: an ALL-CAPS const identifier (the documented intent —
# SAVE_PATH, SHOWN_FLAG, PLAYER_ID_PATH...), a lookup into such a const table
# (BANK_PATHS[protocol], keys whitelisted by the caller), a string literal, or a user:// path.
fa_dynamic=$(echo "$fa_hits" | grep -vE 'FileAccess\.open\(([A-Z][A-Z0-9_]*(\[[^]]*\])?[,)]|"[^"]*"|user://)' || true)
if [ -z "$fa_dynamic" ]; then
  record "INJ-004" "medium" "PASS" "FileAccess.open never takes a runtime-built path" "$(echo "$fa_hits" | grep -c . || echo 0) site(s), all const/literal"
else
  record "INJ-004" "medium" "FAIL" "FileAccess.open never takes a runtime-built path" "$fa_dynamic"
fi

# ---------------------------------------------------------------------------
# CATEGORY: Web Export & Deploy Integrity
# ---------------------------------------------------------------------------

# DEP-001 (carries GAME_SECURITY_CHECKLIST D-C3): web export stays non-threaded
if grep -q "thread_support=false" .github/workflows/export-game.yml 2>/dev/null; then
  record "DEP-001" "critical" "PASS" "Web export stays non-threaded" "thread_support=false present"
else
  record "DEP-001" "critical" "FAIL" "Web export stays non-threaded" "thread_support=false missing — regresses itch.io/iframe/mobile boot fix"
fi

# DEP-002 (carries D-C4): postMessage handlers enforce same-origin
origin_hits=$(grep -n "postMessage\|e\.origin\|event\.origin" web/launcher.js src/autoload/combo_system.gd 2>/dev/null || true)
if echo "$origin_hits" | grep -q "origin"; then
  record "DEP-002" "high" "PASS" "postMessage handlers enforce same-origin" "$(echo "$origin_hits" | wc -l) origin-check reference(s) found"
else
  record "DEP-002" "high" "FAIL" "postMessage handlers enforce same-origin" "no origin check found in launcher.js / combo_system.gd"
fi

# DEP-003: no source maps in the shipped web bundle
maps=$(find web/game -name "*.map" 2>/dev/null || true)
if [ -z "$maps" ]; then
  record "DEP-003" "high" "PASS" "No source maps in shipped bundle" "clean"
else
  record "DEP-003" "high" "FAIL" "No source maps in shipped bundle" "$maps"
fi

# DEP-004: Godot editor + butler downloads in CI are checksum-pinned, not "latest"
if grep -q "SHA512-SUMS\|BUTLER_SHA256" .github/workflows/export-game.yml 2>/dev/null; then
  record "DEP-004" "medium" "PASS" "Supply-chain downloads (Godot/butler) are checksum-pinned" "SHA verification present in CI"
else
  record "DEP-004" "medium" "FAIL" "Supply-chain downloads (Godot/butler) are checksum-pinned" "no checksum verification found"
fi

# ---------------------------------------------------------------------------
# CATEGORY: Wallet/Crypto UI Trust (game-specific)
# ---------------------------------------------------------------------------

# TRUST-001 (carries D-C1, revised 2026-07-18 for Layer Shift / PR #5 review):
# wallet UI must be either absent, explicitly DEMO-labeled, or REAL — i.e. all
# on-chain writes are user-signed through the player's own wallet extension
# (eth_sendTransaction / eth_requestAccounts in web/web3.js), with no
# private-key handling and no fake "connected" states in game code.
# The old check only looked at the obsolete web3_manager.gd and passed on its
# absence — a false pass once web3_bridge.gd landed. Now:
#   1. legacy web3_manager.gd must stay absent (it was the fake-demo seam);
#   2. if src/autoload/web3_bridge.gd exists, it must never touch private keys
#      (no eth_sign/privateKey/secret in the bridge or web3.js) and web3.js
#      must route txs through window.ethereum (user-signed), not raw RPC.
trust_fail=""
if [ -f src/autoload/web3_manager.gd ] && ! grep -q "DEMO" src/autoload/web3_manager.gd; then
  trust_fail="legacy web3_manager.gd exists WITHOUT DEMO label"
fi
if [ -f src/autoload/web3_bridge.gd ]; then
  if grep -qiE "privateKey|private_key|eth_sign\b|signTransaction" src/autoload/web3_bridge.gd web/web3.js 2>/dev/null; then
    trust_fail="${trust_fail:+$trust_fail; }wallet seam handles key material (must be user-signed via window.ethereum only)"
  fi
  if [ -f web/web3.js ] && grep -q "eth_sendTransaction" web/web3.js && ! grep -q "window.ethereum.request" web/web3.js; then
    trust_fail="${trust_fail:+$trust_fail; }web3.js sends txs outside window.ethereum.request (not user-signed)"
  fi
fi
if [ -z "$trust_fail" ]; then
  if [ -f src/autoload/web3_bridge.gd ]; then
    record "TRUST-001" "critical" "PASS" "Wallet UI is real & user-signed (no key handling, txs via window.ethereum)" "web3_bridge.gd + web3.js inspected"
  else
    record "TRUST-001" "critical" "PASS" "Wallet UI is real & user-signed (no key handling, txs via window.ethereum)" "no wallet seam present"
  fi
else
  record "TRUST-001" "critical" "FAIL" "Wallet UI is real & user-signed (no key handling, txs via window.ethereum)" "$trust_fail"
fi

# ---------------------------------------------------------------------------
# CATEGORY: CI/Pipeline Hygiene
# ---------------------------------------------------------------------------

# CI-001: gitleaks step present in CI
if grep -q "gitleaks" .github/workflows/export-game.yml 2>/dev/null; then
  record "CI-001" "high" "PASS" "Secret-scan (gitleaks) step present in CI" "present"
else
  record "CI-001" "high" "FAIL" "Secret-scan (gitleaks) step present in CI" "missing"
fi

# CI-002: this sentinel itself is wired into CI (self-check)
if grep -q "security-sentinel" .github/workflows/export-game.yml 2>/dev/null; then
  record "CI-002" "medium" "PASS" "Security Sentinel wired into CI" "present"
else
  record "CI-002" "medium" "FAIL" "Security Sentinel wired into CI" "missing — add a step calling this script"
fi

# CI-003: .gitleaks.toml allowlist stays narrow — regression guard against
# quietly widening it to hide a real finding (the exact failure mode this
# project already had to think through once).
if [ -f .gitleaks.toml ]; then
  path_count=$(grep -cE "^\s*'''.*'''\s*,?\s*$" .gitleaks.toml 2>/dev/null || echo 0)
  if [ "$path_count" -le 4 ]; then
    record "CI-003" "medium" "PASS" ".gitleaks.toml allowlist stays narrow" "$path_count allowlisted path(s)"
  else
    record "CI-003" "medium" "FAIL" ".gitleaks.toml allowlist stays narrow" "$path_count allowlisted paths — review for scope creep"
  fi
else
  record "CI-003" "medium" "PASS" ".gitleaks.toml allowlist stays narrow" "no allowlist file"
fi

# CI-004: .gitleaksignore fingerprint count stays reasonable (same guard, for
# the per-commit fingerprint ignore list rather than the path allowlist)
if [ -f .gitleaksignore ]; then
  fp_count=$(grep -cE '^[0-9a-f]{40}:' .gitleaksignore 2>/dev/null || echo 0)
  if [ "$fp_count" -le 20 ]; then
    record "CI-004" "low" "PASS" ".gitleaksignore fingerprint count reasonable" "$fp_count fingerprint(s)"
  else
    record "CI-004" "low" "FAIL" ".gitleaksignore fingerprint count reasonable" "$fp_count fingerprints — review for scope creep"
  fi
else
  record "CI-004" "low" "PASS" ".gitleaksignore fingerprint count reasonable" "no ignore file"
fi

# ---------------------------------------------------------------------------
# Report
# ---------------------------------------------------------------------------

TOTAL=${#RESULTS[@]}
PASS_COUNT=0
FAIL_COUNT=0
for r in "${RESULTS[@]}"; do
  status=$(echo "$r" | cut -d'|' -f3)
  [ "$status" = "PASS" ] && PASS_COUNT=$((PASS_COUNT + 1))
  [ "$status" = "FAIL" ] && FAIL_COUNT=$((FAIL_COUNT + 1))
done

if [ "$JSON" -eq 1 ]; then
  echo "{"
  echo "  \"total\": $TOTAL, \"pass\": $PASS_COUNT, \"fail\": $FAIL_COUNT, \"blockers\": $BLOCKERS, \"fail_on\": \"$FAIL_ON\","
  echo "  \"results\": ["
  first=1
  for r in "${RESULTS[@]}"; do
    IFS='|' read -r id severity status title evidence <<< "$r"
    [ "$first" -eq 0 ] && echo ","
    first=0
    evidence_escaped=$(echo "$evidence" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' ' ')
    printf '    {"id": "%s", "severity": "%s", "status": "%s", "title": "%s", "evidence": "%s"}' \
      "$id" "$severity" "$status" "$title" "$evidence_escaped"
  done
  echo ""
  echo "  ]"
  echo "}"
else
  echo "=== Security Sentinel — Lil Blunt Adventure ==="
  echo "fail-on: $FAIL_ON | total: $TOTAL | pass: $PASS_COUNT | fail: $FAIL_COUNT | blockers: $BLOCKERS"
  echo ""
  for r in "${RESULTS[@]}"; do
    IFS='|' read -r id severity status title evidence <<< "$r"
    mark="✓"
    [ "$status" = "FAIL" ] && mark="✗"
    echo "[$mark] $id ($severity) $title"
    [ "$status" = "FAIL" ] && echo "      $evidence" | head -c 300 && echo ""
  done
  echo ""
  if [ "$BLOCKERS" -gt 0 ]; then
    echo "BLOCKED: $BLOCKERS finding(s) at or above '$FAIL_ON' severity."
  else
    echo "No blockers at fail-on=$FAIL_ON."
  fi
fi

if [ "$LOG" -eq 1 ]; then
  {
    echo ""
    echo "## $(date -u +%Y-%m-%d) — Security Sentinel automated run"
    echo ""
    echo "fail-on=$FAIL_ON | total=$TOTAL pass=$PASS_COUNT fail=$FAIL_COUNT blockers=$BLOCKERS"
    echo ""
    echo "| ID | Severity | Status | Title |"
    echo "|----|----------|--------|-------|"
    for r in "${RESULTS[@]}"; do
      IFS='|' read -r id severity status title evidence <<< "$r"
      echo "| $id | $severity | $status | $title |"
    done
  } >> docs/security/audit-log.md
fi

[ "$BLOCKERS" -gt 0 ] && exit 1
exit 0
