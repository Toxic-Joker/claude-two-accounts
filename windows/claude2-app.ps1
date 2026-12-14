# UNTESTED SKETCH: Claude desktop app on a second account, on Windows.
# Same two pieces as on Linux: a separate --user-data-dir (own login) and CLAUDE_CONFIG_DIR (own Claude Code folder).
# See windows/README.md before using it.

$ConfigDir = Join-Path $env:USERPROFILE ".claude-alt"
$DataDir   = Join-Path $env:APPDATA "Claude-alt"
New-Item -ItemType Directory -Force -Path $ConfigDir, $DataDir | Out-Null

# Find the app. MSIX installs live in a versioned folder that changes with every update,
# so look it up each time instead of hard-coding the path.
$exe = $env:CLAUDE_DESKTOP_EXE
if (-not $exe) {
  $pkg = Get-AppxPackage -Name "*Claude*" | Select-Object -First 1
  if ($pkg) {
    $exe = Get-ChildItem -Path $pkg.InstallLocation -Filter "claude.exe" -Recurse -ErrorAction SilentlyContinue |
           Select-Object -First 1 -ExpandProperty FullName
  }
}
if (-not $exe) {
  $legacy = Join-Path $env:LOCALAPPDATA "AnthropicClaude\claude.exe"   # older standalone installs
  if (Test-Path $legacy) { $exe = $legacy }
}
if (-not $exe) { Write-Error "Claude desktop not found. Set CLAUDE_DESKTOP_EXE to claude.exe's full path."; exit 1 }

# The child process inherits this variable, so the app's Claude Code sessions use the second folder.
$env:CLAUDE_CONFIG_DIR = $ConfigDir
Start-Process -FilePath $exe -ArgumentList "--user-data-dir=`"$DataDir`""
