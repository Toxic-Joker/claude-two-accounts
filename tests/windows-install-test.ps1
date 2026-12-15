# Installs windows/install.ps1 -SharedTools into a throwaway profile, checks the result, then uninstalls.
# Uses a stand-in for Claude.exe; never touches the real %USERPROFILE%. Run with Windows PowerShell 5.1 or PowerShell 7.
# The Start menu shortcut goes into the throwaway profile too.
$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot
$t = Join-Path ([IO.Path]::GetTempPath()) ("claude2-test-" + [guid]::NewGuid())
$realProfile = $env:USERPROFILE

function Fail($m) { Write-Host "FAIL: $m"; exit 1 }
function Pass($m) { Write-Host "ok   $m" }

try {
  $env:USERPROFILE = Join-Path $t "profile"
  $env:APPDATA = Join-Path $t "appdata"
  $env:CLAUDE_DESKTOP_EXE = Join-Path $env:WINDIR "notepad.exe"   # stand-in with an icon
  $bin = Join-Path $t "bin"
  $main = Join-Path $env:USERPROFILE ".claude"
  $alt = Join-Path $env:USERPROFILE ".claude-alt"

  New-Item -ItemType Directory -Force -Path (Join-Path $main "skills\demo"), (Join-Path $main "agents"), (Join-Path $main "plugins"), $env:APPDATA | Out-Null
  Set-Content (Join-Path $main "CLAUDE.md") "# main"
  Set-Content (Join-Path $main "settings.json") '{"theme":"dark"}'
  Set-Content (Join-Path $env:USERPROFILE ".claude.json") '{"mcpServers":{"shared":{"command":"a"}}}'
  New-Item -ItemType Directory -Force -Path $alt | Out-Null
  Set-Content (Join-Path $alt ".claude.json") '{"mcpServers":{"own":{"command":"b"}},"oauthAccount":{"x":"second"}}'

  & (Join-Path $repo "windows\install.ps1") -SharedTools -BinDir $bin | Out-Host

  foreach ($f in "claude2-app.ps1", "claude2.cmd", "claude2-make-shortcut.ps1", "claude2-sync.js", "claude2.ico") {
    if (-not (Test-Path (Join-Path $bin $f))) { Fail "$f not installed" }
  }
  Pass "scripts and icon installed"

  $lnk = Join-Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Programs)) "Claude (Account 2).lnk"
  if (-not (Test-Path $lnk)) { Fail "Start menu shortcut not created" }
  $sc = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
  if ($sc.Arguments -notmatch "claude2-app\.ps1") { Fail "shortcut doesn't run the launcher: $($sc.Arguments)" }
  Pass "Start menu shortcut runs the launcher"
  if ($sc.TargetPath -notmatch "\\conhost\.exe$" -or $sc.Arguments -notmatch "^--headless ") { Fail "shortcut would open a console window: $($sc.TargetPath) $($sc.Arguments)" }
  Pass "shortcut starts without a console window"

  foreach ($d in "skills", "agents", "plugins") {
    $item = Get-Item (Join-Path $alt $d) -Force
    if ($item.LinkType -ne "Junction") { Fail "$d is not a junction" }
  }
  if (-not (Test-Path (Join-Path $alt "skills\demo"))) { Fail "shared skills not visible" }
  if (Test-Path (Join-Path $alt "hooks")) { Fail "linked a folder the main account doesn't have" }
  Pass "folders linked with junctions (only the ones that exist)"

  $mdBytes = [IO.File]::ReadAllBytes((Join-Path $alt "CLAUDE.md"))
  if ($mdBytes[0] -eq 0xEF) { Fail "CLAUDE.md has a BOM" }
  $md = [Text.Encoding]::UTF8.GetString($mdBytes).Trim()
  if ($md -ne "@$($main -replace '\\', '/')/CLAUDE.md") { Fail "CLAUDE.md import line wrong: $md" }
  Pass "CLAUDE.md imports the main one, without BOM"

  if ((Get-Content (Join-Path $alt "settings.json") -Raw).Trim() -ne '{"theme":"dark"}') { Fail "settings.json not copied" }
  $j = Get-Content (Join-Path $alt ".claude.json") -Raw | ConvertFrom-Json
  if (-not $j.mcpServers.shared -or -not $j.mcpServers.own) { Fail "MCP servers not merged" }
  if ($j.oauthAccount.x -ne "second") { Fail "account data touched" }
  Pass "settings copied, MCP servers merged, account data left alone"

  $dry = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $bin "claude2-app.ps1") -DryRun
  if (-not ($dry -match [regex]::Escape($env:CLAUDE_DESKTOP_EXE))) { Fail "dry run: $dry" }
  if (-not ($dry -match [regex]::Escape($alt))) { Fail "dry run config dir: $dry" }
  Pass "launcher dry run finds the app and the second config folder"

  & (Join-Path $repo "windows\install.ps1") -SharedTools -BinDir $bin | Out-Null
  Pass "re-running is safe"

  & (Join-Path $repo "windows\install.ps1") -Uninstall -BinDir $bin | Out-Null
  if (Test-Path (Join-Path $bin "claude2-app.ps1")) { Fail "uninstall left the launcher" }
  if (Test-Path $lnk) { Fail "uninstall left the shortcut" }
  if (-not (Test-Path (Join-Path $main "skills\demo"))) { Fail "uninstall touched the main account" }
  if (-not (Test-Path $alt)) { Fail "uninstall deleted .claude-alt" }
  Pass "uninstall removes the launchers and keeps both accounts' data"

  Write-Host "All Windows install tests passed."
} finally {
  # Remove junctions first so deleting the temp folder can't follow them.
  Get-ChildItem $alt -Force -ErrorAction SilentlyContinue | Where-Object { $_.LinkType -eq "Junction" } |
    ForEach-Object { cmd /c rmdir "$($_.FullName)" }
  $env:USERPROFILE = $realProfile
  Remove-Item $t -Recurse -Force -ErrorAction SilentlyContinue
}
