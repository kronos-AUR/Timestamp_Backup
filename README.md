# Timestamp

**Backup and restore tool with graphical user interface for Linux and windows**

[![AUR version](https://img.shields.io/aur/version/timestamp-backup?style=flat-square)](https://aur.archlinux.org/packages/timestamp-backup)
[![License](https://img.shields.io/badge/license-GPL--3.0--only-blue.svg?style=flat-square)](LICENSE)

Timestamp is a simple yet powerful backup solution designed for Linux users who want an easy-to-use tool with both GUI and CLI interfaces.

## Features

- **Graphical User Interface** - Modern, intuitive GUI based on PyQt6/WebView
- **Command Line Interface** - Full-featured CLI for automation and scripting
- **Multiple Backup Types** - Simple copy or compressed archives (zip, tar.gz)
- **Incremental Backups** - Only copy changed files to save time and space
- **Network Shares Support** - Backup to SMB/CIFS network shares
- **Scheduled Backups** - Automate backups using cron or systemd timers
- **Multiple Themes** - Choose from 4 different themes (Dark, Monokai, Amber, Flexoki)
- **Restore Functionality** - Restore individual files or entire backups
- **Backup Groups** - Run multiple backups in sequence
- **Linux** - Tested on Arch, Debian, Ubuntu, Kali, Fedora

## Installation


### From GitHub 

### Windows (PowerShell)

La version Windows se trouve sur la branche `Windows` (le dossier `windows/` y est ajouté). **Aucun prérequis** : ni git ni Python ne sont nécessaires, l'installateur les télécharge automatiquement.

Sur une machine neuve (sans git) :

```powershell
# 1. Télécharger la branche Windows en ZIP
Invoke-WebRequest -Uri "https://github.com/kronos-AUR/Timestamp_Backup/archive/refs/heads/Windows.zip" -OutFile "$env:USERPROFILE\Downloads\tb.zip"
Expand-Archive "$env:USERPROFILE\Downloads\tb.zip" "$env:USERPROFILE\Downloads\Timestamp_Backup" -Force

# 2. Installer (Python 3.9+ et les dépendances sont installés automatiquement)
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\Timestamp_Backup\Timestamp_Backup-Windows\windows\install.ps1"

#    Ou avec l'interface graphique (installe aussi PyQt6/WebView)
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\Timestamp_Backup\Timestamp_Backup-Windows\windows\install.ps1" -WithGui
```

Si git est déjà installé, le clone classique fonctionne aussi :

```powershell
git clone -b Windows https://github.com/kronos-AUR/Timestamp_Backup.git
cd Timestamp_Backup
powershell -ExecutionPolicy Bypass -File .\windows\install.ps1
```

Ouvrez ensuite une **nouvelle** console PowerShell, puis :

```powershell
timestamp-backup-cli profile add mon_backup D:\Backups C:\Users\%USERNAME%\Documents
timestamp-backup-cli run mon_backup
timestamp-backup-cli profile list
```

Détails et désinstallation : voir `windows/README.md` sur la branche `Windows`.

### Arch / CashyOS (pacman)

Clone the source repository and build the package locally:

```bash
git clone https://github.com/kronos-AUR/Timestamp_Backup.git
cd Timestamp_Backup
makepkg -si
```

`makepkg -si` downloads the sources (the `v<pkgver>` release tag referenced in the PKGBUILD), builds the package and installs the dependencies automatically. No AUR helper is needed.

### Debian / Ubuntu / Kali (apt)

There is no `.deb` package yet: clone the repository, install the dependencies with `apt`, then run Timestamp directly from the sources:

```bash
sudo apt update
sudo apt install python3 python3-pip \
    python3-pyqt6 python3-pyqt6.qtwebengine \
    python3-qtpy python3-pil python3-cryptography python3-pywebview \
    cron libxcb-cursor0

# Optional (SMB network shares, user directories):
sudo apt install python3-smbc gvfs-backends kio-fuse xdg-user-dirs

git clone https://github.com/kronos-AUR/Timestamp_Backup.git
cd Timestamp_Backup
python3 scripts/timestamp-backup-cli --help   # CLI
python3 scripts/timestamp-backup-gui          # GUI
```

### Fedora (dnf)

Same approach with `dnf`:

```bash
sudo dnf install python3 python3-pip \
    python3-pyqt6 python3-pyqt6-webengine \
    python3-qtpy python3-pillow python3-cryptography python3-pywebview \
    cronie xcb-util-cursor

# Optional (SMB network shares, user directories):
sudo dnf install gvfs-smb kio-fuse xdg-user-dirs

git clone https://github.com/kronos-AUR/Timestamp_Backup.git
cd Timestamp_Backup
python3 scripts/timestamp-backup-cli --help   # CLI
python3 scripts/timestamp-backup-gui          # GUI
```

On Debian/Fedora, the configuration is still stored in `~/.config/timestamp-backup/`. If a Python dependency is not packaged for your distribution, install it with pip instead (`pip install -r timestamp/requirements.txt`; on Debian 12+ / Ubuntu 23.04+ use a virtualenv or `pip install --user ...` because of PEP 668).

### Requirements

The list below uses Arch Linux package names; use the `apt`/`dnf` blocks above for Debian/Fedora equivalents.

**Required:**
- python
- python-pywebview (>=4.4)
- python-qtpy (>=2.4)
- python-pillow (>=10.0)
- python-cryptography (>=40.0)
- python-pyqt6
- python-pyqt6-webengine
- cronie
- xcb-util-cursor

**Optional:**
- python-smbc: Direct SMB support (network shares access without mounting)
- gvfs-smb: SMB mounting support for GNOME
- xdg-user-dirs: User directories management
- kio-fuse: SMB mounting support for KDE

Install optional dependencies with:
```bash
yay -S python-smbc gvfs-smb xdg-user-dirs kio-fuse
```

## Usage

### Graphical Interface

```bash
timestamp-backup-gui
```

### Command Line Interface

#### Profile Management

```bash
# List profiles
timestamp-backup-cli profile list

# Add a backup profile
timestamp-backup-cli profile add my_backup /backup/path /home/user/Documents

# Add a backup profile with compression
timestamp-backup-cli profile add my_backup /backup/path /home/user/Documents --compress

# Remove a profile
timestamp-backup-cli profile remove my_backup
```

#### Backup

```bash
# Run a backup
timestamp-backup-cli run my_backup

# Full backup (ignore incremental)
timestamp-backup-cli run my_backup --full

# Run a backup group
timestamp-backup-cli run my_group --group
```

#### Restore

```bash
# Manual restore
timestamp-backup-cli restore /backup/archive.tar.gz /restore/path

# Restore with incremental check
timestamp-backup-cli restore /backup/archive.tar.gz /restore/path --incremental

# Restore using a profile
timestamp-backup-cli restore --profile my_restore_profile

# Manage restore profiles
timestamp-backup-cli restore-profile add my_restore /backup/archive.tar.gz /restore/path
timestamp-backup-cli restore-profile list
timestamp-backup-cli restore-profile remove my_restore
```

Restoring a folder copies its content into the destination folder (the folder structure of the source is preserved); restoring an archive extracts its content the same way.

#### Scheduled Backups

Scheduled backups are managed through the GUI or automatically when creating schedules.

## Configuration

After installation, configuration files are stored in:
- `~/.config/timestamp-backup/config.json` - Main configuration
- `~/.local/share/timestamp-backup/logs/` - Log files
- `~/.local/share/timestamp-backup/runtime/` - Runtime data (icons, encryption keys)

## Themes

4 themes are available:
- `flexoki` - Flexoki theme (default)
- `dark` - Dark theme
- `monokai` - Monokai theme
- `amber` - Yellow/Gray theme

## Network Shares

### SMB Support

Timestamp supports SMB/CIFS network shares through multiple methods:

1. **Direct SMB (recommended)** - Install `python-smbc` for direct access without mounting
2. **GNOME GVFS** - Install `gvfs-smb` for GNOME integration
3. **KDE kio-fuse** - Install `kio-fuse` for KDE integration

### Adding a Network Share

In the GUI:
1. Go to Network page
2. Click "Add" button
3. Enter server details, credentials, and share name
4. Save and test connection

## Troubleshooting

### QtWebEngine and Wayland

If you use Wayland and the GUI doesn't open, try:
```bash
QT_QPA_PLATFORM=xcb timestamp-backup-gui
```

### SMB Issues

If network shares don't work:
1. Install `python-smbc` for direct SMB support
2. Or install `gvfs-smb` (GNOME) or `kio-fuse` (KDE) for mounting

### Cron Not Enabled

If scheduled backups don't run:
```bash
sudo systemctl enable --now cronie
```

## Uninstallation

# Manual
sudo pacman -Rns timestamp-backup

# Remove configuration files (optional)
rm -rf ~/.config/timestamp-backup/
rm -rf ~/.local/share/timestamp-backup/
```
