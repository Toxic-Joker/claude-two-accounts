# Installs windows/install.ps1 into a throwaway profile for Account 2 (shared tools) and Account 3, checks the
# result, then uninstalls. Uses stand-ins for Claude.exe and the claude CLI; never touches the real %USERPROFILE%.
# The Start menu shortcuts go into the throwaway profile too. Run with Windows PowerShell 5.1 or PowerShell 7.
$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot
$t = Join-Path ([IO.Path]::GetTempPath()) ("claude2-test-" + [guid]::NewGuid())
$realProfile = $env:USERPROFILE

function Fail($m) { Write-Output "FAIL: $m"; exit 1 }
function Pass($m) { Write-Output "ok   $m" }
function Install-Claude2 { & (Join-Path $repo "windows\install.ps1") @args -BinDir $bin | Out-Null }

try {
  $env:USERPROFILE = Join-Path $t "profile"
  $env:APPDATA = Join-Path $t "appdata"
  $env:CLAUDE_DESKTOP_EXE = Join-Path $env:WINDIR "notepad.exe"   # stand-in with an icon
  $env:CLAUDE_ICON_SRC = Join-Path $t "no-such-logo.png"           # first: no logo, so the plain icon is used
  $bin = Join-Path $t "bin"
  $main = Join-Path $env:USERPROFILE ".claude"
  $alt = Join-Path $env:USERPROFILE ".claude-alt"
  $three = Join-Path $env:USERPROFILE ".claude-3"

  # Stand-in for the claude CLI: prints the folder it was started with.
  $fake = Join-Path $t "fake"
  New-Item -ItemType Directory -Force -Path $fake | Out-Null
  Set-Content (Join-Path $fake "claude.cmd") "@echo CFG=%CLAUDE_CONFIG_DIR%" -Encoding Ascii
  $env:PATH = "$fake;$env:PATH"

  New-Item -ItemType Directory -Force -Path (Join-Path $main "skills\demo"), (Join-Path $main "agents"), (Join-Path $main "plugins"), $env:APPDATA | Out-Null
  Set-Content (Join-Path $main "CLAUDE.md") "# main"
  Set-Content (Join-Path $main "settings.json") '{"theme":"dark"}'
  Set-Content (Join-Path $env:USERPROFILE ".claude.json") '{"mcpServers":{"shared":{"command":"a"}}}'
  New-Item -ItemType Directory -Force -Path $alt | Out-Null
  Set-Content (Join-Path $alt ".claude.json") '{"mcpServers":{"own":{"command":"b"}},"oauthAccount":{"x":"second"}}'

  # --- Account 2, shared tools ---
  & (Join-Path $repo "windows\install.ps1") -SharedTools -BinDir $bin | Out-Host

  foreach ($f in "claude2-app.ps1", "claude2-account.ps1", "claude2.cmd", "claude2-make-shortcut.ps1", "claude2-sync.js", "make-account-icon.py", "claude-account-2.ico") {
    if (-not (Test-Path (Join-Path $bin $f))) { Fail "$f not installed" }
  }
  Pass "scripts and icon installed"

  # Look the Start menu folder up only now: Windows returns an empty path until the installer has made it.
  $programs = [Environment]::GetFolderPath([Environment+SpecialFolder]::Programs)
  $lnk2 = Join-Path $programs "Claude (Account 2).lnk"
  if (-not (Test-Path $lnk2)) { Fail "Start menu shortcut not created" }
  $sc = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk2)
  if ($sc.Arguments -notmatch "claude2-app\.ps1`" -Name 2$") { Fail "shortcut doesn't run the launcher for Account 2: $($sc.Arguments)" }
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
  if (-not ($dry -match "sync:\s+on")) { Fail "dry run should show the sync on: $dry" }
  Pass "launcher dry run finds the app, the Account 2 folder and the sync"

  Set-Content (Join-Path $main "settings.json") '{"theme":"light"}'
  $out = & cmd /c (Join-Path $bin "claude2.cmd")
  if ($out -ne "CFG=$alt") { Fail "claude2.cmd started claude with: $out" }
  if ((Get-Content (Join-Path $alt "settings.json") -Raw) -notmatch "light") { Fail "claude2.cmd did not sync settings" }
  Pass "claude2.cmd syncs settings and starts claude on .claude-alt"

  Install-Claude2 -SharedTools
  Pass "re-running is safe"

  # --- Account 3, with a colored icon ---
  $ErrorActionPreference = "Continue"   # a missing Python or Pillow must not stop the test
  $havePillow = $false
  if (Get-Command python -ErrorAction SilentlyContinue) { python -c "import PIL" 2>$null; $havePillow = ($LASTEXITCODE -eq 0) }
  $ErrorActionPreference = "Stop"
  if ($havePillow) {
    $env:CLAUDE_ICON_SRC = Join-Path $t "logo.png"
    python -c "from PIL import Image, ImageDraw; i=Image.new('RGBA',(256,256),(0,0,0,0)); d=ImageDraw.Draw(i); d.rounded_rectangle((16,16,240,240),48,fill=(217,119,87,255)); d.ellipse((90,90,166,166),fill=(255,255,255,255)); i.save(r'$($env:CLAUDE_ICON_SRC)')"
  }
  Install-Claude2 -Name 3
  $lnk3 = Join-Path $programs "Claude (Account 3).lnk"
  if (-not (Test-Path $lnk3)) { Fail "Account 3 shortcut not created" }
  $sc3 = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk3)
  if ($sc3.Arguments -notmatch "-Name 3$") { Fail "Account 3 shortcut doesn't pass -Name 3: $($sc3.Arguments)" }
  $dry3 = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $bin "claude2-app.ps1") -Name 3 -DryRun
  if (-not ($dry3 -match [regex]::Escape($three))) { Fail "Account 3 dry run: $dry3" }
  if (-not ($dry3 -match [regex]::Escape((Join-Path $env:APPDATA "Claude-3")))) { Fail "Account 3 data folder: $dry3" }
  if (-not ($dry3 -match "sync:\s+off")) { Fail "Account 3 without -SharedTools should have the sync off: $dry3" }
  $out = & cmd /c (Join-Path $bin "claude3.cmd")
  if ($out -ne "CFG=$three") { Fail "claude3.cmd started claude with: $out" }
  if ((Get-Content (Join-Path $alt "settings.json") -Raw) -notmatch "light") { Fail "Account 3 changed Account 2" }
  Pass "-Name 3: claude3.cmd, shortcut and launcher use .claude-3 and Claude-3, sync off"

  $ico3 = Join-Path $bin "claude-account-3.ico"
  if (-not (Test-Path $ico3)) { Fail "Account 3 icon missing" }
  if ($sc3.IconLocation -notmatch [regex]::Escape($ico3)) { Fail "shortcut doesn't use the account icon: $($sc3.IconLocation)" }
  if ($havePillow) {
    $green = python -c "from PIL import Image; i=Image.open(r'$ico3').ico.getimage((256,256)).convert('RGBA'); r,g,b,a=i.getpixel((40,128)); print(int(g>r and g>b))"
    if ($green -ne "1") { Fail "Account 3 icon isn't the green, recolored one" }
    Pass "icons: colored Account 3 icon generated and used by the shortcut"
  } else {
    Pass "icons: Pillow not installed, plain icon used (fallback)"
  }

  $rejected = $false
  try { & (Join-Path $repo "windows\install.ps1") -Name "a b" -BinDir $bin | Out-Null } catch { $rejected = $true }
  if (-not $rejected) { Fail "accepted a bad name" }
  Pass "rejects unsafe account names"

  Install-Claude2 -Uninstall -Name 3
  if ((Test-Path $lnk3) -or (Test-Path (Join-Path $bin "claude3.cmd")) -or (Test-Path $ico3)) { Fail "Account 3 not fully uninstalled" }
  if (-not (Test-Path (Join-Path $bin "claude2-app.ps1")) -or -not (Test-Path $lnk2) -or -not (Test-Path (Join-Path $bin "claude2.cmd"))) { Fail "uninstalling Account 3 touched Account 2" }
  if (-not (Test-Path $three)) { Fail "uninstall deleted .claude-3" }
  Pass "uninstall -Name 3 removes only Account 3"

  # --- Account 2: turn the sync off, then uninstall ---
  Install-Claude2
  if (Test-Path (Join-Path $alt ".shared-tools")) { Fail "plain install did not turn the sync off" }
  if ((Get-Item (Join-Path $alt "skills") -Force).LinkType -ne "Junction") { Fail "plain install removed links" }
  Pass "plain install turns the sync off and leaves links alone"

  Install-Claude2 -Uninstall
  if (Test-Path (Join-Path $bin "claude2-app.ps1")) { Fail "uninstall left the launcher" }
  if (Test-Path $lnk2) { Fail "uninstall left the shortcut" }
  if (-not (Test-Path (Join-Path $main "skills\demo"))) { Fail "uninstall touched the main account" }
  if (-not (Test-Path $alt)) { Fail "uninstall deleted .claude-alt" }
  Pass "uninstall removes the launchers and keeps both accounts' data"

  Write-Output "All Windows install tests passed."
} finally {
  # Remove junctions first so deleting the temp folder can't follow them.
  foreach ($dir in (Join-Path $t "profile\.claude-alt"), (Join-Path $t "profile\.claude-3")) {
    Get-ChildItem $dir -Force -ErrorAction SilentlyContinue | Where-Object { $_.LinkType -eq "Junction" } |
      ForEach-Object { cmd /c rmdir "$($_.FullName)" }
  }
  $env:USERPROFILE = $realProfile
  Remove-Item $t -Recurse -Force -ErrorAction SilentlyContinue
}
