#!/usr/bin/env python3
"""Strictly parse Lean #print axioms output and enforce an axiom allowlist."""

from pathlib import Path
import re
import sys

ALLOWED_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}
# One #print axioms result per line in Lean 4.19 output.
REPORT_RE = re.compile(
    r"^\\s*(.*?)\\s*depends on axioms:\\s*\\[([^\\]\\r\\n]*)\\]\\s*$",
    re.MULTILINE,
)


def parse_reports(log: str) -> list[tuple[str, set[str]]]:
    """Return (declaration, dependency-set) pairs; reject malformed report lines."""
    reports: list[tuple[str, set[str]]] = []
    for line in log.splitlines():
        if "depends on axioms:" not in line:
            continue
        match = REPORT_RE.fullmatch(line)
        if match is None:
            raise ValueError(f"Malformed Lean axiom report: {line!r}")
        declaration, raw_names = match.groups()
        names = {part.strip() for part in raw_names.split(",") if part.strip()}
        reports.append((declaration.strip(), names))
    return reports


def verify(log: str, expected_reports: int | None = None) -> None:
    if "sorryAx" in log:
        raise ValueError("sorryAx found in Lean axiom output")

    reports = parse_reports(log)
    if not reports:
        raise ValueError("No Lean '#print axioms' reports were parsed")
    if expected_reports is not None and len(reports) != expected_reports:
        raise ValueError(
            f"Expected {expected_reports} axiom reports, parsed {len(reports)}"
        )

    failures = []
    for declaration, names in reports:
        unexpected = names - ALLOWED_AXIOMS
        if unexpected:
            failures.append(
                f"{declaration or '<unnamed declaration>'}: "
                + ", ".join(sorted(unexpected))
            )
    if failures:
        raise ValueError("Non-allowlisted axioms detected:\\n" + "\\n".join(failures))


def main() -> int:
    if len(sys.argv) not in (2, 3):
        print(
            "usage: verify_m311_kernel_axioms.py <lean-audit-log> [expected-report-count]",
            file=sys.stderr,
        )
        return 2

    log = Path(sys.argv[1]).read_text(encoding="utf-8", errors="replace")
    expected = int(sys.argv[2]) if len(sys.argv) == 3 else None
    try:
        verify(log, expected)
    except (ValueError, OSError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1

    count = len(parse_reports(log))
    print(
        f"PASS: parsed {count} Lean axiom reports; "
        "only propext, Classical.choice, and Quot.sound are allowed."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
