@echo off
rem Claude Code (terminal) on an extra account. install.ps1 copies this file once per account
rem (claude2.cmd, claude3.cmd, ...) and fills in the folder below. Keep it in a folder on your PATH.
setlocal
set "CONFIG_DIR=%USERPROFILE%\.claude-alt"
rem Option C ("shared tools"): claude2-sync.js syncs settings and MCP servers if this account has it turned on.
if exist "%~dp0claude2-sync.js" (
  where node >nul 2>nul && (
    set "CLAUDE_ACCOUNT_DIR=%CONFIG_DIR%"
    node "%~dp0claude2-sync.js"
    set "CLAUDE_ACCOUNT_DIR="
  )
)
set "CLAUDE_CONFIG_DIR=%CONFIG_DIR%"
claude %*
