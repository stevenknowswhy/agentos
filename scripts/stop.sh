#!/bin/bash
# stop.sh — Stop all services

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

echo "🛑 Second Brain stopping..."

# Docker services
(cd "$ROOT_DIR" && docker compose down) 2>/dev/null || true
echo "  ✓ Docker services stopped"

# Open WebUI
pkill -f "open-webui serve" 2>/dev/null || true
pkill -f "Open WebUI" 2>/dev/null || true
echo "  ✓ Open WebUI stopped"

echo "✅ Stopped"
