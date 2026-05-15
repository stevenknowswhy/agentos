#!/bin/bash
# update.sh — Safe 7-step update pipeline for Open WebUI
# Usage: ./update.sh [--check-only] [--skip-snapshot]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/config.env" 2>/dev/null || true

CHECK_ONLY=false
SKIP_SNAPSHOT=false
for arg in "$@"; do
  case $arg in --check-only) CHECK_ONLY=true ;; --skip-snapshot) SKIP_SNAPSHOT=true ;; esac
done

CURRENT=$(cat "$ROOT_DIR/versions/current.txt" 2>/dev/null || echo "unknown")
LATEST=$(curl -sf "https://api.github.com/repos/open-webui/open-webui/releases/latest" \
  | python3 -c "import sys,json; print(json.load(sys.stdin).get('tag_name','unknown'))" 2>/dev/null || echo "unknown")

echo "[update] Current: $CURRENT"
echo "[update] Latest:  $LATEST"

if [ "$CURRENT" = "$LATEST" ]; then
  echo "[update] Already up to date"
  exit 0
fi

$CHECK_ONLY && echo "[update] Update available: $CURRENT → $LATEST (run without --check-only to apply)" && exit 0

read -p "Update from $CURRENT to $LATEST? [y/N] " CONFIRM
[[ "$CONFIRM" =~ ^[Yy]$ ]] || exit 0

# Step 1: Health check
echo "[update] Step 1/5: Health check"
"$SCRIPT_DIR/health-check.sh" || echo "[update]  ⚠ Health check warnings"

# Step 2: Snapshot
echo "[update] Step 2/5: Snapshot"
$SKIP_SNAPSHOT || "$SCRIPT_DIR/snapshot.sh" "pre-update-$LATEST"

# Step 3: Update config.env
echo "[update] Step 3/5: Update version"
sed -i '' "s/^OPENWEBUI_VERSION=.*/OPENWEBUI_VERSION=$LATEST/" "$ROOT_DIR/config.env"
echo "$CURRENT" > "$ROOT_DIR/versions/previous.txt"
echo "$LATEST" > "$ROOT_DIR/versions/current.txt"

# Step 4: Sync to config.json
echo "[update] Step 4/5: Sync config"
CONFIG_FILE="$HOME/Library/Application Support/open-webui/config.json"
if [ -f "$CONFIG_FILE" ]; then
  source "$ROOT_DIR/config.env"
  python3 -c "
import json
with open('$CONFIG_FILE', 'r') as f:
    cfg = json.load(f)
cfg.setdefault('envVars', {}).update({
    'OLLAMA_BASE_URL': '$OLLAMA_BASE_URL',
    'SEARXNG_QUERY_URL': '$SEARXNG_QUERY_URL',
    'WEB_SEARCH_ENGINE': '$WEB_SEARCH_ENGINE',
    'ENABLE_WEB_SEARCH': '$ENABLE_WEB_SEARCH',
})
if cfg.get('llamaCpp', {}).get('enabled', False):
    cfg['llamaCpp']['enabled'] = False
with open('$CONFIG_FILE', 'w') as f:
    json.dump(cfg, f, indent=2)
"
  echo "[update]   config.json synced"
fi

# Step 5: Record
echo "[update] Step 5/5: Record"
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) | $CURRENT -> $LATEST | SUCCESS" >> "$ROOT_DIR/versions/history.log"

echo "[update] ✓ Updated to $LATEST"
echo "[update] Restart Open WebUI to apply"
echo "[update] Rollback: ./scripts/rollback.sh"
