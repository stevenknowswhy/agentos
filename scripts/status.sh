#!/bin/bash
# status.sh — Show status of all services

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/config.env" 2>/dev/null || true

echo ""
echo "📊 Second Brain Status"
echo "══════════════════════"

# Open WebUI
if pgrep -f "open-webui serve" >/dev/null 2>&1; then
  OW_PORT=$(ps -o args= -p $(pgrep -f "open-webui serve" | head -1) 2>/dev/null | awk '{for(i=1;i<=NF;i++){if($i=="--port") print $(i+1)}}' || echo "?")
  echo "  ✓ Open WebUI  : http://127.0.0.1:${OW_PORT:-8080}"
else
  echo "  ✗ Open WebUI  : not running"
fi

# Ollama
if curl -sf http://localhost:11434/api/tags > /dev/null 2>&1; then
  MODELS=$(curl -sf http://localhost:11434/api/tags | python3 -c "import sys,json; print(', '.join(m['name'] for m in json.load(sys.stdin).get('models',[])))" 2>/dev/null)
  echo "  ✓ Ollama      : $MODELS"
else
  echo "  ✗ Ollama      : not running"
fi

# Docker services
for svc in searxng brain-mcp brain-watcher brain-version-watcher; do
  STATUS=$(docker ps --filter name=$svc --format "{{.Status}}" 2>/dev/null | head -1)
  PORT=$(docker ps --filter name=$svc --format "{{.Ports}}" 2>/dev/null | sed 's/.*:\([0-9]*\)->.*/\1/')
  if [ -n "$STATUS" ]; then
    echo "  ✓ $(echo $svc | sed 's/brain-//')  : port $PORT ($STATUS)"
  else
    echo "  ✗ $(echo $svc | sed 's/brain-//')  : not running"
  fi
done

# Vault
VAULT="${VAULT_PATH:-/Volumes/Elements/LifeOS}"
if [ -d "$VAULT" ]; then
  N=$(find "$VAULT" -name "*.md" -not -path "*/.obsidian/*" 2>/dev/null | wc -l | tr -d ' ')
  echo "  ✓ Vault       : $N notes"
else
  echo "  ✗ Vault       : not found"
fi

# LaunchAgent
if launchctl list com.agentos.startup >/dev/null 2>&1; then
  echo "  ✓ Auto-start  : enabled"
else
  echo "  ✗ Auto-start  : disabled"
fi
echo ""
