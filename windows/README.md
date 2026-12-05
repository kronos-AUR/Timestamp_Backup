# Timestamp Backup — Version Windows

Cette branche (`Windows`) porte Timestamp Backup sur Windows, installable en
ligne de commande via PowerShell. La version Linux (branche `master`) n'est
pas modifiée : tous les ajouts vivent dans le dossier `windows/`.

Le moteur de sauvegarde (`timestamp/backup/core.py`) fonctionne déjà nativement
sur Windows : les destinations `smb://` sont converties en chemins UNC
(`\\serveur\partage`), les archives compressées utilisent le format `.zip`,
et la planification passe par le Planificateur de tâches (`schtasks`).

## Prérequis

- Windows 10/11 avec **PowerShell 5.1+** (inclus par défaut)
- **Python 3.9+** installé depuis [python.org](https://www.python.org/downloads/)
  (cocher « Add python.exe to PATH » pendant l'installation)

## Installation (PowerShell)

```powershell
# Cloner le depot, branche Windows
git clone -b Windows https://github.com/kronos-AUR/Timestamp_Backup.git
cd Timestamp_Backup

# Installation en ligne de commande (CLI seule, profil utilisateur)
powershell -ExecutionPolicy Bypass -File .\windows\install.ps1

# Avec l'interface graphique (installe aussi PyQt6 / WebView)
powershell -ExecutionPolicy Bypass -File .\windows\install.ps1 -WithGui

# Installation pour tous les utilisateurs (PowerShell administrateur requis)
powershell -ExecutionPolicy Bypass -File .\windows\install.ps1 -Scope Machine
```

L'installateur :

1. vérifie la présence de Python 3 ;
2. installe les dépendances pip (`cryptography` pour la CLI ; la stack GUI
   complète avec `-WithGui`) ;
3. copie le paquet dans `%LOCALAPPDATA%\Programs\timestamp-backup\timestamp`
   avec les chemins Windows (`%APPDATA%\timestamp-backup` pour la
   configuration, `%LOCALAPPDATA%\timestamp-backup` pour données et journaux) ;
4. crée les lanceurs `timestamp-backup-cli`, `timestamp-backup` et
   `timestamp-backup-gui` (`.ps1` + `.cmd`) dans `...\timestamp-backup\bin`
   et ajoute ce dossier au `PATH` ;
5. crée les raccourcis du menu Démarrer.

> Ouvrez une **nouvelle** console PowerShell après l'installation pour que le
> `PATH` soit pris en compte.

## Utilisation

```powershell
# Lister les profils
timestamp-backup-cli profile list

# Ajouter un profil de sauvegarde
timestamp-backup-cli profile add mes_docs D:\Backups C:\Users\%USERNAME%\Documents

# Lancer une sauvegarde (incrémentale par défaut)
timestamp-backup-cli run mes_docs

# Sauvegarde complète avec compression (.zip)
timestamp-backup-cli profile add mes_docs D:\Backups C:\Users\%USERNAME%\Documents --compress
timestamp-backup-cli run mes_docs --full

# Restaurer
timestamp-backup-cli restore D:\Backups\archives\backup_20240101_020000.zip C:\Restauration
timestamp-backup-cli restore --profile mon_restore

# Groupes de profils
timestamp-backup-cli group add tout mes_docs mes_images
timestamp-backup-cli run tout --group
```

La planification utilise automatiquement le **Planificateur de tâches Windows**
(dossier `\Timestamp`) via `schtasks`.

## Partages réseau (SMB)

Sous Windows, aucune dépendance supplémentaire n'est nécessaire : les
partages SMB sont accédés nativement via les chemins UNC (`\\serveur\partage`).
Connectez le partage au préalable si besoin :

```powershell
net use Z: \\serveur\partage /user:domaine\utilisateur
# puis utilisez Z:\... comme destination de sauvegarde
```

Les URI `smb://serveur/partage` restent acceptées et converties en UNC.

## Désinstallation

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\uninstall.ps1
# Pour supprimer aussi la configuration et les journaux :
powershell -ExecutionPolicy Bypass -File .\windows\uninstall.ps1 -Purge
```

## Emplacements des fichiers

| Élément | Chemin |
|---|---|
| Configuration | `%APPDATA%\timestamp-backup\config.json` |
| Journaux | `%LOCALAPPDATA%\timestamp-backup\logs\` |
| Données runtime (clés, icônes) | `%LOCALAPPDATA%\timestamp-backup\runtime\` |
| Exécutables | `%LOCALAPPDATA%\Programs\timestamp-backup\bin\` |
