#!/bin/bash
# AgentOS shutdown script
# Gracefully stops: Open WebUI, SearXNG (leaves Docker running)

set -euo pipefail

SEARXNG_DIR="$HOME/searxng-setup"

echo "🛑 AgentOS stopping..."

# ── 1. Stop Open WebUI ──
OW_OPEN=$(pgrep -f "Open WebUI" 2>/dev/null || true)
OW_SERVE=$(pgrep -f "open-webui serve" 2>/dev/null || true)
if [ -n "$OW_SERVE" ] || [ -n "$OW_OPEN" ]; then
    echo "  Stopping Open WebUI..."
    pkill -f "open-webui serve" 2>/dev/null || true
    pkill -f "Open WebUI" 2>/dev/null || true
    sleep 2
    if pgrep -f "open-webui" >/dev/null 2>&1; then
        pkill -9 -f "open-webui" 2>/dev/null || true
    fi
    echo "  ✓ Open WebUI stopped"
else
    echo "  - Open WebUI not running"
fi

# ── 2. Stop SearXNG ──
if [ -f "$SEARXNG_DIR/docker-compose.yml" ]; then
    SEARXNG_RUNNING=$(docker ps --filter name=searxng --format "{{.Names}}" 2>/dev/null)
    if [ "$SEARXNG_RUNNING" = "searxng" ]; then
        echo "  Stopping SearXNG..."
        (cd "$SEARXNG_DIR" && docker compose down)
        echo "  ✓ SearXNG stopped"
    else
        echo "  - SearXNG not running"
    fi
fi

echo "✅ AgentOS stopped"
