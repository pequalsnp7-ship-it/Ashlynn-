#!/usr/bin/env python3
"""Run-43 proof-team orchestrator with explicit missing-source handling.

The source and red-team lanes never assume optional phase modules exist.
Missing artifacts are reported as BLOCKED, not as exceptions or fabricated PASS.
"""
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
PHASE_MODULES = [
    "M311_IHO_Frequency_Plucker_Exact.lean",
    "M311_Unified_State_Commuting_Bridge.lean",
    "M311_Coupled_Population_Dynamics.lean",
    "M311_Coordinated_Resonance_Escape.lean",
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
    missing_phase = [p for p in PHASE_MODULES if not (ROOT / p).is_file()]
    checks = {
        "pinned_lean_4_19": "leanprover/lean4:v4.19.0" in data["lean-toolchain"],
        "aggregate_imports_frequency_controller":
            "import M311_Bitcoin_Entry11_Frequency_IHO_SEB" in data["M311.lean"],
        "aggregate_imports_plucker_module":
            "import M311_Plucker_Klein" in data["M311.lean"],
        "plucker_klein_scaling_theorem":
            "theorem klein_relation_scale" in data["M311_Plucker_Klein.lean"],
        "channel37_hysteresis_definition":
            "def nextMode" in data["M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean"],
    }
    hashes = {p: hashlib.sha256(v.encode()).hexdigest() for p, v in data.items()}
    status = "FAIL" if not all(checks.values()) else ("BLOCKED" if missing_phase else "PASS")
    return {"lane": "source_custodian", "status": status, "checks": checks,
            "sha256": hashes, "missing_optional_phase_modules": missing_phase}


def red_team_lane():
    needed = [
        "M311_Coupled_Population_Dynamics.lean",
        "M311_Coordinated_Resonance_Escape.lean",
        "M311_SEB_NonProgress_Witness.lean",
        "M311_Unified_State_Commuting_Bridge.lean",
    ]
    missing = [p for p in needed if not (ROOT / p).is_file()]
    if missing:
        return {"lane": "adversarial_reviewer", "status": "BLOCKED",
                "missing_artifacts": missing,
                "open_obligations": [
                    "Derive Channel-37 coordinate from a source-backed Newton-Rotor / Information-Lagrangian recurrence.",
                    "Prove selected-eigenspace bridge from live IHO operator to scalar oscillator frequency.",
                    "Prove universal progress/reachability for the actual M-311 population transition.",
                    "Prove uniform polynomial bit/time bound and complete UNSAT certificate-generation route.",
                ]}
    pop = (ROOT / needed[0]).read_text(encoding="utf-8")
    esc = (ROOT / needed[1]).read_text(encoding="utf-8")
    seb = (ROOT / needed[2]).read_text(encoding="utf-8")
    uni = (ROOT / needed[3]).read_text(encoding="utf-8")
    checks = {
        "single_flip_trap_tested": "exact_controller_fixed_point" in esc,
        "coordinated_escape_is_fixture_specific": "coordinated_resonance_escapes_trap" in esc,
        "no_global_reachability_claim":
            "does not claim that local descent reaches zero energy" in re.sub(r"\\s+", " ", pop),
        "seb_stationary_self_loop": "stationary_state_is_seb_self_loop" in seb,
        "geometry_frequency_bridge_not_claimed": "does not claim" in uni and "causal" in uni,
    }
    return {"lane": "adversarial_reviewer",
            "status": "PASS" if all(checks.values()) else "FAIL",
            "checks": checks,
            "open_obligations": [
                "Derive Channel-37 coordinate from a source-backed Newton-Rotor / Information-Lagrangian recurrence.",
                "Prove selected-eigenspace bridge from live IHO operator to scalar oscillator frequency.",
                "Prove universal progress/reachability for the actual M-311 population transition.",
                "Prove uniform polynomial bit/time bound and complete UNSAT certificate-generation route.",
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
    for cmd in (["lake", "build", "M311"], ["lake", "env", "lean", "M311.lean"]):
        r = run(cmd, timeout)
        steps.append(r)
        if r["exit_code"] != 0:
            return {"lane": "lean_kernel", "status": "FAIL", "steps": steps}
    audit_file = ROOT / "M311_Unified_State_Axiom_Audit.lean"
    if not audit_file.is_file():
        return {"lane": "lean_kernel", "status": "BLOCKED",
                "reason": "Aggregate builds, but the dedicated axiom-audit source file is absent.",
                "steps": steps}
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
        fs = [ex.submit(source_lane), ex.submit(red_team_lane)]
        lanes = [f.result() for f in fs]
    lanes.append({"lane": "lean_kernel", "status": "NOT_RUN"}
                 if a.skip_lean else kernel_lane(a.timeout))
    status = ("PASS" if all(x["status"] == "PASS" for x in lanes)
              else ("BLOCKED" if any(x["status"] in ("BLOCKED", "NOT_RUN") for x in lanes)
                    else "FAIL"))
    report = {
        "team": "Run 43 unified M-311 proof team",
        "started_utc": started,
        "finished_utc": dt.datetime.now(dt.timezone.utc).isoformat(),
        "git_sha": os.getenv("GITHUB_SHA", "local"),
        "branch": os.getenv("GITHUB_REF_NAME", "local"),
        "overall_status": status,
        "lanes": lanes,
        "interpretation": (
            "PASS covers only listed audits and Lean checks; it is not a P=NP "
            "or universal polynomial SAT proof."
        ),
    }
    OUT.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))
    return 0 if status == "PASS" else 1


if __name__ == "__main__":
    sys.exit(main())

# Repair branch trigger: source-lane missing-artifact handling is intentional.
