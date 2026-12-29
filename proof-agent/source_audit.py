#!/usr/bin/env python3
"""Always-runnable Lean source scan with nested-comment awareness."""
from __future__ import annotations
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PATTERNS = {
    "sorry": re.compile(r"\bsorry\b"),
    "admit": re.compile(r"\badmit\b"),
    "axiom": re.compile(r"\baxiom\b"),
    "native_decide": re.compile(r"\bnative_decide\b"),
}

def code_only(source: str) -> str:
    """Blank Lean comments and strings while preserving offsets/newlines."""
    out = list(source)
    i = 0
    depth = 0
    in_string = False
    while i < len(source):
        if depth:
            if source.startswith("/-", i):
                out[i:i+2] = "  "
                depth += 1
                i += 2
                continue
            if source.startswith("-/", i):
                out[i:i+2] = "  "
                depth -= 1
                i += 2
                continue
            if source[i] != "\n":
                out[i] = " "
            i += 1
            continue
        if in_string:
            if source[i] == "\\":
                if source[i] != "\n":
                    out[i] = " "
                if i + 1 < len(source):
                    if source[i+1] != "\n":
                        out[i+1] = " "
                    i += 2
                    continue
            if source[i] == '"':
                in_string = False
            if source[i] != "\n":
                out[i] = " "
            i += 1
            continue
        if source.startswith("--", i):
            while i < len(source) and source[i] != "\n":
                out[i] = " "
                i += 1
            continue
        if source.startswith("/-", i):
            out[i:i+2] = "  "
            depth = 1
            i += 2
            continue
        if source[i] == '"':
            out[i] = " "
            in_string = True
            i += 1
            continue
        i += 1
    return "".join(out)

def main() -> int:
    findings = []
    scanned = 0
    for path in sorted(ROOT.rglob("*.lean")):
        if ".lake" in path.parts or "build" in path.parts:
            continue
        scanned += 1
        try:
            source = path.read_text(encoding="utf-8")
        except (OSError, UnicodeError) as exc:
            findings.append({"file": str(path), "kind": "READ_ERROR", "detail": str(exc)})
            continue
        lines = code_only(source).splitlines()
        for number, line in enumerate(lines, 1):
            for kind, pattern in PATTERNS.items():
                if pattern.search(line):
                    findings.append({"file": str(path.relative_to(ROOT)),
                        "line": number, "kind": kind, "text": line.strip()[:240]})
    report = {"status": "SOURCE_SCAN_COMPLETED", "files_scanned": scanned,
        "candidate_matches": len(findings), "findings": findings,
        "limitation": "Lexical source scan: checks code outside comments/strings; it does not replace Lean elaboration or theorem-root #print axioms."}
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
