# Installe Tok pour de vrai, l'ouvre, le met à jour, puis le désinstalle.
# powershell installation/essayer.ps1 installation\sortie\Tok-0.1.0.exe
param([Parameter(Mandatory)] [string] $Installeur)
$ErrorActionPreference = "Stop"
$app = "$env:LOCALAPPDATA\Programs\Tok"
$donnees = "$env:APPDATA\fr.tok\Tok"

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class Clavier {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr fenetre);
  [DllImport("user32.dll")] public static extern void keybd_event(byte touche, byte code, uint geste, UIntPtr plus);
}
"@

function Verifier($vrai, $quoi) {
  if (-not $vrai) { throw "ÉCHEC : $quoi" }
  Write-Host "ok   $quoi"
}

function Installer {
  $p = Start-Process $Installeur -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/CURRENTUSER" -Wait -PassThru
  Verifier ($p.ExitCode -eq 0) "l'installeur finit bien"
}

function Ouvrir([switch] $AvecLOde) {
  $chrono = [Diagnostics.Stopwatch]::StartNew()
  $p = Start-Process "$app\tok.exe" -PassThru
  while ($p.MainWindowTitle -ne "Tok" -and $chrono.Elapsed.TotalSeconds -lt 30) {
    Start-Sleep -Milliseconds 50
    $p.Refresh()
  }
  $script:demarrage = $chrono.Elapsed.TotalSeconds
  Start-Sleep 10
  $p.Refresh()
  Verifier (-not $p.HasExited) "l'app reste ouverte"
  Verifier ($p.MainWindowTitle -eq "Tok") "la fenêtre s'appelle Tok"
  if ($AvecLOde) {
    # Au répertoire, la touche « a » du clavier du PC joue le do 60 : l'étiquette « Ouvrir ».
    # Tok lit la place physique de la touche : la frappe doit porter son code (0x1E).
    [void] [Clavier]::SetForegroundWindow($p.MainWindowHandle)
    Start-Sleep 1
    [Clavier]::keybd_event(0x41, 0x1E, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 100
    [Clavier]::keybd_event(0x41, 0x1E, 2, [UIntPtr]::Zero)
    Start-Sleep 5
    $p.Refresh()
    $script:memoire = $p.WorkingSet64 / 1MB
  }
  Stop-Process $p
  Start-Sleep 2
}

Installer
Verifier (Test-Path "$app\atelier\atelier.exe") "l'atelier est là"
Verifier ((Get-ChildItem "$app\licences").Count -ge 8) "les licences sont là"
Ouvrir
Verifier (Test-Path "$donnees\morceaux\ode-a-la-joie\morceau.json") "l'Ode à la joie est installée"

# L'atelier installé marche sans Python.
$chemin = $env:PATH
$env:PATH = "$env:SystemRoot\System32"
& "$app\atelier\atelier.exe" importer "$PWD\morceaux\ode-a-la-joie\source.musicxml" --vers "$env:TEMP\ode-installee"
Verifier ($LASTEXITCODE -eq 0) "l'atelier installé importe l'Ode"
$env:PATH = $chemin

# Mettre à jour garde les données.
Set-Content "$donnees\reglages.json" '{"version": 1, "volume": 0.42, "accueilVu": true}'
Installer
Ouvrir -AvecLOde
"Démarrage : {0:N1} s, mémoire : {1:N0} Mo" -f $demarrage, $memoire | Tee-Object -Append $env:GITHUB_STEP_SUMMARY
Verifier (Test-Path "$donnees\temps.json") "la frappe est arrivée"
Verifier ((Get-Content "$donnees\temps.json" -Raw) -match "ode-a-la-joie") "l'Ode à la joie est ouverte"
Verifier ($demarrage -lt 3) "l'app démarre en moins de 3 secondes"
Verifier ($memoire -lt 400) "l'app prend moins de 400 Mo"
Verifier ((Get-Content "$donnees\reglages.json" -Raw) -match "0.42") "une mise à jour garde les réglages"

# Tok se met à jour lui-même : mêmes options que MiseAJourGithub, app ouverte.
$avant = Start-Process "$app\tok.exe" -PassThru
Start-Sleep 5
$options = "/SILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/CURRENTUSER", "/relancer=1"
$p = Start-Process $Installeur -ArgumentList $options -PassThru
Stop-Process $avant
$p.WaitForExit()
Verifier ($p.ExitCode -eq 0) "la mise à jour lancée par Tok finit bien"
Start-Sleep 5
$apres = @(Get-Process tok -ErrorAction SilentlyContinue)
Verifier ($apres.Count -eq 1 -and $apres[0].Id -ne $avant.Id) "Tok se rouvre tout seul"
Verifier ((Get-Content "$donnees\reglages.json" -Raw) -match "0.42") "et garde les réglages"
$apres | Stop-Process
Start-Sleep 2

$p = Start-Process "$app\unins000.exe" -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES" -Wait -PassThru
Start-Sleep 3
Verifier (-not (Test-Path "$app\tok.exe")) "l'app est retirée"
Verifier (Test-Path "$donnees\morceaux\ode-a-la-joie\morceau.json") "les données restent"
