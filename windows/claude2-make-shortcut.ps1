# Creates the Start menu shortcut for an extra account, e.g. "Claude (Account 2)", for claude2-app.ps1 (same folder).
#   .\claude2-make-shortcut.ps1 [-Name 3]
# Run it from a normal PowerShell window, not from inside a Claude session: the Store app's
# file virtualization can hide files it writes under %APPDATA%.
# Re-run after a Claude update to refresh the icon, or if the shortcut's icon goes blank.
param([string]$Name = "2")
. (Join-Path $PSScriptRoot "claude2-account.ps1")
$acct = Get-ClaudeAccount $Name
$bin = $PSScriptRoot
$ico = Join-Path $bin $acct.Icon

# Icon: the app's own logo recolored for this account, with a badge, made by make-account-icon.py.
# Needs Python with Pillow; otherwise the app's plain icon is copied out of the versioned Store folder.
$made = $false
$src = Find-ClaudeIconSource
$gen = Join-Path $bin "make-account-icon.py"
if ($src -and (Test-Path $src) -and (Test-Path $gen)) {
  # Try each Python until one has Pillow. Its error output must not stop the script
  # (Windows PowerShell 5.1 turns a native command's stderr into an error when ErrorActionPreference is Stop).
  $eap = $ErrorActionPreference; $ErrorActionPreference = "Continue"
  foreach ($try in @(@("python"), @("py", "-3"))) {
    if (-not (Get-Command $try[0] -ErrorAction SilentlyContinue)) { continue }
    $pyArgs = @($try | Select-Object -Skip 1)
    & $try[0] @pyArgs $gen $src $ico $acct.Name 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0 -and (Test-Path $ico)) { $made = $true; break }
  }
  $ErrorActionPreference = $eap
}
if (-not $made) {
  if (Test-Path $ico) {
    "Kept the existing icon (to make a colored one: install Python and 'pip install pillow', then re-run)."
  } else {
    $exe = Find-ClaudeExe
    if ($exe -and (Test-Path $exe)) {
      Add-Type -AssemblyName System.Drawing
      $icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exe)
      $fs = [System.IO.File]::Create($ico); $icon.Save($fs); $fs.Close()
      "Using Claude's plain icon (for a colored one: install Python and 'pip install pillow', then re-run)."
    } else {
      Write-Warning "Claude.exe not found; the shortcut gets the default icon."
    }
  }
}

$lnk = Join-Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Programs, [Environment+SpecialFolderOption]::Create)) "Claude ($($acct.Label)).lnk"
$sh = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
# conhost --headless runs the launcher with no console window at all. -WindowStyle Hidden alone is
# ignored when Windows Terminal is the default terminal, and the app then writes its log into a
# window that stays open (closing it closes the app).
$sh.TargetPath = Join-Path $env:SystemRoot "System32\conhost.exe"
$sh.Arguments = "--headless powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$bin\claude2-app.ps1`" -Name $($acct.Name)"
if (Test-Path $ico) { $sh.IconLocation = $ico }
$sh.WorkingDirectory = $env:USERPROFILE
$sh.Save()
"Created: $lnk"
