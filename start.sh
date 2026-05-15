#!/bin/bash
# AgentOS startup script
# Starts: Docker Desktop, SearXNG, Open WebUI
# All in the right order with readiness checks.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SEARXNG_DIR="$HOME/searxng-setup"

# Load our custom env vars
export $(grep -v '^\s*#' "$SCRIPT_DIR/config.env" | xargs)

echo "🚀 AgentOS starting..."

# ── 1. Ensure Docker Desktop is running ──
if ! docker info >/dev/null 2>&1; then
    echo "  Starting Docker Desktop..."
    open -a Docker
    echo "  Waiting for Docker..."
    for i in $(seq 1 30); do
        if docker info >/dev/null 2>&1; then
            echo "  Docker ready"
            break
        fi
        sleep 2
    done
    if ! docker info >/dev/null 2>&1; then
        echo "  ERROR: Docker failed to start in time"
        exit 1
    fi
else
    echo "  ✓ Docker running"
fi

# ── 2. Start SearXNG ──
if [ -f "$SEARXNG_DIR/docker-compose.yml" ]; then
    SEARXNG_RUNNING=$(docker ps --filter name=searxng --format "{{.Names}}" 2>/dev/null)
    if [ "$SEARXNG_RUNNING" != "searxng" ]; then
        echo "  Starting SearXNG..."
        (cd "$SEARXNG_DIR" && docker compose up -d)
        echo "  Waiting for SearXNG..."
        for i in $(seq 1 15); do
            if curl -s "http://localhost:8888/" >/dev/null 2>&1; then
                echo "  ✓ SearXNG ready on http://localhost:8888"
                break
            fi
            sleep 2
        done
    else
        echo "  ✓ SearXNG running"
    fi
else
    echo "  ⚠ SearXNG setup not found at $SEARXNG_DIR (skipping)"
fi

# ── 3. Apply env vars to config.json as safety net ──
# This ensures the desktop app picks up settings even if it was updated
CONFIG_FILE="$HOME/Library/Application Support/open-webui/config.json"
if [ -f "$CONFIG_FILE" ]; then
    echo "  Syncing env vars to config.json..."
    python3 -c "
import json, os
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
print('    config.json synced')
" 2>&1
fi

# ── 4. Launch Open WebUI ──
OPEN_WEBUI_RUNNING=$(pgrep -f "open-webui serve" 2>/dev/null || true)
if [ -z "$OPEN_WEBUI_RUNNING" ]; then
    echo "  Launching Open WebUI..."
    open -a "Open WebUI"
    echo "  ✓ Open WebUI launched"
else
    echo "  ✓ Open WebUI already running"
fi

echo ""
echo "✅ AgentOS is running"
echo "   Open WebUI : http://127.0.0.1:8080"
echo "   SearXNG    : http://localhost:8888"
echo "   Ollama     : http://localhost:11434"
echo ""
echo "To stop: ~/.agentos/stop.sh"
