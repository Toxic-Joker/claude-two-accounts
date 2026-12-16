# Installs a launcher for the Claude desktop app on an extra account, on Windows.
# Run from a normal PowerShell window (not from inside a Claude session). No admin needed.
#
#   .\windows\install.ps1                       Account 2: "Claude (Account 2)", claude2, .claude-alt
#   .\windows\install.ps1 -Name 3               Account 3: "Claude (Account 3)", claude3, .claude-3
#   .\windows\install.ps1 -Name work            "Claude (work)", claude-work, .claude-work
#   add -SharedTools                            option C: the account shares your skills, agents, hooks,
#                                               plugins, CLAUDE.md, settings and MCP servers with the first,
#                                               with its own login and history
#   .\windows\install.ps1 -Uninstall [-Name 3]  removes that account's command and shortcut (keeps its data)
#
# -BinDir changes where the scripts go (default: %USERPROFILE%\bin).
param(
  [string]$Name = "2",
  [switch]$SharedTools,
  [switch]$Uninstall,
  [string]$BinDir = (Join-Path $env:USERPROFILE "bin")
)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "claude2-account.ps1")

$acct     = Get-ClaudeAccount $Name
$main     = Join-Path $env:USERPROFILE ".claude"
$cfg      = $acct.ConfigDir
$cmdFile  = Join-Path $BinDir "$($acct.Command).cmd"
$shortcut = Join-Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Programs, [Environment+SpecialFolderOption]::Create)) "Claude ($($acct.Label)).lnk"
$shared   = "claude2-app.ps1", "claude2-account.ps1", "claude2-make-shortcut.ps1", "claude2-sync.js", "make-account-icon.py"
$cmdMark  = "install.ps1 copies this file once per account"

if ($Uninstall) {
  Remove-Item $cmdFile, $shortcut, (Join-Path $BinDir $acct.Icon) -ErrorAction SilentlyContinue
  if ($acct.Name -eq "2") { Remove-Item (Join-Path $BinDir "claude2.ico") -ErrorAction SilentlyContinue }   # older installs
  # The scripts are shared by all accounts: remove them with the last account's command.
  $left = Get-ChildItem $BinDir -Filter "claude*.cmd" -ErrorAction SilentlyContinue |
    Where-Object { (Get-Content $_.FullName -Raw) -match [regex]::Escape($cmdMark) }
  if (-not $left) { foreach ($f in $shared) { Remove-Item (Join-Path $BinDir $f) -ErrorAction SilentlyContinue } }
  "Removed `"Claude ($($acct.Label))`": its Start menu shortcut and the $($acct.Command) command."
  "Its data is still in $cfg and $($acct.DataDir)."
  "Before deleting $cfg, remove its links first (see windows\README.md), so the first account's files stay safe."
  exit 0
}

New-Item -ItemType Directory -Force -Path $BinDir, $cfg | Out-Null
foreach ($f in "claude2-app.ps1", "claude2-account.ps1", "claude2-make-shortcut.ps1") {
  Copy-Item (Join-Path $PSScriptRoot $f) (Join-Path $BinDir $f) -Force
}
Copy-Item (Join-Path $PSScriptRoot "..\bin\claude2-sync.js") (Join-Path $BinDir "claude2-sync.js") -Force
Copy-Item (Join-Path $PSScriptRoot "..\tools\make-account-icon.py") (Join-Path $BinDir "make-account-icon.py") -Force

# Terminal command: the claude2.cmd template with this account's folder filled in.
$folder = Split-Path $cfg -Leaf
$cmdText = (Get-Content (Join-Path $PSScriptRoot "claude2.cmd") -Raw) -replace '\\\.claude-alt"', "\$folder`""
[IO.File]::WriteAllText($cmdFile, $cmdText, (New-Object Text.ASCIIEncoding))
"Installed the scripts and the $($acct.Command) command in $BinDir"

$marker = Join-Path $cfg ".shared-tools"
if ($SharedTools) {
  Set-Content $marker "Option C: claude2-sync.js keeps settings and MCP servers in step with $main"

  # Folders: directory junctions (no admin or Developer Mode needed).
  foreach ($d in "skills", "agents", "hooks", "plugins", "commands", "output-styles") {
    $src = Join-Path $main $d
    $dst = Join-Path $cfg $d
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
  $md = Join-Path $cfg "CLAUDE.md"
  $import = "@$($main -replace '\\', '/')/CLAUDE.md"
  if ((Test-Path $md) -and (([string](Get-Content $md -Raw)).Trim() -ne $import)) {
    Move-Item $md "$md.bak" -Force
    "  kept your old CLAUDE.md as CLAUDE.md.bak"
  }
  [IO.File]::WriteAllText($md, "$import`n", (New-Object Text.UTF8Encoding $false))
  "  CLAUDE.md imports $main\CLAUDE.md"

  if (Get-Command node -ErrorAction SilentlyContinue) {
    $env:CLAUDE_ACCOUNT_DIR = $cfg; node (Join-Path $BinDir "claude2-sync.js"); Remove-Item Env:CLAUDE_ACCOUNT_DIR
    "  synced settings.json and MCP servers"
  } else {
    Write-Warning "node not found: settings.json and MCP servers will sync once Node.js is installed."
  }
} elseif (Test-Path $marker) {
  Remove-Item $marker
  "Turned off the settings sync for this account (run with -SharedTools to turn it back on). Existing links are left alone."
}

& (Join-Path $BinDir "claude2-make-shortcut.ps1") -Name $acct.Name

if (-not (($env:PATH -split ";") -contains $BinDir)) {
  "Add $BinDir to your PATH to use '$($acct.Command)' in a terminal."
}
"Done. Open `"Claude ($($acct.Label))`" from the Start menu and sign in with that account."
