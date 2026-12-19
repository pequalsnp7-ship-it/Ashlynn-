#!/usr/bin/env python3
"""Run the additive M-311 recovery checks without changing the frozen certificate."""
from __future__ import annotations
import argparse
import concurrent.futures
import datetime as dt
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "proof-agent" / "run43-team-report.json"
ALLOWED = {"propext", "Classical.choice", "Quot.sound"}
PROOF_PATH_MODULES = [
    "M311_Population_Spectral_SEB.lean",
    "M311_Coupled_Population_Dynamics.lean",
    "M311_Potential_Bounded_Progress.lean",
    "M311_Polynomial_Potential_Bound.lean",
    "M311_SAT_Scalable_Register.lean",
    "M311_Input_Derived_Population_Capacity.lean",
    "M311_Boolean_Problem_Encoding.lean",
    "M311_IHO_Frequency_Plucker_Exact.lean",
    "M311_Unified_State_Commuting_Bridge.lean",
    "M311_SAT_UNSAT_Certificate.lean",
    "M311_SAT_Register_Bridge.lean",
    "M311_NSIS_Composed_Progress_Kernel.lean",
    "M311_Deterministic_Innovation.lean",
    "M311_Lossless_Assignment_Grassmannian.lean",
    "Ashlynn_NSIS_M311_Complexity_Bounds.lean",
]


def source_lane():
    required = [
        "M311.lean", "lakefile.lean", "lean-toolchain",
        "M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean",
        "M311_Plucker_Klein.lean",
    ]
    missing_required = [p for p in required if not (ROOT / p).is_file()]
    if missing_required:
        return {"lane": "source_custodian", "status": "FAIL",
                "missing_required_files": missing_required}
    data = {p: (ROOT / p).read_text(encoding="utf-8") for p in required}
    missing_recovery = [p for p in PROOF_PATH_MODULES if not (ROOT / p).is_file()]
    checks = {
        "pinned_lean_4_19": "leanprover/lean4:v4.19.0" in data["lean-toolchain"],
        "existing_certificate_entrypoint_present": "import M311_Bitcoin_Entry11_Frequency_IHO_SEB" in data["M311.lean"],
        "existing_plucker_module_present": "import M311_Plucker_Klein" in data["M311.lean"],
        "plucker_klein_scaling_theorem": "theorem klein_relation_scale" in data["M311_Plucker_Klein.lean"],
        "channel37_hysteresis_definition": "def nextMode" in data["M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean"],
    }
    hashes = {p: hashlib.sha256(v.encode()).hexdigest() for p, v in data.items()}
    status = "FAIL" if not all(checks.values()) else ("BLOCKED" if missing_recovery else "PASS")
    return {"lane": "source_custodian", "status": status, "checks": checks,
            "sha256": hashes, "missing_recovery_modules": missing_recovery}


def proof_scope_lane():
    required = ["M311_Recovery.lean", "M311_Recovery_Axiom_Audit.lean"] + PROOF_PATH_MODULES
    missing = [p for p in required if not (ROOT / p).is_file()]
    if missing:
        return {"lane": "proof_scope", "status": "BLOCKED",
                "missing_recovery_files": missing}
    aggregate = (ROOT / "M311_Recovery.lean").read_text(encoding="utf-8")
    audit = (ROOT / "M311_Recovery_Axiom_Audit.lean").read_text(encoding="utf-8")
    expected_imports = [p.removesuffix(".lean") for p in PROOF_PATH_MODULES]
    checks = {
        "recovery_aggregate_imports_proof_path": all(f"import {name}" in aggregate for name in expected_imports),
        "axiom_audit_targets_recovered_theorems": all(term in audit for term in [
            "informationLagrangian_polynomial_bound", "stepM311_commutes",
            "unsat_certificate_complete", "goal_reachable",
            "every_free_coordinate_changes", "decodeAssignment_encodeAssignment",
            "total_bit_cost_bound"]),
        "recovery_aggregate_kept_separate": "\\nimport M311\\n" not in aggregate,
    }
    return {"lane": "proof_scope", "status": "PASS" if all(checks.values()) else "FAIL",
            "checks": checks,
            "open_obligations": [
                "Instantiate the abstract strict-progress contract for the concrete M-311 population transition.",
                "Prove a polynomial-size, polynomial-time UNSAT certificate construction; the canonical checked certificate currently has 2^n assignments.",
                "Instantiate every Target4 fixed-cost, step-count, and per-step bit-cost bound from the concrete implementation.",
                "Compose the verified SAT witness and UNSAT certificate branches into one deterministic total polynomial-time decision procedure.",
            ]}


def run(cmd, timeout):
    p = subprocess.run(cmd, cwd=ROOT, text=True, stdout=subprocess.PIPE,
                       stderr=subprocess.STDOUT, timeout=timeout)
    return {"command": " ".join(cmd), "exit_code": p.returncode,
            "output": p.stdout[-30000:]}


def kernel_lane(timeout):
    if not shutil.which("lake"):
        return {"lane": "lean_kernel", "status": "BLOCKED",
                "reason": "Lake unavailable in this environment."}
    steps = []
    for cmd in (["lake", "build", "M311_Recovery"],
                ["lake", "env", "lean", "M311_Recovery.lean"]):
        r = run(cmd, timeout)
        steps.append(r)
        if r["exit_code"] != 0:
            return {"lane": "lean_kernel", "status": "FAIL", "steps": steps}
    audit_file = ROOT / "M311_Recovery_Axiom_Audit.lean"
    r = run(["lake", "env", "lean", "--trust=0", audit_file.name], timeout)
    steps.append(r)
    if r["exit_code"] != 0:
        return {"lane": "lean_kernel", "status": "FAIL", "steps": steps}
    audit = r["output"]
    if "sorryAx" in audit:
        return {"lane": "lean_kernel", "status": "FAIL",
                "reason": "sorryAx found", "steps": steps}
    bad = []
    for m in re.finditer(r"depends on axioms:\s*\[([^\]]*)\]", audit, re.S):
        bad += [x.strip() for x in m.group(1).split(",")
                if x.strip() and x.strip() not in ALLOWED]
    if bad:
        return {"lane": "lean_kernel", "status": "FAIL",
                "reason": "Unexpected axioms: " + ", ".join(sorted(set(bad))),
                "steps": steps}
    return {"lane": "lean_kernel", "status": "PASS",
            "allowed_axioms": sorted(ALLOWED), "steps": steps}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--timeout", type=int, default=2400)
    ap.add_argument("--skip-lean", action="store_true")
    a = ap.parse_args()
    started = dt.datetime.now(dt.timezone.utc).isoformat()
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
        fs = [ex.submit(source_lane), ex.submit(proof_scope_lane)]
        lanes = [f.result() for f in fs]
    lanes.append({"lane": "lean_kernel", "status": "NOT_RUN"}
                 if a.skip_lean else kernel_lane(a.timeout))
    status = ("PASS" if all(x["status"] == "PASS" for x in lanes)
              else ("BLOCKED" if any(x["status"] in ("BLOCKED", "NOT_RUN") for x in lanes)
                    else "FAIL"))
    report = {
        "team": "Run 43 additive M-311 recovery checks",
        "started_utc": started,
        "finished_utc": dt.datetime.now(dt.timezone.utc).isoformat(),
        "git_sha": os.getenv("GITHUB_SHA", "local"),
        "branch": os.getenv("GITHUB_REF_NAME", "local"),
        "overall_status": status,
        "lanes": lanes,
        "interpretation": (
            "PASS covers only the listed source, scope, and Lean checks; "
            "it is not by itself a P=NP or universal polynomial SAT proof."
        ),
    }
    OUT.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))
    return 0 if status == "PASS" else 1


if __name__ == "__main__":
    sys.exit(main())
