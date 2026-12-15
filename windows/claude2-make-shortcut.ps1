# Creates the "Claude (Account 2)" Start menu shortcut for claude2-app.ps1 (in the same folder).
# Run it from a normal PowerShell window, not from inside a Claude session: the Store app's
# file virtualization can hide files it writes under %APPDATA%.
# Re-run after a Claude update only if the shortcut's icon goes blank.
$bin = $PSScriptRoot
$ico = Join-Path $bin "claude2.ico"

$exe = $env:CLAUDE_DESKTOP_EXE
if (-not $exe) {
  $pkg = Get-AppxPackage -Name "Claude" -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($pkg) { $exe = Join-Path $pkg.InstallLocation "app\Claude.exe" }
}
if (-not $exe) {
  $legacy = Join-Path $env:LOCALAPPDATA "AnthropicClaude\claude.exe"
  if (Test-Path $legacy) { $exe = $legacy }
}

# Copy the app's icon out of the versioned MSIX folder, so the shortcut survives updates.
if ($exe -and (Test-Path $exe)) {
  Add-Type -AssemblyName System.Drawing
  $icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exe)
  $fs = [System.IO.File]::Create($ico); $icon.Save($fs); $fs.Close()
} else {
  Write-Warning "Claude.exe not found; the shortcut gets the default icon."
}

$lnk = Join-Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Programs, [Environment+SpecialFolderOption]::Create)) "Claude (Account 2).lnk"
$sh = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
# conhost --headless runs the launcher with no console window at all. -WindowStyle Hidden alone is
# ignored when Windows Terminal is the default terminal, and the app then writes its log into a
# window that stays open (closing it closes the app).
$sh.TargetPath = Join-Path $env:SystemRoot "System32\conhost.exe"
$sh.Arguments = "--headless powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$bin\claude2-app.ps1`""
if (Test-Path $ico) { $sh.IconLocation = $ico }
$sh.WorkingDirectory = $env:USERPROFILE
$sh.Save()
"Created: $lnk"
