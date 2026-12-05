<#
.SYNOPSIS
    Telecharge la branche Windows de Timestamp Backup en ZIP, sans avoir besoin de git.

.DESCRIPTION
    Utilise Invoke-WebRequest + Expand-Archive (disponibles nativement sur
    Windows 10/11) pour recuperer l'archive de la branche depuis GitHub.
    Aucune installation prealable requise (ni git, ni Python).

    Ensuite, lancez l'installation :
        powershell -ExecutionPolicy Bypass -File .\windows\install.ps1
    (install.ps1 installera Python 3 et les dependances pip tout seul).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\windows\download-source.ps1

.EXAMPLE
    # Telecharge aussi Git for Windows (winget ou installateur officiel) :
    powershell -ExecutionPolicy Bypass -File .\windows\download-source.ps1 -InstallGit
#>
[CmdletBinding()]
param(
    [string]$Branch = 'Windows',
    [string]$Destination = (Join-Path $env:USERPROFILE 'Downloads\Timestamp_Backup'),
    [switch]$InstallGit
)

$ErrorActionPreference = 'Stop'
$Repo = 'kronos-AUR/Timestamp_Backup'

function Write-Step([string]$msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Fail([string]$msg) {
    Write-Host "ERREUR : $msg" -ForegroundColor Red
    exit 1
}

Write-Step "Telechargement de la branche '$Branch' de $Repo (ZIP, sans git)..."
$zipUrl = "https://github.com/$Repo/archive/refs/heads/$Branch.zip"
$zipPath = Join-Path $env:TEMP "Timestamp_Backup-$Branch.zip"
Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath -UseBasicParsing

Write-Step "Extraction dans '$Destination'..."
if (Test-Path $Destination) { Remove-Item $Destination -Recurse -Force }
New-Item -ItemType Directory -Path $Destination -Force | Out-Null
Expand-Archive -Path $zipPath -DestinationPath $Destination -Force
Remove-Item $zipPath -Force

$srcDir = Join-Path $Destination "Timestamp_Backup-$Branch"
if (-not (Test-Path (Join-Path $srcDir 'windows\install.ps1'))) {
    Fail "Archive extraite mais 'windows\install.ps1' est introuvable dans '$srcDir'."
}

if ($InstallGit) {
    Write-Step "Installation de Git for Windows..."
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        & winget install --id Git.Git -e --accept-source-agreements --accept-package-agreements --silent
    } else {
        $url = 'https://github.com/git-for-windows/git/releases/download/v2.47.1.windows.1/Git-2.47.1-64-bit.exe'
        $installer = Join-Path $env:TEMP 'Git-2.47.1-64-bit.exe'
        Invoke-WebRequest -Uri $url -OutFile $installer -UseBasicParsing
        Start-Process -FilePath $installer -Wait -ArgumentList '/VERYSILENT /NORESTART'
    }
    Write-Host "    Git installe (nouvelle console requise pour 'git' dans le PATH)." -ForegroundColor Green
}

Write-Host ""
Write-Host "Source prete dans : $srcDir" -ForegroundColor Green
Write-Host "Lancez maintenant l'installation :"
Write-Host "    powershell -ExecutionPolicy Bypass -File `"$srcDir\windows\install.ps1`""
Write-Host "    (ajoutez -WithGui pour l'interface graphique)"
