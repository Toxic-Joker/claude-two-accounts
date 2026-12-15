#!/usr/bin/env bash
# Installs a second-account launcher for the Claude desktop app (and a `claude2` terminal command).
# Usage: ./install.sh                 install
#        ./install.sh --shared-tools  install, plus option C: the second account shares your skills, agents,
#                                     hooks, plugins, CLAUDE.md, settings and MCP servers, with its own login and history
#        ./install.sh --uninstall     remove the launchers (keeps ~/.claude-alt and ~/.config/Claude-alt)
set -euo pipefail
cd "$(dirname "$0")"

BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
ENTRY="$APPS/claude2-app.desktop"
MAIN="$HOME/.claude"
ALT="$HOME/.claude-alt"

shared=0
case "${1:-}" in
  --uninstall)
    rm -f "$BIN/claude2-app" "$BIN/claude2" "$BIN/claude2-sync.js" "$ENTRY"
    echo "Removed the launchers. Your second account's data is still in ~/.claude-alt and ~/.config/Claude-alt;"
    echo "delete those folders yourself if you want it gone (that signs the account out on this computer)."
    exit 0 ;;
  --shared-tools) shared=1 ;;
  "") ;;
  *) echo "Unknown option: $1 (use --shared-tools or --uninstall)" >&2; exit 2 ;;
esac

command -v "${CLAUDE_DESKTOP_BIN:-claude-desktop}" >/dev/null \
  || echo "Warning: claude-desktop not found on PATH. Set CLAUDE_DESKTOP_BIN or edit $BIN/claude2-app." >&2
command -v claude >/dev/null \
  || echo "Note: the 'claude' CLI isn't on PATH, so 'claude2' won't work until it is (the app doesn't need it)." >&2

mkdir -p "$BIN" "$APPS" "$ALT"
install -m 755 bin/claude2-app bin/claude2 "$BIN/"
sed "s|@HOME@|$HOME|g" desktop/claude2-app.desktop.in > "$ENTRY"
command -v update-desktop-database >/dev/null && update-desktop-database "$APPS" 2>/dev/null || true

if [ "$shared" = 1 ]; then
  install -m 644 bin/claude2-sync.js "$BIN/"
  # Folders and CLAUDE.md: symlinks to the first account's.
  for d in skills agents hooks plugins commands output-styles CLAUDE.md; do
    src="$MAIN/$d"; dst="$ALT/$d"
    [ -e "$src" ] || continue
    if [ -L "$dst" ]; then echo "  $d already linked"; continue; fi
    if [ -e "$dst" ]; then
      if [ "$d" = CLAUDE.md ]; then mv "$dst" "$dst.bak"; echo "  kept your old CLAUDE.md as CLAUDE.md.bak"
      else echo "  $dst already exists as a real folder; left as is. Move it away and re-run to share $d." >&2; continue
      fi
    fi
    ln -s "$src" "$dst"; echo "  linked $d"
  done
  # settings.json and MCP servers: copied (not linked) by claude2-sync.js before each start.
  if command -v node >/dev/null; then node "$BIN/claude2-sync.js" && echo "  synced settings.json and MCP servers"
  else echo "Warning: node not found: settings.json and MCP servers will sync once Node.js is installed." >&2
  fi
elif [ -f "$BIN/claude2-sync.js" ]; then
  rm -f "$BIN/claude2-sync.js"
  echo "Turned off the settings sync (re-run with --shared-tools to turn it back on). Existing links in ~/.claude-alt are left alone."
fi

case ":$PATH:" in *":$BIN:"*) ;; *) echo "Add $BIN to your PATH to use 'claude2' in a terminal." ;; esac
echo "Installed. Open \"Claude (Account 2)\" from your app menu and sign in with your second account."
