# Really installs Tok, opens it, updates it, then uninstalls it.
# powershell installation/try.ps1 installation\sortie\Tok-0.1.0.exe
param([Parameter(Mandatory)] [string] $Installer)
$ErrorActionPreference = "Stop"
$app = "$env:LOCALAPPDATA\Programs\Tok"
$data = "$env:APPDATA\fr.tok\Tok"

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class Keyboard {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
  [DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
}
"@

function Check($condition, $what) {
  if (-not $condition) { throw "FAILED: $what" }
  Write-Host "ok   $what"
}

function Install {
  $p = Start-Process $Installer -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/CURRENTUSER" -Wait -PassThru
  Check ($p.ExitCode -eq 0) "the installer ends well"
}

function Open([switch] $WithOde) {
  $stopwatch = [Diagnostics.Stopwatch]::StartNew()
  $p = Start-Process "$app\tok.exe" -PassThru
  while ($p.MainWindowTitle -ne "Tok" -and $stopwatch.Elapsed.TotalSeconds -lt 30) {
    Start-Sleep -Milliseconds 50
    $p.Refresh()
  }
  $script:startup = $stopwatch.Elapsed.TotalSeconds
  Start-Sleep 10
  $p.Refresh()
  Check (-not $p.HasExited) "the app stays open"
  Check ($p.MainWindowTitle -eq "Tok") "the window is called Tok"
  if ($WithOde) {
    # In the repertoire, the PC key "a" plays C 60: the "Ouvrir" label.
    # Tok reads the physical place of the key: the stroke must carry its scan code (0x1E).
    [void] [Keyboard]::SetForegroundWindow($p.MainWindowHandle)
    Start-Sleep 1
    [Keyboard]::keybd_event(0x41, 0x1E, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 100
    [Keyboard]::keybd_event(0x41, 0x1E, 2, [UIntPtr]::Zero)
    Start-Sleep 5
    $p.Refresh()
    $script:memory = $p.WorkingSet64 / 1MB
  }
  Stop-Process $p
  Start-Sleep 2
}

Install
Check (Test-Path "$app\atelier\atelier.exe") "the atelier is there"
Check ((Get-ChildItem "$app\licences").Count -ge 8) "the licenses are there"
Open
Check (Test-Path "$data\morceaux\ode-a-la-joie\morceau.json") "the Ode to Joy is installed"

# The installed atelier works without Python.
$path = $env:PATH
$env:PATH = "$env:SystemRoot\System32"
& "$app\atelier\atelier.exe" importer "$PWD\morceaux\ode-a-la-joie\source.musicxml" --vers "$env:TEMP\ode-installee"
Check ($LASTEXITCODE -eq 0) "the installed atelier imports the Ode"
$env:PATH = $path

# Updating keeps the data.
Set-Content "$data\reglages.json" '{"version": 1, "volume": 0.42, "accueilVu": true}'
Install
Open -WithOde
"Startup: {0:N1} s, memory: {1:N0} MB" -f $startup, $memory | Tee-Object -Append $env:GITHUB_STEP_SUMMARY
Check (Test-Path "$data\temps.json") "the key stroke arrived"
Check ((Get-Content "$data\temps.json" -Raw) -match "ode-a-la-joie") "the Ode to Joy is open"
Check ($startup -lt 3) "the app starts in less than 3 seconds"
Check ($memory -lt 400) "the app takes less than 400 MB"
Check ((Get-Content "$data\reglages.json" -Raw) -match "0.42") "an update keeps the settings"

# Tok updates itself: same options as GithubUpdater, with the app open.
$before = Start-Process "$app\tok.exe" -PassThru
Start-Sleep 5
$options = "/SILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/CURRENTUSER", "/relancer=1"
$p = Start-Process $Installer -ArgumentList $options -PassThru
Stop-Process $before
$p.WaitForExit()
Check ($p.ExitCode -eq 0) "the update launched by Tok ends well"
Start-Sleep 5
$after = @(Get-Process tok -ErrorAction SilentlyContinue)
Check ($after.Count -eq 1 -and $after[0].Id -ne $before.Id) "Tok opens again on its own"
Check ((Get-Content "$data\reglages.json" -Raw) -match "0.42") "and keeps the settings"
$after | Stop-Process
Start-Sleep 2

$p = Start-Process "$app\unins000.exe" -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES" -Wait -PassThru
Start-Sleep 3
Check (-not (Test-Path "$app\tok.exe")) "the app is removed"
Check (Test-Path "$data\morceaux\ode-a-la-joie\morceau.json") "the data stay"
