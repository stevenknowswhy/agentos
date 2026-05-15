#!/bin/bash
# git-vault.sh — Git versioning for your Obsidian vault
# Usage: ./git-vault.sh [init|commit|diff|log|undo|status]

VAULT="${VAULT_PATH:-/Volumes/Elements/LifeOS}"
case "${1:-help}" in
  init)
    cd "$VAULT" && git init && cat > .gitignore << 'EOF'
.obsidian/workspace.json
.obsidian/cache
.trash/
*.tmp
EOF
    git add . && git commit -m "Initial vault snapshot"
    echo "✓ Vault git initialized"
    ;;
  commit)
    cd "$VAULT" && git add . && git diff --cached --quiet || \
      git commit -m "AI write $(date +%Y-%m-%dT%H:%M:%S)"
    echo "✓ Vault committed"
    ;;
  diff)
    cd "$VAULT" && git diff HEAD
    ;;
  log)
    cd "$VAULT" && git log --oneline -20
    ;;
  undo)
    cd "$VAULT" && git revert HEAD --no-edit && echo "✓ Last commit undone"
    ;;
  status)
    cd "$VAULT" && git status --short
    ;;
  *)
    echo "Usage: git-vault.sh [init|commit|diff|log|undo|status]"
    ;;
esac
