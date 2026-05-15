import os
import threading
import logging
from pathlib import Path
from fastapi import FastAPI, Query
from pydantic import BaseModel

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger("watcher")

VAULT_PATH = Path(os.environ.get("VAULT_PATH", "/vault"))

app = FastAPI(title="Vault Watcher")

index: list[str] = []
watch_active = False
_watch_thread: threading.Thread | None = None


def scan_vault() -> list[str]:
    if not VAULT_PATH.is_dir():
        logger.warning("VAULT_PATH %s does not exist", VAULT_PATH)
        return []
    files = sorted(f.relative_to(VAULT_PATH).as_posix()
                   for f in VAULT_PATH.rglob("*.md") if f.is_file())
    logger.info("Indexed %d files from %s", len(files), VAULT_PATH)
    return files


def search_index(q: str, files: list[str], top_k: int = 10) -> list[str]:
    ql = q.lower()
    scored: list[tuple[int, str]] = []
    for rel_path in files:
        full_path = VAULT_PATH / rel_path
        if ql in rel_path.lower():
            scored.append((0, rel_path))
            continue
        try:
            head = full_path.read_text("utf-8", errors="replace")[:2048].lower()
        except Exception:
            continue
        if ql in head:
            scored.append((1, rel_path))
    scored.sort(key=lambda x: x[0])
    return [p for _, p in scored[:top_k]]


def watcher_loop():
    import watchfiles
    logger.info("Watch started on %s", VAULT_PATH)
    for changes in watchfiles.watch(str(VAULT_PATH), recursive=True):
        global index
        index = scan_vault()
        logger.info("Re-indexed due to %d change(s)", len(changes))


@app.on_event("startup")
def startup():
    global index
    index = scan_vault()


@app.get("/health")
def health():
    return {"status": "ok", "files_indexed": len(index)}


@app.get("/search")
def search(q: str = Query(..., min_length=1)):
    return {"results": search_index(q, index)}


@app.post("/reindex")
def reindex():
    global index
    index = scan_vault()
    return {"indexed": len(index)}


@app.post("/watch")
def start_watch():
    global watch_active, _watch_thread
    if watch_active:
        return {"status": "already watching"}
    watch_active = True
    _watch_thread = threading.Thread(target=watcher_loop, daemon=True)
    _watch_thread.start()
    return {"status": "watching", "path": str(VAULT_PATH)}
