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
[ -d "$HOME/.claude-alt" ] || fail ".claude-alt not created"
pass ".claude-alt created"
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
[ -d "$HOME/.claude-alt" ] || fail "uninstall deleted .claude-alt"
pass "uninstall keeps .claude-alt"

# --- Option C: --shared-tools ---
MAIN="$HOME/.claude"; ALT="$HOME/.claude-alt"
mkdir -p "$MAIN/skills/demo" "$MAIN/agents" "$MAIN/hooks" "$MAIN/plugins"
echo "# main" > "$MAIN/CLAUDE.md"
echo '{"theme":"dark"}' > "$MAIN/settings.json"
echo '{"mcpServers":{"shared":{"command":"a"}}}' > "$HOME/.claude.json"
echo '{"mcpServers":{"own":{"command":"b"}},"oauthAccount":{"x":"second"}}' > "$ALT/.claude.json"
echo "# old" > "$ALT/CLAUDE.md"
mkdir -p "$ALT/history-stays"

if command -v node >/dev/null; then
  "$REPO/install.sh" --shared-tools >/dev/null
  for d in skills agents hooks plugins CLAUDE.md; do
    [ -L "$ALT/$d" ] && [ "$(readlink "$ALT/$d")" = "$MAIN/$d" ] || fail "$d not linked to the main account"
  done
  [ -d "$ALT/skills/demo" ] || fail "shared skills not visible"
  pass "shared tools: skills, agents, hooks, plugins and CLAUDE.md linked"
  [ "$(cat "$ALT/CLAUDE.md.bak")" = "# old" ] || fail "old CLAUDE.md not kept as .bak"
  pass "shared tools: old CLAUDE.md kept as CLAUDE.md.bak"
  cmp -s "$MAIN/settings.json" "$ALT/settings.json" || fail "settings.json not copied"
  [ ! -L "$ALT/settings.json" ] || fail "settings.json should be a copy, not a link"
  pass "shared tools: settings.json copied"
  node -e '
    const j = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (!j.mcpServers.shared || !j.mcpServers.own) process.exit(1);
    if (!j.oauthAccount || j.oauthAccount.x !== "second") process.exit(2);
  ' "$ALT/.claude.json" || fail "MCP servers not merged, or account data touched"
  pass "shared tools: MCP servers merged, account data left alone"
  [ -d "$ALT/history-stays" ] || fail "second account's own files touched"
  pass "shared tools: second account's own files untouched"

  echo '{"theme":"light"}' > "$MAIN/settings.json"
  "$BIN/claude2" >/dev/null
  grep -q light "$ALT/settings.json" || fail "launcher did not sync settings"
  pass "shared tools: launchers sync settings before starting"

  "$REPO/install.sh" --shared-tools >/dev/null
  pass "shared tools: re-running is safe"

  "$REPO/install.sh" >/dev/null
  [ ! -e "$BIN/claude2-sync.js" ] || fail "plain install did not turn the sync off"
  [ -L "$ALT/skills" ] || fail "plain install removed links"
  pass "plain install turns the sync off and leaves links alone"
  "$REPO/install.sh" --uninstall >/dev/null
else
  echo "skip shared-tools tests (node not found)"
fi

echo "All install tests passed."
