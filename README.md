# AgentOS

Local AI stack manager — Open WebUI + Ollama + SearXNG.

Manage your local AI infrastructure with one command.

## Quick start

```bash
git clone https://github.com/stevenknowswhy/agentos.git ~/.agentos

# Start everything
~/.agentos/start.sh

# Check status
~/.agentos/status.sh

# Stop everything
~/.agentos/stop.sh
```

Or from anywhere:
```bash
agentos-start
agentos-stop
agentos-status
```

## Architecture

```
┌──────────────────────────────────────────┐
│  Native macOS apps                       │
│  ┌──────────────┐  ┌──────────────────┐  │
│  │  Open WebUI  │◄─►│  Ollama (11434) │  │
│  │  (port 8080) │  └──────────────────┘  │
│  └──────┬───────┘                        │
│         │ web search                     │
│         ▼                                │
│  ┌──────────────┐  (Docker container)    │
│  │  SearXNG     │  port 8888             │
│  └──────────────┘                        │
└──────────────────────────────────────────┘
```

## Configuration

All settings in [`config.env`](config.env):
- Customize env vars
- They override the app's built-in config
- Survives app updates

## Updating safely

```bash
# Open WebUI
agentos-stop          # stop
# update the app
agentos-start         # re-syncs everything

# SearXNG
cd ~/.agentos && docker compose pull && docker compose up -d
```

## Files

| Path | Purpose |
|---|---|
| [`start.sh`](start.sh) | Starts Docker → SearXNG → Open WebUI |
| [`stop.sh`](stop.sh) | Gracefully stops all services |
| [`status.sh`](status.sh) | Status check |
| [`config.env`](config.env) | All custom env vars |
| [`searxng/settings.yml`](searxng/settings.yml) | SearXNG configuration |
| [`docker-compose.yml`](docker-compose.yml) | SearXNG Docker setup |
