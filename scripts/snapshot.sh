#!/bin/bash
# snapshot.sh — Point-in-time snapshot of entire stack
# Usage: ./snapshot.sh [label]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/config.env" 2>/dev/null || true

BACKUP_DIR="$ROOT_DIR/backups/snapshots"
VERSIONS_DIR="$ROOT_DIR/versions"
LABEL="${1:-manual}"
TIMESTAMP=$(date +%Y-%m-%dT%H-%M-%S)
SNAPSHOT_NAME="${TIMESTAMP}-${LABEL}"
SNAPSHOT_DIR="$BACKUP_DIR/$SNAPSHOT_NAME"
CURRENT_VERSION=$(cat "$VERSIONS_DIR/current.txt" 2>/dev/null || echo "unknown")

mkdir -p "$SNAPSHOT_DIR"

echo "[snapshot] Creating: $SNAPSHOT_NAME"
echo "[snapshot] Version: $CURRENT_VERSION"

# Snapshot configs
tar czf "$SNAPSHOT_DIR/configs.tar.gz" \
  -C "$ROOT_DIR" \
  --exclude=.git \
  --exclude=backups \
  --exclude=data \
  . 2>/dev/null
echo "[snapshot]   configs ✓"

# Snapshot Open WebUI data dir
WEBUI_DATA="$HOME/Library/Application Support/open-webui/data"
if [ -d "$WEBUI_DATA" ]; then
  tar czf "$SNAPSHOT_DIR/openwebui-data.tar.gz" \
    -C "$HOME/Library/Application Support/open-webui" \
    data/ 2>/dev/null
  echo "[snapshot]   Open WebUI data ✓"
fi

# Snapshot AI vault content
vault="${VAULT_PATH:-/Volumes/Elements/LifeOS}"
for folder in "AI Generated" "Research" "AI Chats"; do
  if [ -d "$vault/$folder" ]; then
    tar czf "$SNAPSHOT_DIR/vault-$(echo $folder | tr ' ' '-').tar.gz" \
      -C "$vault" "$folder" 2>/dev/null || true
    echo "[snapshot]   Vault/$folder ✓"
  fi
done

# Write manifest
cat > "$SNAPSHOT_DIR/manifest.json" << EOF
{
  "snapshot_name": "$SNAPSHOT_NAME",
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "label": "$LABEL",
  "version": "$CURRENT_VERSION"
}
EOF
echo "[snapshot]   manifest ✓"

echo "[snapshot] Done: $(du -sh "$SNAPSHOT_DIR" | cut -f1)"
echo "$SNAPSHOT_NAME" > "$VERSIONS_DIR/last_snapshot.txt"
