#!/usr/bin/env bash
# Installs into a throwaway HOME, checks what the installer made and what the launchers pass on,
# for Account 2, a numbered Account 3 and a named account, with and without shared tools, then uninstalls.
# Touches nothing outside its temp folder.
# Usage: tests/install-test.sh
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export HOME="$T/home"
mkdir -p "$HOME"
export CLAUDE_ICON_SRC="$T/no-such-icon.png"   # icons are tested on their own below

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok   $*"; }

# Fake app and CLI: print what they were started with instead of opening anything.
mkdir -p "$T/fakebin"
# shellcheck disable=SC2016 # the $ is meant for the fake script, not this one
printf '#!/bin/sh\necho "CFG=$CLAUDE_CONFIG_DIR ARGS=$*"\n' > "$T/fakebin/claude-desktop"
cp "$T/fakebin/claude-desktop" "$T/fakebin/claude"
chmod +x "$T/fakebin/"*
export PATH="$T/fakebin:$PATH"

BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"

# --- Account 2 (default) ---
"$REPO/install.sh" >/dev/null
ENTRY="$APPS/claude2-app.desktop"
for f in "$BIN/claude2-app" "$BIN/claude2"; do
  [ -x "$f" ] || fail "$f missing or not executable"
done
pass "launchers installed"
[ -d "$HOME/.claude-alt" ] || fail ".claude-alt not created"
pass ".claude-alt created"
[ -f "$ENTRY" ] || fail "menu entry missing"
grep -qx "Exec=$BIN/claude2-app %U" "$ENTRY" || fail "menu entry Exec line wrong: $(grep '^Exec=' "$ENTRY")"
grep -qx "Name=Claude (Account 2)" "$ENTRY" || fail "menu entry name wrong: $(grep '^Name=' "$ENTRY")"
grep -qx "Icon=claude-desktop" "$ENTRY" || fail "without an icon source, the entry should use Claude's icon"
if grep -q '@[A-Z]*@' "$ENTRY"; then fail "menu entry still has a placeholder"; fi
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
for f in "$BIN/claude2-app" "$BIN/claude2" "$ENTRY" "$BIN/claude2-sync.js"; do
  [ ! -e "$f" ] || fail "$f still there after uninstall"
done
pass "uninstall removes launchers, sync script and menu entry"
[ -d "$HOME/.claude-alt" ] || fail "uninstall deleted .claude-alt"
pass "uninstall keeps .claude-alt"

# --- More accounts: --name ---
"$REPO/install.sh" >/dev/null
"$REPO/install.sh" --name 3 >/dev/null
[ -x "$BIN/claude3-app" ] && [ -x "$BIN/claude3" ] || fail "claude3 launchers missing"
grep -qx "Name=Claude (Account 3)" "$APPS/claude3-app.desktop" || fail "Account 3 menu entry name wrong"
out="$("$BIN/claude3-app")"
[ "$out" = "CFG=$HOME/.claude-3 ARGS=--user-data-dir=$HOME/.config/Claude-3" ] || fail "claude3-app passed: $out"
out="$("$BIN/claude3")"
[ "$out" = "CFG=$HOME/.claude-3 ARGS=" ] || fail "claude3 passed: $out"
out="$("$BIN/claude2-app")"
[ "$out" = "CFG=$HOME/.claude-alt ARGS=--user-data-dir=$HOME/.config/Claude-alt" ] || fail "Account 2 changed by Account 3: $out"
pass "--name 3: claude3, claude3-app, ~/.claude-3, Account 2 unchanged"

"$REPO/install.sh" --name work >/dev/null
grep -qx "Name=Claude (work)" "$APPS/claude-work-app.desktop" || fail "named account menu entry wrong"
out="$("$BIN/claude-work-app")"
[ "$out" = "CFG=$HOME/.claude-work ARGS=--user-data-dir=$HOME/.config/Claude-work" ] || fail "claude-work-app passed: $out"
pass "--name work: claude-work, claude-work-app, ~/.claude-work"

for bad in "1" "a b" "../x"; do
  if "$REPO/install.sh" --name "$bad" >/dev/null 2>&1; then fail "accepted bad name '$bad'"; fi
done
pass "rejects account 1 and unsafe names"

"$REPO/install.sh" --uninstall --name work >/dev/null
"$REPO/install.sh" --uninstall --name 3 >/dev/null
[ ! -e "$BIN/claude3-app" ] && [ ! -e "$APPS/claude3-app.desktop" ] || fail "Account 3 not uninstalled"
[ -x "$BIN/claude2-app" ] && [ -f "$BIN/claude2-sync.js" ] || fail "uninstalling Account 3 touched Account 2"
pass "uninstall --name 3 removes only Account 3"
"$REPO/install.sh" --uninstall >/dev/null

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

  "$REPO/install.sh" --name 3 --shared-tools >/dev/null
  [ -L "$HOME/.claude-3/skills" ] || fail "Account 3 skills not linked"
  cmp -s "$MAIN/settings.json" "$HOME/.claude-3/settings.json" || fail "Account 3 settings not synced"
  pass "shared tools work for Account 3 too"

  "$REPO/install.sh" >/dev/null
  [ ! -e "$ALT/.shared-tools" ] || fail "plain install did not turn the sync off"
  echo '{"theme":"blue"}' > "$MAIN/settings.json"
  "$BIN/claude2" >/dev/null
  grep -q light "$ALT/settings.json" || fail "sync still ran for Account 2 after turning it off"
  "$BIN/claude3" >/dev/null
  grep -q blue "$HOME/.claude-3/settings.json" || fail "turning Account 2's sync off affected Account 3"
  [ -L "$ALT/skills" ] || fail "plain install removed links"
  pass "plain install turns the sync off for that account only and leaves links alone"
  "$REPO/install.sh" --uninstall --name 3 >/dev/null
  "$REPO/install.sh" --uninstall >/dev/null
else
  echo "skip shared-tools tests (node not found)"
fi

# --- Icons ---
if python3 -c "import PIL" 2>/dev/null; then
  python3 - "$T/src.png" <<'PY'
import sys
from PIL import Image, ImageDraw
img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rounded_rectangle((16, 16, 240, 240), 48, fill=(217, 119, 87, 255))   # an orange tile
d.ellipse((90, 90, 166, 166), fill=(255, 255, 255, 255))                 # a white mark
img.save(sys.argv[1])
PY
  CLAUDE_ICON_SRC="$T/src.png" "$REPO/install.sh" --name 3 >/dev/null
  icon="$HOME/.local/share/icons/claude-account-3.png"
  [ -f "$icon" ] || fail "Account 3 icon not generated"
  grep -qx "Icon=$icon" "$APPS/claude3-app.desktop" || fail "menu entry doesn't use the generated icon"
  python3 - "$icon" <<'PY' || fail "generated icon isn't recolored green"
import sys
from PIL import Image
r, g, b, a = Image.open(sys.argv[1]).convert("RGBA").getpixel((40, 128))
sys.exit(0 if g > r and g > b else 1)
PY
  pass "icons: colored Account 3 icon generated and used"
  "$REPO/install.sh" --uninstall --name 3 >/dev/null
  [ ! -e "$icon" ] || fail "uninstall left the icon"
  pass "icons: uninstall removes the icon"
else
  echo "skip icon tests (Pillow not installed)"
fi

echo "All install tests passed."
