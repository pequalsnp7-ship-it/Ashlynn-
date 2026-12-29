#!/usr/bin/env python3
"""Always-runnable source scan; candidate matches require human/Lean review."""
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

def main() -> int:
    findings = []
    scanned = 0
    for path in sorted(ROOT.rglob("*.lean")):
        if ".lake" in path.parts or "build" in path.parts:
            continue
        scanned += 1
        try:
            lines = path.read_text(encoding="utf-8").splitlines()
        except (OSError, UnicodeError) as exc:
            findings.append({"file": str(path), "kind": "READ_ERROR", "detail": str(exc)})
            continue
        for number, line in enumerate(lines, 1):
            for kind, pattern in PATTERNS.items():
                if pattern.search(line):
                    findings.append({"file": str(path.relative_to(ROOT)),
                        "line": number, "kind": kind, "text": line.strip()[:240]})
    report = {"status": "SOURCE_SCAN_COMPLETED", "files_scanned": scanned,
        "candidate_matches": len(findings), "findings": findings,
        "limitation": "Text scan only: matches may be comments; it does not replace Lean elaboration or theorem-root #print axioms."}
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
