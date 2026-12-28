#!/usr/bin/env bash
set -euo pipefail

AUDIT_FILE="${1:-Audit_M311_Certificate.lean}"
LOG_FILE="$(mktemp)"
trap 'rm -f "$LOG_FILE"' EXIT

if [[ ! -f "$AUDIT_FILE" ]]; then
  echo "FAIL: audit file not found: $AUDIT_FILE" >&2
  exit 1
fi

# Static source scan is diagnostic only. Kernel dependency output below is authoritative.
SOURCE_FILES=(
  M311_SAT_3Var_Canonical_Bridge.lean
  M311_SAT_Resolution_Certificate.lean
  M311_SAT_NSIS_Execution_Invariants.lean
  M311_SAT_NSIS_Population_Invariant.lean
  M311_SAT_IHO_Cayley.lean
  M311_Master_Proof_Certificate_v8.lean
  M311_Master_Rotor_IHO_Contract.lean
  MacroSnapConverges_Contract-v2.lean
  Bounded2SAT_ThresholdCrossing_Contract.lean
)
PRESENT_FILES=()
for file in "${SOURCE_FILES[@]}"; do
  [[ -f "$file" ]] && PRESENT_FILES+=("$file")
done

if (("${#PRESENT_FILES[@]}" > 0)); then
  echo "Static declaration scan (review findings; not a substitute for kernel audit):"
  grep -En '^[[:space:]]*(axiom|opaque|constant)\b|\b(sorry|admit)\b' "${PRESENT_FILES[@]}" || true
fi

if ! lake env lean "$AUDIT_FILE" 2>&1 | tee "$LOG_FILE"; then
  echo "FAIL: Lean scratch audit did not compile" >&2
  exit 1
fi

if grep -Eq 'sorryAx' "$LOG_FILE"; then
  echo "FAIL: sorryAx detected in theorem dependency closure" >&2
  exit 1
fi

python3 - "$LOG_FILE" <<'PY'
import re
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    log = stream.read()

allowed = {"propext", "Classical.choice", "Quot.sound", "Lean.ofReduceBool"}
reports = re.findall(r"depends on axioms:\s*\[([^\]]*)\]", log)

if not reports:
    print("FAIL: no '#print axioms' reports found", file=sys.stderr)
    sys.exit(1)

unexpected = set()
for report in reports:
    for item in report.split(","):
        axiom = item.strip()
        if axiom and axiom not in allowed:
            unexpected.add(axiom)

if unexpected:
    print("FAIL: unreviewed axioms in theorem dependency closure:", file=sys.stderr)
    for axiom in sorted(unexpected):
        print(f"  {axiom}", file=sys.stderr)
    sys.exit(1)

print(f"PASS: {len(reports)} theorem axiom closures checked; only allowlisted axioms found.")
PY
