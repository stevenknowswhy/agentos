#!/bin/bash
# Check status of all AgentOS services

echo "📊 AgentOS Status"
echo ""

# Open WebUI
OW_SERVE=$(pgrep -f "open-webui serve" 2>/dev/null || true)
if [ -n "$OW_SERVE" ]; then
    OW_PORT=$(ps -o args= -p "$(echo "$OW_SERVE" | head -1)" 2>/dev/null | awk '{for(i=1;i<=NF;i++){if($i=="--port") print $(i+1)}}' || echo "?")
    echo "  ✓ Open WebUI  : http://127.0.0.1:${OW_PORT:-?}"
else
    echo "  ✗ Open WebUI  : not running"
fi

# Ollama
if curl -s "http://localhost:11434/api/tags" >/dev/null 2>&1; then
    echo "  ✓ Ollama      : http://localhost:11434"
    curl -s "http://localhost:11434/api/tags" | python3 -c "import sys,json; ms=json.load(sys.stdin).get('models',[]); [print(f'    - {m[\"name\"]}') for m in ms]" 2>/dev/null || true
else
    echo "  ✗ Ollama      : not running"
fi

# SearXNG
if curl -s "http://localhost:8888/" >/dev/null 2>&1; then
    echo "  ✓ SearXNG     : http://localhost:8888"
else
    echo "  ✗ SearXNG     : not running"
fi

# Docker
if docker info >/dev/null 2>&1; then
    echo "  ✓ Docker      : running"
else
    echo "  ✗ Docker      : not running"
fi

# LaunchAgent
if launchctl list com.agentos.startup >/dev/null 2>&1; then
    echo "  ✓ Auto-start  : enabled"
else
    echo "  ✗ Auto-start  : disabled"
fi
