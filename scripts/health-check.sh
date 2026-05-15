#!/bin/bash
# health-check.sh — Full system validation
# Exit 0 = healthy, 1 = warnings, 2 = failures

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/config.env" 2>/dev/null || true

STRICT="${1:-}"
FAILED=0; WARNINGS=0

GREEN='\033[0;32m'; RED='\033[0;31m'
YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

pass() { echo -e "  ${GREEN}✓${NC} $1"; }
fail() { echo -e "  ${RED}✗${NC} $1"; FAILED=$((FAILED+1)); }
warn() { echo -e "  ${YELLOW}⚠${NC} $1"; WARNINGS=$((WARNINGS+1)); }

check_services() {
  echo ""; echo "── Services ───────────────────────────"
  curl -sf http://127.0.0.1:${OPENWEBUI_PORT:-8080}/api/config > /dev/null 2>&1 \
    && pass "Open WebUI (port ${OPENWEBUI_PORT:-8080})" || fail "Open WebUI"
  curl -sf http://localhost:11434/api/tags > /dev/null 2>&1 \
    && pass "Ollama" || fail "Ollama"
  curl -sf http://localhost:${SEARXNG_PORT:-8888}/ > /dev/null 2>&1 \
    && pass "SearXNG (port ${SEARXNG_PORT:-8888})" || warn "SearXNG"
  curl -sf -X POST http://localhost:${MCP_PORT:-8811}/mcp \
    -H "Content-Type: application/json" \
    -H "Accept: application/json, text/event-stream" \
    -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"healthcheck","version":"1.0"}}}' > /dev/null 2>&1 \
    && pass "MCP Server" || warn "MCP Server"
  curl -sf http://localhost:${WATCHER_PORT:-8814}/health > /dev/null 2>&1 \
    && pass "Vault Watcher" || warn "Vault Watcher"
  curl -sf http://localhost:${AGENT_PORT:-8813}/health > /dev/null 2>&1 \
    && pass "Research Agent" || warn "Research Agent"
}

check_models() {
  echo ""; echo "── Models ─────────────────────────────"
  local models
  models=$(curl -sf http://localhost:11434/api/tags \
    | python3 -c "
import sys,json
for m in json.load(sys.stdin).get('models',[]):
    print(m['name'])
" 2>/dev/null || echo "")
  echo "$models" | grep -q . && pass "LLM: $(echo "$models" | head -1)" || fail "No LLM models"
  echo "$models" | grep -qi "embed" && pass "Embedding model available" || warn "No embedding model"
}

check_vault() {
  echo ""; echo "── Vault ──────────────────────────────"
  local vault="${VAULT_PATH:-/Volumes/Elements/LifeOS}"
  if [ -d "$vault" ]; then
    local n
    n=$(find "$vault" -name "*.md" -not -path "*/.obsidian/*" 2>/dev/null | wc -l | tr -d ' ')
    pass "Mounted ($n notes)"
  else
    fail "Not found: $vault"
  fi
  if [ -d "$vault/.git" ]; then
    pass "Git initialized"
  else
    warn "No git history"
  fi
}

check_docker() {
  echo ""; echo "── Docker ─────────────────────────────"
  docker info > /dev/null 2>&1 && pass "Docker running" || fail "Docker not running"
}

print_summary() {
  echo ""; echo "────────────────────────────────────────"
  if [ "$FAILED" -eq 0 ] && [ "$WARNINGS" -eq 0 ]; then
    echo -e "${GREEN}✓ All systems healthy${NC}"
    exit 0
  elif [ "$FAILED" -eq 0 ]; then
    echo -e "${YELLOW}⚠ $WARNINGS warning(s)${NC}"
    [ "$STRICT" = "--strict" ] && exit 1 || exit 0
  else
    echo -e "${RED}✗ $FAILED failure(s), $WARNINGS warning(s)${NC}"
    exit 2
  fi
}

echo ""
echo "╔══════════════════════════════════════╗"
echo "║      SECOND BRAIN HEALTH CHECK       ║"
echo "╚══════════════════════════════════════╝"
check_docker
check_services
check_models
check_vault
print_summary
