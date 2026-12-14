#!/usr/bin/env bash
# UNTESTED SKETCH: Claude desktop app on a second account, on macOS.
# Same two pieces as on Linux: a separate --user-data-dir (own login) and CLAUDE_CONFIG_DIR (own Claude Code folder).
# See macos/README.md before using it.
set -euo pipefail
APP="${CLAUDE_APP:-Claude}"
CONFIG_DIR="$HOME/.claude-alt"
DATA_DIR="$HOME/Library/Application Support/Claude-alt"
mkdir -p "$CONFIG_DIR" "$DATA_DIR"

# -n starts a new instance even if Claude is already open.
# --env hands CLAUDE_CONFIG_DIR to the app (open doesn't pass the caller's environment on its own),
# so the Claude Code sessions it starts use the second folder.
exec open -n -a "$APP" --env "CLAUDE_CONFIG_DIR=$CONFIG_DIR" --args --user-data-dir="$DATA_DIR"
