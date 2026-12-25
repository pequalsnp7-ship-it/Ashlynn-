#!/usr/bin/env python3
"""Fail CI if Lean's #print axioms output contains sorryAx or nonstandard axioms."""

from pathlib import Path
import re
import sys

if len(sys.argv) != 2:
    raise SystemExit("usage: verify_m311_kernel_axioms.py <lean-audit-log>")

log = Path(sys.argv[1]).read_text(encoding="utf-8", errors="replace")

if "sorryAx" in log or re.search(r"\\b(sorry|admit)\\b", log):
    raise SystemExit("FAIL: sorryAx/sorry/admit found in Lean audit output")

allowed = {"propext", "Classical.choice", "Quot.sound"}
reports = re.findall(r"depends on axioms:\\s*\\[([^\\]]*)\\]", log, flags=re.MULTILINE)

if not reports:
    raise SystemExit("FAIL: no '#print axioms' dependency reports were parsed")

for index, report in enumerate(reports, start=1):
    names = {item.strip() for item in report.split(",") if item.strip()}
    unexpected = names - allowed
    if unexpected:
        raise SystemExit(
            f"FAIL: report {index} contains non-allowlisted axioms: "
            + ", ".join(sorted(unexpected))
        )

print(f"PASS: parsed {len(reports)} axiom reports; only allowlisted axioms found.")
