import json
import os
import threading
import time
from datetime import datetime, timezone

import requests
import uvicorn
from fastapi import FastAPI

VERSIONS_DIR = "/versions"
CURRENT_FILE = os.path.join(VERSIONS_DIR, "current.txt")
PENDING_FILE = os.path.join(VERSIONS_DIR, "pending_update.json")
CHECK_INTERVAL_HOURS = int(os.environ.get("CHECK_INTERVAL_HOURS", "6"))
GITHUB_API_URL = "https://api.github.com/repos/open-webui/open-webui/releases/latest"
POLL_INTERVAL_SECONDS = CHECK_INTERVAL_HOURS * 3600

app = FastAPI(docs_url=None, redoc_url=None)

current_version = "unknown"
pending_version = None


def read_current_version():
    try:
        with open(CURRENT_FILE) as f:
            return f.read().strip()
    except FileNotFoundError:
        return "unknown"


def write_pending_update(latest, current):
    payload = {
        "latest_version": latest,
        "current_version": current,
        "checked_at": datetime.now(timezone.utc).isoformat(),
    }
    with open(PENDING_FILE, "w") as f:
        json.dump(payload, f, indent=2)


def remove_pending_update():
    try:
        os.remove(PENDING_FILE)
    except FileNotFoundError:
        pass


def parse_version(tag):
    return tag.lstrip("v").split(".")


def is_newer(tag_a, tag_b):
    a_parts = parse_version(tag_a)
    b_parts = parse_version(tag_b)
    for a, b in zip(a_parts, b_parts):
        try:
            if int(a) > int(b):
                return True
            if int(a) < int(b):
                return False
        except ValueError:
            return tag_a > tag_b
    return len(a_parts) > len(b_parts)


def check_for_update():
    global current_version, pending_version
    current_version = read_current_version()
    try:
        resp = requests.get(GITHUB_API_URL, timeout=30)
        resp.raise_for_status()
        latest_tag = resp.json()["tag_name"]
        if is_newer(latest_tag, current_version):
            write_pending_update(latest_tag, current_version)
            pending_version = latest_tag
        else:
            remove_pending_update()
            pending_version = None
    except Exception:
        remove_pending_update()
        pending_version = None


@app.get("/health")
def health():
    return {"status": "ok", "current": current_version, "pending": pending_version}


def polling_loop():
    while True:
        check_for_update()
        time.sleep(POLL_INTERVAL_SECONDS)


if __name__ == "__main__":
    check_for_update()
    t = threading.Thread(target=polling_loop, daemon=True)
    t.start()
    uvicorn.run(app, host="0.0.0.0", port=8815, log_level="info")
