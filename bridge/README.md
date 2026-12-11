# Ashlynn NSIS Proof Corpus MCP Bridge

A local MCP server that exposes a **user-selected folder** as safe read/search/list tools for an MCP-compatible client. It is a corpus access bridge—not an autonomous proof agent, not a Gemini login, and not a NotebookLM connector. It does not bypass Google authentication or product policies.

## Setup

Python 3.10+ recommended.

```bash
cd bridge
python -m venv .venv
# Linux/macOS:
. .venv/bin/activate
# Windows PowerShell:
# .venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Choose the directory that contains materials you want to expose. Keep private credentials, wallet files, API keys, and unrelated personal files outside it.

Linux/macOS:
```bash
export ASHLYNN_CORPUS_ROOT="$HOME/AshlynnProofCorpus"
python server.py
```

Windows PowerShell:
```powershell
$env:ASHLYNN_CORPUS_ROOT="$HOME\AshlynnProofCorpus"
python server.py
```

Default MCP transport is **stdio**, suitable for a local MCP client. Configure that client to launch the command `python /absolute/path/to/bridge/server.py` with working directory `bridge` and environment variable `ASHLYNN_CORPUS_ROOT` set to your selected corpus. Exact configuration syntax differs by client.

## Tools exposed

- `corpus_status`: root and availability.
- `list_corpus`: recursively list relative files (bounded result count).
- `read_corpus_file`: read supported source/text, PDF (pypdf), and DOCX content.
- `search_corpus`: literal case-insensitive line search across source/text formats with snippets.
- `list_zip_members`: inspect ZIP member names without extracting.

Supported text extensions include Lean, Markdown, text, JSON, Python, JS/TS, YAML, TOML, CSV, and logs. Reads are size-limited by `ASHLYNN_MAX_READ_BYTES` (default 2 MB). ZIPs are listed but not unpacked or executed.

## Security notes

- Every requested path is resolved and checked to remain inside the configured corpus root.
- No write, delete, shell, arbitrary URL fetch, or code execution tools are exposed.
- Use a dedicated corpus folder; least privilege matters.
- Do not expose an unauthenticated HTTP endpoint to the internet. This implementation defaults to stdio; remote transport should be added only with authenticated TLS ingress and explicit access controls.
- MCP client connection and Google/Gemini/NotebookLM access must be authorized and configured separately by the user.

## Validation

```bash
python -m py_compile server.py
```

This confirms Python syntax only; it is not an end-to-end MCP-client handshake.