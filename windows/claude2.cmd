@echo off
rem Claude Code (terminal) on a second account, on Windows. Put this file in a folder on your PATH.
set "CLAUDE_CONFIG_DIR=%USERPROFILE%\.claude-alt"
claude %*
