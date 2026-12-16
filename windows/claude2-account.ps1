# Names and folders for an extra Claude account, shared by install.ps1, claude2-app.ps1 and
# claude2-make-shortcut.ps1 (dot-sourced). Account 2 keeps its original names so existing installs don't move.
#   (none) / 2 / alt : .claude-alt, %APPDATA%\Claude-alt, "Claude (Account 2)", claude2
#   3                : .claude-3,   %APPDATA%\Claude-3,   "Claude (Account 3)", claude3
#   work             : .claude-work, %APPDATA%\Claude-work, "Claude (work)",     claude-work
function Get-ClaudeAccount([string]$Name) {
  if (-not $Name -or $Name -eq "alt") { $Name = "2" }
  if ($Name -notmatch '^[A-Za-z0-9_-]+$') { throw "Account names may only use letters, digits, - and _." }
  if ($Name -eq "0" -or $Name -eq "1") { throw "Account $Name is the normal app; pick another name." }
  $folder = if ($Name -eq "2") { "alt" } else { $Name }
  $numbered = $Name -match '^[0-9]+$'
  [pscustomobject]@{
    Name      = $Name
    ConfigDir = Join-Path $env:USERPROFILE ".claude-$folder"
    DataDir   = Join-Path $env:APPDATA "Claude-$folder"   # Electron creates it on first start
    Label     = if ($numbered) { "Account $Name" } else { $Name }
    Command   = if ($numbered) { "claude$Name" } else { "claude-$Name" }
    Icon      = "claude-account-$Name.ico"
  }
}

# The Store app, or the older install. $env:CLAUDE_DESKTOP_EXE wins if set.
function Find-ClaudeExe {
  if ($env:CLAUDE_DESKTOP_EXE) { return $env:CLAUDE_DESKTOP_EXE }
  $pkg = Get-AppxPackage -Name "Claude" -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($pkg) {
    $candidate = Join-Path $pkg.InstallLocation "app\Claude.exe"
    if (Test-Path $candidate) { return $candidate }
  }
  $legacy = Join-Path $env:LOCALAPPDATA "AnthropicClaude\claude.exe"   # older, non-Store installs (not tested)
  if (Test-Path $legacy) { return $legacy }
  return $null
}

# The app's own 256 px logo, used to make the colored account icons. $env:CLAUDE_ICON_SRC wins if set.
function Find-ClaudeIconSource {
  if ($env:CLAUDE_ICON_SRC) { return $env:CLAUDE_ICON_SRC }
  $pkg = Get-AppxPackage -Name "Claude" -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($pkg) {
    $candidate = Join-Path $pkg.InstallLocation "assets\Square44x44Logo.targetsize-256.png"
    if (Test-Path $candidate) { return $candidate }
  }
  return $null
}
