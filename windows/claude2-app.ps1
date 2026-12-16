# Claude desktop app on an extra account, on Windows.
# Tested on Windows 11 with the Microsoft Store (MSIX) build of the app, December 2026.
#   .\claude2-app.ps1             Account 2: login in %APPDATA%\Claude-alt, Claude Code in %USERPROFILE%\.claude-alt
#   .\claude2-app.ps1 -Name 3     Account 3: %APPDATA%\Claude-3 and %USERPROFILE%\.claude-3
#   -DryRun                       only print what it would start
# If the account uses option C ("shared tools"), claude2-sync.js (same folder) syncs settings and MCP servers first.
param([string]$Name = "2", [switch]$DryRun)
. (Join-Path $PSScriptRoot "claude2-account.ps1")

$acct = Get-ClaudeAccount $Name
$exe = Find-ClaudeExe
if (-not $exe) { Write-Error "Claude desktop not found. Set CLAUDE_DESKTOP_EXE to Claude.exe's full path."; exit 1 }
if (-not (Test-Path $acct.ConfigDir)) { Write-Error "$($acct.ConfigDir) doesn't exist. Run install.ps1 -Name $Name first."; exit 1 }

$sync = Join-Path $PSScriptRoot "claude2-sync.js"
$shared = Test-Path (Join-Path $acct.ConfigDir ".shared-tools")

if ($DryRun) {
  "account: Claude ($($acct.Label))"
  "exe:     $exe"
  "data:    $($acct.DataDir)"
  "config:  $($acct.ConfigDir)"
  "sync:    $(if ($shared -and (Test-Path $sync)) { 'on (shared tools)' } else { 'off' })"
  exit 0
}

if ($shared -and (Test-Path $sync)) {
  if (Get-Command node -ErrorAction SilentlyContinue) {
    $env:CLAUDE_ACCOUNT_DIR = $acct.ConfigDir; node $sync; Remove-Item Env:CLAUDE_ACCOUNT_DIR
  } else { Write-Warning "node not found: settings and MCP servers were not synced to this account." }
}

# The app inherits this variable and passes it to its Claude Code sessions.
$env:CLAUDE_CONFIG_DIR = $acct.ConfigDir
Start-Process -FilePath $exe -ArgumentList "--user-data-dir=`"$($acct.DataDir)`""
