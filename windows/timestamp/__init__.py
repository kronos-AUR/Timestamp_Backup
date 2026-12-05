"""
Timestamp - Initialization module for Windows installation.

This module defines the base paths for a Windows installation.
It must be imported before any other timestamp module.
It mirrors the Linux layout using the native Windows locations:
  - config  -> %APPDATA%\\timestamp-backup
  - data    -> %LOCALAPPDATA%\\timestamp-backup
"""

import os
import sys
from pathlib import Path

# Installation directory (set by the launchers / overridable)
PKG_DIR = Path(
    os.environ.get("TIMESTAMP_BACKUP_HOME")
    or (Path(os.environ.get("LOCALAPPDATA", Path.home() / "AppData" / "Local"))
        / "Programs" / "timestamp-backup" / "timestamp")
)

# User configuration directory (Roaming)
CONFIG_DIR = Path(
    os.environ.get("APPDATA", Path.home() / "AppData" / "Roaming")
) / "timestamp-backup"

# User data directory (Local)
DATA_DIR = Path(
    os.environ.get("LOCALAPPDATA", Path.home() / "AppData" / "Local")
) / "timestamp-backup"

# User cache directory
CACHE_DIR = DATA_DIR / "cache"

# Logs directory
LOGS_DIR = DATA_DIR / "logs"

# Runtime directory
RUNTIME_DIR = DATA_DIR / "runtime"

# Icons directory (generated at runtime, no system icon theme on Windows)
ICONS_DIR = RUNTIME_DIR / "icons"


def ensure_directories():
    """Create necessary directories if they don't exist."""
    for directory in [CONFIG_DIR, DATA_DIR, LOGS_DIR, RUNTIME_DIR, CACHE_DIR]:
        directory.mkdir(parents=True, exist_ok=True)


# Add package directory to sys.path if needed
if str(PKG_DIR) not in sys.path:
    sys.path.insert(0, str(PKG_DIR))

# Initialize directories
ensure_directories()

# Define variables for other modules
# These variables will be used by backup.config, netshares, etc.
_project_root = CONFIG_DIR
_runtime_root = RUNTIME_DIR

# Export for compatibility
__all__ = [
    'PKG_DIR', 'CONFIG_DIR', 'DATA_DIR', 'CACHE_DIR',
    'LOGS_DIR', 'RUNTIME_DIR', 'ICONS_DIR',
    '_project_root', '_runtime_root',
    'ensure_directories'
]
