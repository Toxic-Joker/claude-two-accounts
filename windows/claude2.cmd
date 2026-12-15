@echo off
rem Claude Code (terminal) on a second account, on Windows. Keep it in a folder on your PATH.
rem If claude2-sync.js sits next to it (option C, "shared tools"), it runs first.
if exist "%~dp0claude2-sync.js" (
  where node >nul 2>nul && node "%~dp0claude2-sync.js"
)
set "CLAUDE_CONFIG_DIR=%USERPROFILE%\.claude-alt"
claude %*
