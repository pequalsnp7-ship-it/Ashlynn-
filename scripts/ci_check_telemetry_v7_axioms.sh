#!/usr/bin/env bash
set -euo pipefail

LOG_FILE="$(mktemp)"
trap 'rm -f "$LOG_FILE"' EXIT

if ! lake env lean Telemetry/V7/AxiomAudit.lean 2>&1 | tee "$LOG_FILE"; then
  echo "FAIL: V7 Lean axiom audit did not compile" >&2
  exit 1
fi

if grep -Eq 'sorryAx' "$LOG_FILE"; then
  echo "FAIL: sorryAx detected in V7 theorem dependency closure" >&2
  exit 1
fi

python3 - "$LOG_FILE" <<'PY'
import re
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    log = stream.read()

allowed = {"propext", "Classical.choice", "Quot.sound", "Lean.ofReduceBool"}

# Lean emits both axiom-dependent and axiom-free #print axioms reports.
report_pattern = re.compile(
    r"depends on axioms:\s*\[([^\]]*)\]"
    r"|does not depend on any axioms"
)
matches = list(report_pattern.finditer(log))
if len(matches) != 17:
    print(
        f"FAIL: expected 17 V7 theorem axiom reports "
        f"(including axiom-free reports), found {len(matches)}",
        file=sys.stderr,
    )
    sys.exit(1)

unexpected = set()
for match in matches:
    report = match.group(1)
    if report is None:
        continue
    for item in report.split(","):
        axiom = item.strip()
        if axiom and axiom not in allowed:
            unexpected.add(axiom)

if unexpected:
    print("FAIL: unreviewed axioms in V7 theorem dependency closure:", file=sys.stderr)
    for axiom in sorted(unexpected):
        print(f"  {axiom}", file=sys.stderr)
    sys.exit(1)

print(
    f"PASS: all {len(matches)} V7 theorem axiom reports checked "
    "(including axiom-free theorem); only allowlisted axioms found."
)
PY
