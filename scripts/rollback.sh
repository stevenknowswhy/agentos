#!/bin/bash
# rollback.sh — Restore from a snapshot
# Usage: ./rollback.sh [--list] [--auto] [snapshot-name]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/config.env" 2>/dev/null || true

BACKUP_DIR="$ROOT_DIR/backups/snapshots"
AUTO=false
TARGET=""

for arg in "$@"; do
  case $arg in --list)
    echo "Snapshots:"
    ls -1t "$BACKUP_DIR" 2>/dev/null || echo "  (none)"
    exit 0
    ;;
  --auto) AUTO=true ;;
  *) TARGET="$arg" ;;
  esac
done

if [ -z "$TARGET" ]; then
  TARGET=$(ls -1t "$BACKUP_DIR" 2>/dev/null | head -1)
fi

SNAPSHOT_DIR="$BACKUP_DIR/$TARGET"
if [ ! -d "$SNAPSHOT_DIR" ]; then
  echo "[rollback] Snapshot not found: $TARGET"
  exit 1
fi

echo "[rollback] Restoring from: $TARGET"
VERSION=$(python3 -c "import json; print(json.load(open('$SNAPSHOT_DIR/manifest.json')).get('version','unknown'))" 2>/dev/null || echo "unknown")
echo "[rollback] Version: $VERSION"

$AUTO || read -p "Restore this snapshot? [y/N] " CONFIRM
$AUTO || [[ "$CONFIRM" =~ ^[Yy]$ ]] || exit 0

# Restore Open WebUI data
if [ -f "$SNAPSHOT_DIR/openwebui-data.tar.gz" ]; then
  echo "[rollback] Restoring Open WebUI data..."
  tar xzf "$SNAPSHOT_DIR/openwebui-data.tar.gz" \
    -C "$HOME/Library/Application Support/open-webui" 2>/dev/null
  echo "[rollback]   Open WebUI data restored"
fi

# Restore configs
if [ -f "$SNAPSHOT_DIR/configs.tar.gz" ]; then
  echo "[rollback] Restoring configs..."
  tar xzf "$SNAPSHOT_DIR/configs.tar.gz" -C "$ROOT_DIR" 2>/dev/null
  echo "[rollback]   Configs restored"
fi

echo "[rollback] ✓ Rollback complete — restart Open WebUI to apply"
