#!/bin/bash
# start.sh — Start all services

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/config.env"

echo "🚀 Second Brain starting..."

# Docker
if ! docker info >/dev/null 2>&1; then
  open -a Docker
  echo "  Waiting for Docker..."
  for i in $(seq 1 30); do docker info >/dev/null 2>&1 && break; sleep 2; done
fi
echo "  ✓ Docker"

# Docker services
(cd "$ROOT_DIR" && docker compose up -d 2>&1) || true
echo "  ✓ Docker services (searxng, MCP, watcher, version-watcher)"

# Sync config.json
CONFIG_FILE="$HOME/Library/Application Support/open-webui/config.json"
if [ -f "$CONFIG_FILE" ]; then
  python3 -c "
import json
with open('$CONFIG_FILE') as f: cfg = json.load(f)
cfg.setdefault('envVars', {}).update({
    'OLLAMA_BASE_URL': '$OLLAMA_BASE_URL',
    'SEARXNG_QUERY_URL': '$SEARXNG_QUERY_URL',
    'WEB_SEARCH_ENGINE': '$WEB_SEARCH_ENGINE',
    'ENABLE_WEB_SEARCH': '$ENABLE_WEB_SEARCH',
})
import json as _json
cfg['envVars']['TOOL_SERVER_CONNECTIONS'] = _json.dumps([{'url': 'http://localhost:8811/mcp', 'type': 'mcp', 'path': '/'}])
if cfg.get('llamaCpp', {}).get('enabled', False): cfg['llamaCpp']['enabled'] = False
with open('$CONFIG_FILE', 'w') as f: json.dump(cfg, f, indent=2)
"
  echo "  ✓ Config synced"
fi

# Open WebUI
if ! pgrep -f "open-webui serve" >/dev/null 2>&1; then
  open -a "Open WebUI"
  echo "  ✓ Open WebUI launched"
else
  echo "  ✓ Open WebUI already running"
fi

echo ""
"$SCRIPT_DIR/status.sh"
