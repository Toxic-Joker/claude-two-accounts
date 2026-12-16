#!/usr/bin/env bash
# Installs a launcher for the Claude desktop app on an extra account (and a terminal command).
#
#   ./install.sh                          Account 2: "Claude (Account 2)", claude2, ~/.claude-alt
#   ./install.sh --name 3                 Account 3: "Claude (Account 3)", claude3, ~/.claude-3
#   ./install.sh --name work              "Claude (work)", claude-work, ~/.claude-work
#   ./install.sh --shared-tools [...]     also option C: the account shares your skills, agents, hooks, plugins,
#                                         CLAUDE.md, settings and MCP servers, with its own login and history
#   ./install.sh --uninstall [--name N]   remove that account's launchers (keeps its data)
set -euo pipefail
cd "$(dirname "$0")"

BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
ICONS="$HOME/.local/share/icons"
MAIN="$HOME/.claude"

name=""; shared=0; uninstall=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name) name="${2:-}"; shift 2 || { echo "--name needs a value" >&2; exit 2; } ;;
    --name=*) name="${1#--name=}"; shift ;;
    --shared-tools) shared=1; shift ;;
    --uninstall) uninstall=1; shift ;;
    *) echo "Unknown option: $1 (see the top of install.sh)" >&2; exit 2 ;;
  esac
done

# Account 2 keeps its original names (.claude-alt, claude2) so existing installs don't move.
case "$name" in
  ""|2|alt) name=2; CFG="$HOME/.claude-alt"; DATA="$HOME/.config/Claude-alt"; LABEL="Account 2"; CMD=claude2 ;;
  1|0) echo "Account $name is the normal app; pick another name." >&2; exit 2 ;;
  *)
    [[ "$name" =~ ^[A-Za-z0-9_-]+$ ]] || { echo "Account names may only use letters, digits, - and _." >&2; exit 2; }
    CFG="$HOME/.claude-$name"; DATA="$HOME/.config/Claude-$name"
    if [[ "$name" =~ ^[0-9]+$ ]]; then LABEL="Account $name"; CMD="claude$name"
    else LABEL="$name"; CMD="claude-$name"; fi ;;
esac
APP="$CMD-app"
ENTRY="$APPS/$APP.desktop"
ICON_FILE="$ICONS/claude-account-$name.png"

if [ "$uninstall" = 1 ]; then
  rm -f "$BIN/$APP" "$BIN/$CMD" "$ENTRY" "$ICON_FILE"
  # The sync script is shared by all accounts: remove it with the last launcher.
  compgen -G "$BIN/claude*-app" >/dev/null || rm -f "$BIN/claude2-sync.js"
  echo "Removed the launchers for \"Claude ($LABEL)\". Its data is still in ${CFG/#$HOME/\~} and ${DATA/#$HOME/\~};"
  echo "delete those folders yourself if you want it gone (that signs the account out on this computer)."
  exit 0
fi

command -v "${CLAUDE_DESKTOP_BIN:-claude-desktop}" >/dev/null \
  || echo "Warning: claude-desktop not found on PATH. Set CLAUDE_DESKTOP_BIN or edit $BIN/$APP." >&2
command -v claude >/dev/null \
  || echo "Note: the 'claude' CLI isn't on PATH, so '$CMD' won't work until it is (the app doesn't need it)." >&2

mkdir -p "$BIN" "$APPS" "$CFG"
# Launchers: the templates, with this account's folders filled in.
for pair in "claude2-app:$APP" "claude2:$CMD"; do
  sed -e "s|^CONFIG_DIR=\"\$HOME/.claude-alt\"|CONFIG_DIR=\"${CFG/#$HOME/\$HOME}\"|" \
      -e "s|^DATA_DIR=\"\$HOME/.config/Claude-alt\"|DATA_DIR=\"${DATA/#$HOME/\$HOME}\"|" \
      "bin/${pair%%:*}" > "$BIN/${pair#*:}"
  chmod 755 "$BIN/${pair#*:}"
done
install -m 644 bin/claude2-sync.js "$BIN/"

# Menu icon: the installed app's icon, recolored with a badge, if Python and Pillow are here.
ICON=claude-desktop
SRC="${CLAUDE_ICON_SRC:-/usr/share/icons/hicolor/256x256/apps/claude-desktop.png}"
if [ -f "$SRC" ] && command -v python3 >/dev/null; then
  mkdir -p "$ICONS"
  if python3 tools/make-account-icon.py "$SRC" "$ICON_FILE" "$name" >/dev/null 2>&1; then ICON="$ICON_FILE"
  else echo "Note: no colored icon (needs Python with Pillow); using Claude's own icon." >&2; fi
fi

sed -e "s|@LABEL@|$LABEL|g" -e "s|@DATA@|${DATA/#$HOME/\~}|g" -e "s|@CONFIG@|${CFG/#$HOME/\~}|g" \
    -e "s|@BIN@|$BIN|g" -e "s|@APP@|$APP|g" -e "s|@ICON@|$ICON|g" \
    desktop/claude2-app.desktop.in > "$ENTRY"
command -v update-desktop-database >/dev/null && update-desktop-database "$APPS" 2>/dev/null || true

if [ "$shared" = 1 ]; then
  touch "$CFG/.shared-tools"
  # Folders and CLAUDE.md: symlinks to the first account's.
  for d in skills agents hooks plugins commands output-styles CLAUDE.md; do
    src="$MAIN/$d"; dst="$CFG/$d"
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
  if command -v node >/dev/null; then CLAUDE_ACCOUNT_DIR="$CFG" node "$BIN/claude2-sync.js" && echo "  synced settings.json and MCP servers"
  else echo "Warning: node not found: settings.json and MCP servers will sync once Node.js is installed." >&2
  fi
elif [ -f "$CFG/.shared-tools" ]; then
  rm -f "$CFG/.shared-tools"
  echo "Turned off the settings sync for this account (re-run with --shared-tools to turn it back on). Existing links are left alone."
fi

case ":$PATH:" in *":$BIN:"*) ;; *) echo "Add $BIN to your PATH to use '$CMD' in a terminal." ;; esac
echo "Installed. Open \"Claude ($LABEL)\" from your app menu and sign in with that account."
