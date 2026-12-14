#!/usr/bin/env bash
# UNTESTED SKETCH: wraps claude2-app.sh in a small "Claude (Account 2).app" you can keep in the Dock.
# Usage: ./make-launcher.sh   (creates ~/Applications/Claude (Account 2).app)
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p "$HOME/bin" "$HOME/Applications"
install -m 755 claude2-app.sh "$HOME/bin/claude2-app"
OUT="$HOME/Applications/Claude (Account 2).app"
osacompile -o "$OUT" -e "do shell script quoted form of (POSIX path of (path to home folder) & \"bin/claude2-app\")"
# Give it its own bundle id: launchers sharing AppleScript's default id confuse the Dock.
/usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string local.claude2-app.launcher" "$OUT/Contents/Info.plist" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier local.claude2-app.launcher" "$OUT/Contents/Info.plist"
echo "Created $OUT. Drag it to the Dock; copy Claude's icon onto it with Get Info if you like."
