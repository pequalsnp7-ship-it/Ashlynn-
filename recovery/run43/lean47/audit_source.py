#!/usr/bin/env python3
"""Comment-aware source scan for forbidden Lean escape hatches."""
from pathlib import Path
import re
import sys


def strip_lean_comments(source: str) -> str:
    out = []
    i = 0
    depth = 0
    in_string = False
    while i < len(source):
        if depth:
            if source.startswith("/-", i):
                depth += 1
                out.extend("  ")
                i += 2
            elif source.startswith("-/", i):
                depth -= 1
                out.extend("  ")
                i += 2
            else:
                out.append("\n" if source[i] == "\n" else " ")
                i += 1
            continue
        if in_string:
            out.append(source[i])
            if source[i] == "\\" and i + 1 < len(source):
                i += 1
                out.append(source[i])
            elif source[i] == '"':
                in_string = False
            i += 1
            continue
        if source.startswith("--", i):
            while i < len(source) and source[i] != "\n":
                out.append(" ")
                i += 1
            continue
        if source.startswith("/-", i):
            depth = 1
            out.extend("  ")
            i += 2
            continue
        ch = source[i]
        out.append(ch)
        if ch == '"':
            in_string = True
        i += 1
    return "".join(out)


def main() -> int:
    files = sorted(Path("src").glob("*.lean"))
    if not files:
        print("ERROR: no Lean source files found under src/")
        Path("run43-source-audit-status.txt").write_text("status: FAILED\nreason: no Lean sources\n")
        return 2
    forbidden = re.compile(r"\b(sorry|admit|axiom|unsafe)\b")
    failures = []
    for path in files:
        code = strip_lean_comments(path.read_text(encoding="utf-8"))
        for match in forbidden.finditer(code):
            line = code.count("\n", 0, match.start()) + 1
            failures.append(f"{path}:{line}: forbidden token {match.group(1)}")
    print(f"lean_files_scanned: {len(files)}")
    if failures:
        print("\n".join(failures))
        print("source_audit: FAIL")
        Path("run43-source-audit-status.txt").write_text("status: FAILED\n")
        return 1
    print("source_audit: PASS (no active sorry/admit/axiom/unsafe tokens)")
    Path("run43-source-audit-status.txt").write_text("status: COMPLETED\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
