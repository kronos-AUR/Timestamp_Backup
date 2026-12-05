<#
.SYNOPSIS
    Desinstalle Timestamp Backup (version Windows).

.DESCRIPTION
    - Retire <InstallDir>\bin du PATH (User ou Machine).
    - Supprime les raccourcis du menu Demarrer.
    - Supprime le dossier d'installation.
    - Avec -Purge, supprime aussi la configuration (%APPDATA%\timestamp-backup)
      et les donnees/journaux (%LOCALAPPDATA%\timestamp-backup).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\windows\uninstall.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\windows\uninstall.ps1 -Purge
#>
[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Programs\timestamp-backup'),
    [switch]$Purge,
    [ValidateSet('User', 'Machine')]
    [string]$Scope = 'User'
)

$ErrorActionPreference = 'Stop'

function Write-Step([string]$msg) { Write-Host "==> $msg" -ForegroundColor Cyan }

$binDir = Join-Path $InstallDir 'bin'

Write-Step "Retrait de '$binDir' du PATH ($Scope)..."
$target = if ($Scope -eq 'Machine') { 'Machine' } else { 'User' }
$current = [Environment]::GetEnvironmentVariable('Path', $target)
if ($current) {
    $parts = $current -split ';' | Where-Object { $_ -and ($_ -ne $binDir) }
    [Environment]::SetEnvironmentVariable('Path', ($parts -join ';'), $target)
    Write-Host "    PATH mis a jour."
}

Write-Step "Suppression des raccourcis du menu Demarrer..."
$startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Timestamp Backup'
if (Test-Path $startMenu) {
    Remove-Item $startMenu -Recurse -Force
    Write-Host "    Raccourcis supprimes."
}

Write-Step "Suppression du dossier d'installation '$InstallDir'..."
if (Test-Path $InstallDir) {
    Remove-Item $InstallDir -Recurse -Force
    Write-Host "    Dossier supprime."
}

if ($Purge) {
    Write-Step "Suppression de la configuration et des donnees (-Purge)..."
    foreach ($dir in @(
        (Join-Path $env:APPDATA 'timestamp-backup'),
        (Join-Path $env:LOCALAPPDATA 'timestamp-backup')
    )) {
        if (Test-Path $dir) {
            Remove-Item $dir -Recurse -Force
            Write-Host "    $dir supprime."
        }
    }
}

Write-Host "Desinstallation terminee." -ForegroundColor Green
