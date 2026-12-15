# Installs the second-account launcher for the Claude desktop app on Windows.
# Run from a normal PowerShell window (not from inside a Claude session). No admin needed.
#
#   .\windows\install.ps1                 launcher, claude2 command and Start menu shortcut
#   .\windows\install.ps1 -SharedTools    same, plus option C: the second account shares your
#                                         skills, agents, hooks, plugins, CLAUDE.md, settings and
#                                         MCP servers with the first, with its own login and history
#   .\windows\install.ps1 -Uninstall      removes the launchers and shortcut (keeps both accounts' data)
#
# -BinDir changes where the scripts go (default: %USERPROFILE%\bin).
param(
  [switch]$SharedTools,
  [switch]$Uninstall,
  [string]$BinDir = (Join-Path $env:USERPROFILE "bin")
)
$ErrorActionPreference = "Stop"

$main     = Join-Path $env:USERPROFILE ".claude"
$alt      = Join-Path $env:USERPROFILE ".claude-alt"
$shortcut = Join-Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Programs, [Environment+SpecialFolderOption]::Create)) "Claude (Account 2).lnk"
$files    = "claude2-app.ps1", "claude2.cmd", "claude2-make-shortcut.ps1", "claude2-sync.js", "claude2.ico"

if ($Uninstall) {
  foreach ($f in $files) { Remove-Item (Join-Path $BinDir $f) -ErrorAction SilentlyContinue }
  Remove-Item $shortcut -ErrorAction SilentlyContinue
  "Removed the launchers and the Start menu shortcut."
  "The second account's data is still in $alt and $env:APPDATA\Claude-alt."
  "Before deleting $alt, remove its links first (see windows\README.md), so the first account's files stay safe."
  exit 0
}

New-Item -ItemType Directory -Force -Path $BinDir, $alt | Out-Null
foreach ($f in "claude2-app.ps1", "claude2.cmd", "claude2-make-shortcut.ps1") {
  Copy-Item (Join-Path $PSScriptRoot $f) (Join-Path $BinDir $f) -Force
}
"Installed the launcher scripts in $BinDir"

if ($SharedTools) {
  Copy-Item (Join-Path $PSScriptRoot "..\bin\claude2-sync.js") (Join-Path $BinDir "claude2-sync.js") -Force

  # Folders: directory junctions (no admin or Developer Mode needed).
  foreach ($d in "skills", "agents", "hooks", "plugins", "commands", "output-styles") {
    $src = Join-Path $main $d
    $dst = Join-Path $alt $d
    if (-not (Test-Path $src)) { continue }
    if (Test-Path $dst) {
      if ((Get-Item $dst -Force).LinkType -eq "Junction") { "  $d already linked"; continue }
      Write-Warning "$dst already exists as a real folder; left as is. Move it away and re-run to share $d."
      continue
    }
    New-Item -ItemType Junction -Path $dst -Target $src | Out-Null
    "  linked $d"
  }

  # CLAUDE.md: one import line pointing at the first account's file. UTF-8 without BOM.
  $md = Join-Path $alt "CLAUDE.md"
  $import = "@$($main -replace '\\', '/')/CLAUDE.md"
  if ((Test-Path $md) -and (([string](Get-Content $md -Raw)).Trim() -ne $import)) {
    Move-Item $md "$md.bak" -Force
    "  kept your old CLAUDE.md as CLAUDE.md.bak"
  }
  [IO.File]::WriteAllText($md, "$import`n", (New-Object Text.UTF8Encoding $false))
  "  CLAUDE.md imports $main\CLAUDE.md"

  if (Get-Command node -ErrorAction SilentlyContinue) {
    node (Join-Path $BinDir "claude2-sync.js")
    "  synced settings.json and MCP servers"
  } else {
    Write-Warning "node not found: settings.json and MCP servers will sync once Node.js is installed."
  }
} elseif (Test-Path (Join-Path $BinDir "claude2-sync.js")) {
  Remove-Item (Join-Path $BinDir "claude2-sync.js")
  "Turned off the settings sync (run with -SharedTools to turn it back on). Existing links in $alt are left alone."
}

& (Join-Path $BinDir "claude2-make-shortcut.ps1")

if (-not (($env:PATH -split ";") -contains $BinDir)) {
  "Add $BinDir to your PATH to use 'claude2' in a terminal."
}
'Done. Open "Claude (Account 2)" from the Start menu and sign in with your second account.'
