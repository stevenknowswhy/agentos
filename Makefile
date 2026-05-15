# Second Brain - Command Reference
.PHONY: start stop status health snapshot update rollback vault-init vault-commit vault-diff vault-undo

start:
	@bash scripts/start.sh

stop:
	@bash scripts/stop.sh

status:
	@bash scripts/status.sh

health:
	@bash scripts/health-check.sh

snapshot:
	@bash scripts/snapshot.sh manual

update:
	@bash scripts/update.sh $(if $(v),$(v),latest)

rollback:
	@bash scripts/rollback.sh --list
	@echo "Run: make rollback-to SNAP=snapshot-name"

rollback-to:
	@bash scripts/rollback.sh $(SNAP)

vault-init:
	@bash scripts/git-vault.sh init

vault-commit:
	@bash scripts/git-vault.sh commit

vault-diff:
	@bash scripts/git-vault.sh diff

vault-undo:
	@bash scripts/git-vault.sh undo

watcher-search:
	@curl -s "http://localhost:8814/search?q=$(q)" | python3 -m json.tool

mcp-search:
	@curl -s -X POST http://localhost:8811/call/tool \
		-H "Content-Type: application/json" \
		-d '{"name":"search_vault","arguments":{"query":"$(q)"}}' | python3 -m json.tool
