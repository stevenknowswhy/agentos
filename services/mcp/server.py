"""
MCP Vault Server — Proper MCP Streamable HTTP implementation
Provides tools: read_note, write_note, search_vault, list_notes
"""

import os, glob
from mcp.server.fastmcp import FastMCP

VAULT_PATH = os.environ.get("VAULT_PATH", "/vault")
mcp = FastMCP("Second Brain Vault", port=8811, host="0.0.0.0")

def resolve(subpath: str) -> str:
    full = os.path.normpath(os.path.join(VAULT_PATH, subpath))
    if not full.startswith(os.path.normpath(VAULT_PATH)):
        raise ValueError("Path traversal detected")
    return full

@mcp.tool()
def read_note(path: str) -> str:
    """Read the content of a note from the vault."""
    full = resolve(path)
    if not os.path.isfile(full):
        return f"Note not found: {path}"
    with open(full) as f:
        return f.read()

@mcp.tool()
def write_note(path: str, content: str, title: str = "") -> str:
    """Write content to a note in the vault."""
    full = resolve(path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    text = content
    if title and not content.startswith("---"):
        text = f"---\ntitle: {title}\n---\n\n{content}"
    with open(full, "w") as f:
        f.write(text)
    return f"Written to {path}"

@mcp.tool()
def search_vault(query: str, folder: str = "") -> list[str]:
    """Search vault notes by filename or content. Returns up to 20 matching paths."""
    q = query.lower()
    search_path = resolve(folder) if folder else VAULT_PATH
    results = []
    for f in sorted(glob.glob(os.path.join(search_path, "**/*.md"), recursive=True)):
        rel = os.path.relpath(f, VAULT_PATH)
        if q in rel.lower():
            results.append(rel)
            if len(results) >= 20: break
            continue
        try:
            with open(f, encoding="utf-8", errors="ignore") as fh:
                if q in fh.read().lower():
                    results.append(rel)
                    if len(results) >= 20: break
        except: pass
    return results if results else ["No results"]

@mcp.tool()
def list_notes(folder: str = "", pattern: str = "*.md") -> list[str]:
    """List notes in a vault folder."""
    search_path = resolve(folder) if folder else VAULT_PATH
    if not os.path.isdir(search_path):
        return ["Folder not found"]
    files = sorted(glob.glob(os.path.join(search_path, "**", pattern), recursive=True))
    return [os.path.relpath(f, VAULT_PATH) for f in files[:50]] or ["No files found"]

if __name__ == "__main__":
    mcp.run(transport="streamable-http")
