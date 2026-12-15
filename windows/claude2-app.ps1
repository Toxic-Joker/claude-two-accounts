# Claude desktop app on a second account, on Windows.
# Tested on Windows 11 with the Microsoft Store (MSIX) build of the app, December 2026.
#   Login / app data : %APPDATA%\Claude-alt     (--user-data-dir)
#   Claude Code      : %USERPROFILE%\.claude-alt (CLAUDE_CONFIG_DIR, which the app passes on to its Code sessions)
# If claude2-sync.js sits next to this script (option C, "shared tools"), it runs first.
# Run with -DryRun to only print what it would start.
param([switch]$DryRun)

$ConfigDir = Join-Path $env:USERPROFILE ".claude-alt"
$DataDir   = Join-Path $env:APPDATA "Claude-alt"   # Electron creates it on first start

# Find the app. The MSIX folder name changes with every update, so look it up on each launch.
$exe = $env:CLAUDE_DESKTOP_EXE
if (-not $exe) {
  $pkg = Get-AppxPackage -Name "Claude" -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($pkg) {
    $candidate = Join-Path $pkg.InstallLocation "app\Claude.exe"
    if (Test-Path $candidate) { $exe = $candidate }
  }
}
if (-not $exe) {
  $legacy = Join-Path $env:LOCALAPPDATA "AnthropicClaude\claude.exe"   # older, non-Store installs (not tested)
  if (Test-Path $legacy) { $exe = $legacy }
}
if (-not $exe) { Write-Error "Claude desktop not found. Set CLAUDE_DESKTOP_EXE to Claude.exe's full path."; exit 1 }

$sync = Join-Path $PSScriptRoot "claude2-sync.js"

if ($DryRun) {
  "exe:    $exe"
  "data:   $DataDir"
  "config: $ConfigDir"
  "sync:   $(if (Test-Path $sync) { $sync } else { 'not installed (option C off)' })"
  exit 0
}

if (Test-Path $sync) {
  if (Get-Command node -ErrorAction SilentlyContinue) { node $sync }
  else { Write-Warning "node not found: settings and MCP servers were not synced to the second account." }
}

# The app inherits this variable and passes it to its Claude Code sessions.
$env:CLAUDE_CONFIG_DIR = $ConfigDir
Start-Process -FilePath $exe -ArgumentList "--user-data-dir=`"$DataDir`""
