"""Ashlynn proof-corpus MCP bridge.

Expose a user-selected local corpus to an MCP client. This does not log in to
Gemini/NotebookLM or bypass their connector/authentication policies.
"""
from __future__ import annotations
import os
from pathlib import Path
import zipfile

from mcp.server.fastmcp import FastMCP

mcp = FastMCP("Ashlynn NSIS Proof Corpus Bridge")
ROOT = Path(os.environ.get("ASHLYNN_CORPUS_ROOT", "./corpus")).expanduser().resolve()
MAX_READ = int(os.environ.get("ASHLYNN_MAX_READ_BYTES", "2000000"))
TEXT_EXTS = {".lean", ".md", ".txt", ".json", ".py", ".ts", ".tsx", ".js", ".yaml", ".yml", ".toml", ".csv", ".log", ".rst"}

def safe_path(relative: str) -> Path:
    candidate = (ROOT / relative).resolve()
    if candidate != ROOT and ROOT not in candidate.parents:
        raise ValueError("Path traversal rejected: path must remain inside configured corpus root")
    return candidate

def extract_text(path: Path) -> str:
    if path.suffix.lower() in TEXT_EXTS:
        data = path.read_bytes()
        if len(data) > MAX_READ:
            raise ValueError(f"File exceeds configured read limit ({MAX_READ} bytes)")
        return data.decode("utf-8", errors="replace")
    if path.suffix.lower() == ".pdf":
        try:
            from pypdf import PdfReader
        except ImportError:
            raise RuntimeError("PDF support optional dependency missing; install pypdf")
        reader = PdfReader(str(path))
        return "\n".join(page.extract_text() or "" for page in reader.pages)
    if path.suffix.lower() == ".docx":
        try:
            from docx import Document
        except ImportError:
            raise RuntimeError("DOCX support optional dependency missing; install python-docx")
        doc = Document(str(path))
        return "\n".join(p.text for p in doc.paragraphs)
    raise ValueError(f"Unsupported text-extraction type: {path.suffix}")

@mcp.tool()
def corpus_status() -> str:
    """Report configured corpus root and whether it exists."""
    return f"root={ROOT}\nexists={ROOT.exists()}\nis_dir={ROOT.is_dir()}"

@mcp.tool()
def list_corpus(relative_dir: str = ".", limit: int = 500) -> list[str]:
    """List relative file paths beneath the corpus root; limit is capped at 2000."""
    base = safe_path(relative_dir)
    if not base.is_dir():
        raise ValueError("Requested directory does not exist")
    limit = max(1, min(int(limit), 2000))
    out = []
    for p in sorted(base.rglob("*")):
        if p.is_file():
            out.append(p.relative_to(ROOT).as_posix())
            if len(out) >= limit:
                break
    return out

@mcp.tool()
def read_corpus_file(relative_path: str) -> str:
    """Read supported text/PDF/DOCX content from inside corpus root."""
    p = safe_path(relative_path)
    if not p.is_file():
        raise FileNotFoundError(relative_path)
    return extract_text(p)

@mcp.tool()
def search_corpus(query: str, limit: int = 20) -> list[dict[str, str]]:
    """Case-insensitive literal search across supported text files; returns snippets."""
    terms = query.strip().lower()
    if not terms:
        raise ValueError("Query must not be empty")
    limit = max(1, min(int(limit), 100))
    hits = []
    for p in ROOT.rglob("*") if ROOT.exists() else []:
        if not p.is_file() or p.suffix.lower() not in TEXT_EXTS:
            continue
        try:
            text = extract_text(p)
        except (OSError, UnicodeError, ValueError):
            continue
        for i, line in enumerate(text.splitlines(), 1):
            if terms in line.lower():
                hits.append({"path": p.relative_to(ROOT).as_posix(), "line": str(i), "snippet": line[:500]})
                if len(hits) >= limit:
                    return hits
    return hits

@mcp.tool()
def list_zip_members(relative_path: str, limit: int = 500) -> list[str]:
    """List members of a ZIP located inside corpus root; never extracts files."""
    p = safe_path(relative_path)
    if not p.is_file() or p.suffix.lower() != ".zip":
        raise ValueError("Expected an existing ZIP file")
    limit = max(1, min(int(limit), 2000))
    with zipfile.ZipFile(p) as z:
        return [n for n in z.namelist() if not n.startswith("/") and ".." not in Path(n).parts][:limit]

if __name__ == "__main__":
    # MCP SDK selects transport via environment/config. Default stdio is safe for
    # desktop clients. Configure Streamable HTTP only behind authenticated ingress.
    mcp.run()
