#!/usr/bin/env bash
# Installs a second-account launcher for the Claude desktop app (and a `claude2` terminal command).
# Usage: ./install.sh            install
#        ./install.sh --uninstall remove the launchers (keeps ~/.claude-alt and ~/.config/Claude-alt)
set -euo pipefail
cd "$(dirname "$0")"

BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
ENTRY="$APPS/claude2-app.desktop"

if [ "${1:-}" = "--uninstall" ]; then
  rm -f "$BIN/claude2-app" "$BIN/claude2" "$ENTRY"
  echo "Removed the launchers. Your second account's data is still in ~/.claude-alt and ~/.config/Claude-alt;"
  echo "delete those folders yourself if you want it gone (that signs the account out on this computer)."
  exit 0
fi

command -v "${CLAUDE_DESKTOP_BIN:-claude-desktop}" >/dev/null \
  || echo "Warning: claude-desktop not found on PATH. Set CLAUDE_DESKTOP_BIN or edit $BIN/claude2-app." >&2
command -v claude >/dev/null \
  || echo "Note: the 'claude' CLI isn't on PATH, so 'claude2' won't work until it is (the app doesn't need it)." >&2

mkdir -p "$BIN" "$APPS" "$HOME/.claude-alt"
install -m 755 bin/claude2-app bin/claude2 "$BIN/"
sed "s|@HOME@|$HOME|g" desktop/claude2-app.desktop.in > "$ENTRY"
command -v update-desktop-database >/dev/null && update-desktop-database "$APPS" 2>/dev/null || true

case ":$PATH:" in *":$BIN:"*) ;; *) echo "Add $BIN to your PATH to use 'claude2' in a terminal." ;; esac
echo "Installed. Open \"Claude (Account 2)\" from your app menu and sign in with your second account."
