#!/usr/bin/env bash
# Installs into a throwaway HOME, checks what the installer made and what the launchers pass on,
# then uninstalls and checks the launchers are gone. Touches nothing outside its temp folder.
# Usage: tests/install-test.sh
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export HOME="$T/home"
mkdir -p "$HOME"

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok   $*"; }

# Fake app and CLI: print what they were started with instead of opening anything.
mkdir -p "$T/fakebin"
# shellcheck disable=SC2016 # the $ is meant for the fake script, not this one
printf '#!/bin/sh\necho "CFG=$CLAUDE_CONFIG_DIR ARGS=$*"\n' > "$T/fakebin/claude-desktop"
cp "$T/fakebin/claude-desktop" "$T/fakebin/claude"
chmod +x "$T/fakebin/"*
export PATH="$T/fakebin:$PATH"

"$REPO/install.sh" >/dev/null

BIN="$HOME/.local/bin"
ENTRY="$HOME/.local/share/applications/claude2-app.desktop"
for f in "$BIN/claude2-app" "$BIN/claude2"; do
  [ -x "$f" ] || fail "$f missing or not executable"
done
pass "launchers installed"
[ -d "$HOME/.claude-alt" ] || fail "~/.claude-alt not created"
pass "~/.claude-alt created"
[ -f "$ENTRY" ] || fail "menu entry missing"
grep -qx "Exec=$HOME/.local/bin/claude2-app %U" "$ENTRY" || fail "menu entry Exec line wrong: $(grep '^Exec=' "$ENTRY")"
if grep -q '@HOME@' "$ENTRY"; then fail "menu entry still has @HOME@"; fi
pass "menu entry points at the launcher"
if command -v desktop-file-validate >/dev/null; then
  desktop-file-validate "$ENTRY" || fail "menu entry invalid"
  pass "menu entry valid"
fi

out="$("$BIN/claude2-app" --foo)"
[ "$out" = "CFG=$HOME/.claude-alt ARGS=--user-data-dir=$HOME/.config/Claude-alt --foo" ] || fail "claude2-app passed: $out"
pass "claude2-app sets CLAUDE_CONFIG_DIR and --user-data-dir"

out="$("$BIN/claude2" --bar)"
[ "$out" = "CFG=$HOME/.claude-alt ARGS=--bar" ] || fail "claude2 passed: $out"
pass "claude2 sets CLAUDE_CONFIG_DIR"

"$REPO/install.sh" --uninstall >/dev/null
for f in "$BIN/claude2-app" "$BIN/claude2" "$ENTRY"; do
  [ ! -e "$f" ] || fail "$f still there after uninstall"
done
pass "uninstall removes launchers and menu entry"
[ -d "$HOME/.claude-alt" ] || fail "uninstall deleted ~/.claude-alt"
pass "uninstall keeps ~/.claude-alt"

echo "All install tests passed."
