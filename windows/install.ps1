<#
.SYNOPSIS
    Installe Timestamp Backup sur Windows (version CLI, ou GUI avec -WithGui).

.DESCRIPTION
    - Installe Python 3.9+ si absent (winget, ou installateur python.org en repli),
      puis les dependances pip (CLI : cryptography ; -WithGui : stack GUI PyQt6/WebView).
    - Copie le paquet Python dans <InstallDir>\timestamp (par defaut
      %LOCALAPPDATA%\Programs\timestamp-backup) avec le __init__.py Windows
      (config dans %APPDATA%\timestamp-backup, donnees dans %LOCALAPPDATA%\timestamp-backup).
    - Cree les lanceurs timestamp-backup-cli / timestamp-backup / timestamp-backup-gui
      (.ps1 et .cmd) dans <InstallDir>\bin et ajoute ce dossier au PATH.
    - Cree les raccourcis du menu Demarrer.
    - Si la source n'est pas trouvee, utiliser -Clone (clone la branche Windows,
      installe Git for Windows si absent) ou d'abord download-source.ps1 (sans git).

.EXAMPLE
    # Depuis une extraction du zip de la branche Windows (voir download-source.ps1) :
    powershell -ExecutionPolicy Bypass -File .\windows\install.ps1

.EXAMPLE
    # Installation avec l'interface graphique :
    powershell -ExecutionPolicy Bypass -File .\windows\install.ps1 -WithGui

.EXAMPLE
    # Sans depot local : clone automatique de la branche Windows (installe git si besoin) :
    powershell -ExecutionPolicy Bypass -File .\windows\install.ps1 -Clone

.EXAMPLE
    # Installation machine (tous les utilisateurs) - PowerShell admin requis :
    powershell -ExecutionPolicy Bypass -File .\windows\install.ps1 -Scope Machine
#>
[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Programs\timestamp-backup'),
    [string]$SourcePath = (Split-Path -Parent $PSScriptRoot),
    [switch]$WithGui,
    [switch]$NoPath,
    [switch]$Clone,
    [ValidateSet('User', 'Machine')]
    [string]$Scope = 'User'
)

$ErrorActionPreference = 'Stop'
$RepoUrl = 'https://github.com/kronos-AUR/Timestamp_Backup.git'
$RepoBranch = 'Windows'

function Write-Step([string]$msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Ok([string]$msg)   { Write-Host "    $msg" -ForegroundColor Green }
function Fail([string]$msg) {
    Write-Host "ERREUR : $msg" -ForegroundColor Red
    exit 1
}

if ($PSVersionTable.PSVersion.Major -lt 5) {
    Fail "PowerShell 5.1 ou superieur requis (Windows 10/11 embarque PowerShell 5.1)."
}

# --- Dependances : Python 3 et git ------------------------------------------

function Refresh-Path {
    # Recharge le PATH depuis le registre (les installateurs silencieux y
    # inscrivent leur dossier, mais pas dans la console courante).
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user    = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user;$env:Path"
}

function Test-PythonOk([string]$exe) {
    & $exe -c "import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)" 2>$null
    return ($LASTEXITCODE -eq 0)
}

function Find-Python {
    foreach ($candidate in @('py', 'python', 'python3')) {
        $cmd = Get-Command $candidate -ErrorAction SilentlyContinue
        if ($cmd -and (Test-PythonOk $cmd.Source)) { return $cmd.Source }
    }
    # Emplacements usuels apres une installation silencieuse de python.org
    $patterns = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python3*\python.exe'),
        (Join-Path $env:ProgramFiles 'Python3*\python.exe'),
        'C:\Python3*\python.exe'
    )
    foreach ($pattern in $patterns) {
        $hit = Get-Item $pattern -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit -and (Test-PythonOk $hit.FullName)) { return $hit.FullName }
    }
    return $null
}

function Install-Python {
    Write-Step "Python 3.9+ est introuvable : installation..."
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        Write-Host "    Tentative via winget (App Installer)..."
        & winget install --id Python.Python.3.12 -e --accept-source-agreements --accept-package-agreements --silent
        if ($LASTEXITCODE -eq 0) {
            Refresh-Path
            $p = Find-Python
            if ($p) { Write-Ok "Python installe via winget : $p"; return }
        }
    }
    # Repli : installateur officiel python.org, silencieux, PATH utilisateur
    $url = 'https://www.python.org/ftp/python/3.12.8/python-3.12.8-amd64.exe'
    $installer = Join-Path $env:TEMP 'python-3.12.8-amd64.exe'
    Write-Host "    Telechargement de l'installateur Python depuis python.org..."
    Invoke-WebRequest -Uri $url -OutFile $installer -UseBasicParsing
    Start-Process -FilePath $installer -Wait -ArgumentList '/quiet InstallAllUsers=0 PrependPath=1 Include_pip=1'
    Refresh-Path
    $p = Find-Python
    if ($p) { Write-Ok "Python installe : $p"; return }
    Fail ("Impossible de trouver Python apres installation. Installez-le manuellement depuis " +
          "https://www.python.org/downloads/ (case 'Add python.exe to PATH'), puis relancez ce script.")
}

function Install-Git {
    Write-Step "Git est introuvable : installation..."
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        & winget install --id Git.Git -e --accept-source-agreements --accept-package-agreements --silent
        if ($LASTEXITCODE -eq 0) { Refresh-Path; return }
    }
    $url = 'https://github.com/git-for-windows/git/releases/download/v2.47.1.windows.1/Git-2.47.1-64-bit.exe'
    $installer = Join-Path $env:TEMP 'Git-2.47.1-64-bit.exe'
    Write-Host "    Telechargement de Git for Windows..."
    Invoke-WebRequest -Uri $url -OutFile $installer -UseBasicParsing
    Start-Process -FilePath $installer -Wait -ArgumentList '/VERYSILENT /NORESTART'
    Refresh-Path
}

# --- 1. Source : clone si demande -------------------------------------------
$pkgSource = Join-Path $SourcePath 'timestamp'
if (-not (Test-Path (Join-Path $pkgSource 'cli.py'))) {
    if ($Clone) {
        Write-Step "Source absente : clone de la branche '$RepoBranch'..."
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Install-Git }
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
            Fail "Git n'a pas pu etre installe. Relancez ce script dans une nouvelle console, ou utilisez download-source.ps1 (sans git)."
        }
        $cloneDir = Join-Path $env:TEMP 'Timestamp_Backup-clone'
        if (Test-Path $cloneDir) { Remove-Item $cloneDir -Recurse -Force }
        & git clone -b $RepoBranch $RepoUrl $cloneDir
        if ($LASTEXITCODE -ne 0) { Fail "git clone a echoue." }
        $SourcePath = $cloneDir
        $pkgSource = Join-Path $SourcePath 'timestamp'
    } else {
        Fail ("Paquet introuvable dans '$pkgSource'. Telechargez d'abord la branche '$RepoBranch' " +
              "(voir windows/download-source.ps1, sans git requis), ou relancez avec -Clone.")
    }
}
if (-not (Test-Path (Join-Path $PSScriptRoot 'timestamp\__init__.py'))) {
    Fail "Variante Windows de timestamp\__init__.py introuvable dans '$PSScriptRoot'."
}
Write-Ok "Source prete : $SourcePath"

# --- 2. Python 3 --------------------------------------------------------------
Write-Step "Recherche de Python 3..."
$python = Find-Python
if (-not $python) { Install-Python; $python = Find-Python }
if (-not $python) { Fail "Python 3.9+ introuvable." }
$pyVersion = (& $python -c "import sys; print(sys.version.split()[0])")
Write-Ok "Python $pyVersion : $python"

# --- 3. Installer les dependances pip ---------------------------------------
$reqFile = if ($WithGui) { Join-Path $PSScriptRoot 'requirements-gui.txt' }
           else         { Join-Path $PSScriptRoot 'requirements-cli.txt' }
Write-Step "Installation des dependances pip ($(Split-Path -Leaf $reqFile))..."
& $python -m pip install --user -r $reqFile
if ($LASTEXITCODE -ne 0) { Fail "pip a echoue (code $LASTEXITCODE)." }
Write-Ok "Dependances installees."

# --- 4. Copier le paquet -----------------------------------------------------
Write-Step "Copie du paquet dans '$InstallDir\timestamp'..."
$pkgDest = Join-Path $InstallDir 'timestamp'
if (Test-Path $pkgDest) { Remove-Item $pkgDest -Recurse -Force }
New-Item -ItemType Directory -Path $pkgDest -Force | Out-Null
Copy-Item (Join-Path $pkgSource '*') $pkgDest -Recurse -Force
# Variante Windows des chemins (%APPDATA% / %LOCALAPPDATA%)
Copy-Item (Join-Path $PSScriptRoot 'timestamp\__init__.py') (Join-Path $pkgDest '__init__.py') -Force
Write-Ok "Paquet copie."

# --- 5. Lanceurs -------------------------------------------------------------
Write-Step "Creation des lanceurs dans '$InstallDir\bin'..."
$binDir = Join-Path $InstallDir 'bin'
New-Item -ItemType Directory -Path $binDir -Force | Out-Null
foreach ($name in @('timestamp-backup-cli', 'timestamp-backup-gui', 'timestamp-backup')) {
    Copy-Item (Join-Path $PSScriptRoot "scripts\$name.py") (Join-Path $binDir "$name.py") -Force
}

$ps1Wrapper = @'
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Args)
& '{PYTHON}' '{BIN}\{NAME}.py' @Args
'@
$cmdWrapper = @'
@echo off
"{PYTHON}" "%~dp0\{NAME}.py" %*
'@
foreach ($name in @('timestamp-backup-cli', 'timestamp-backup-gui', 'timestamp-backup')) {
    $ps1 = $ps1Wrapper.Replace('{PYTHON}', $python).Replace('{BIN}', $binDir).Replace('{NAME}', $name)
    $ps1 | Set-Content (Join-Path $binDir "$name.ps1") -Encoding UTF8
    $cmd = $cmdWrapper.Replace('{PYTHON}', $python).Replace('{NAME}', $name)
    $cmd | Set-Content (Join-Path $binDir "$name.cmd") -Encoding ASCII
}
Write-Ok "Lanceurs .ps1 et .cmd crees."

# --- 6. Ajouter au PATH ------------------------------------------------------
if (-not $NoPath) {
    Write-Step "Ajout de '$binDir' au PATH ($Scope)..."
    $target = if ($Scope -eq 'Machine') { 'Machine' } else { 'User' }
    $currentPrincipal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    $isAdmin = $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($Scope -eq 'Machine' -and -not $isAdmin) {
        Write-Host "    AVERTISSEMENT : -Scope Machine necessite un PowerShell admin ; PATH utilisateur modifie a la place." -ForegroundColor Yellow
        $target = 'User'
    }
    $current = [Environment]::GetEnvironmentVariable('Path', $target)
    if ($current -notlike "*$binDir*") {
        [Environment]::SetEnvironmentVariable('Path', "$current;$binDir", $target)
        Write-Ok "PATH mis a jour ($target). Ouvrez une nouvelle console pour l'utiliser."
    } else {
        Write-Ok "Deja present dans le PATH ($target)."
    }
}

# --- 7. Raccourcis menu Demarrer ----------------------------------------------
Write-Step "Creation des raccourcis du menu Demarrer..."
$startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Timestamp Backup'
New-Item -ItemType Directory -Path $startMenu -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$targets = @('timestamp-backup-cli')
if ($WithGui) { $targets += @('timestamp-backup-gui') }
foreach ($name in $targets) {
    $lnk = Join-Path $startMenu "$name.lnk"
    $sc = $wsh.CreateShortcut($lnk)
    $sc.TargetPath = 'powershell.exe'
    $sc.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$binDir\$name.ps1`""
    $sc.WorkingDirectory = $binDir
    $sc.IconLocation = "$python,0"
    $sc.Save()
}
Write-Ok "Raccourcis crees dans '$startMenu'."

# --- 8. Resume ----------------------------------------------------------------
Write-Host ""
Write-Host "Installation terminee !" -ForegroundColor Green
Write-Host "  Commandes (nouvelle console) :"
Write-Host "    timestamp-backup-cli profile list"
Write-Host "    timestamp-backup-cli profile add mon_backup D:\Backups C:\Users\%USERNAME%\Documents"
Write-Host "    timestamp-backup-cli run mon_backup"
if ($WithGui) { Write-Host "    timestamp-backup-gui" }
Write-Host ""
Write-Host "  Configuration : $env:APPDATA\timestamp-backup\config.json"
Write-Host "  Journaux      : $env:LOCALAPPDATA\timestamp-backup\logs"
Write-Host "  Desinstallation: powershell -ExecutionPolicy Bypass -File '$PSScriptRoot\uninstall.ps1'"
