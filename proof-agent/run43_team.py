#!/usr/bin/env python3
"""Unified Run-43 proof-team orchestrator: concurrent audits, then Lean kernel."""
from __future__ import annotations
import argparse, concurrent.futures, datetime as dt, hashlib, json, os, re, shutil, subprocess, sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"proof-agent"/"run43-team-report.json"
ALLOWED={"propext","Classical.choice","Quot.sound"}

def source_lane():
    paths=["M311.lean","lakefile.lean","lean-toolchain","M311_IHO_Frequency_Plucker_Exact.lean","M311_Unified_State_Commuting_Bridge.lean","M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean","M311_ExactHarmonicPhase.lean","M311_ModeLockBridge.lean"]
    data={p:(ROOT/p).read_text(encoding="utf-8") for p in paths}
    checks={
      "pinned_lean_4_19":"leanprover/lean4:v4.19.0" in data["lean-toolchain"],
      "frequency_geometry_module_imported":"import M311_IHO_Frequency_Plucker_Exact" in data["M311.lean"],
      "unified_bridge_imported":"import M311_Unified_State_Commuting_Bridge" in data["M311.lean"],
      "plucker_klein_theorem":"pluckerOf_satisfies_klein" in data["M311_IHO_Frequency_Plucker_Exact.lean"],
      "no_unsupported_frequency_geometry_claim":"no unsupported claim" in data["M311_IHO_Frequency_Plucker_Exact.lean"],
      "unified_bridge_does_not_fake_coupling":"carry the IHO/Plücker state unchanged" in data["M311_Unified_State_Commuting_Bridge.lean"],
      "channel37_hysteresis_definition":"def nextMode" in data["M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean"],\n      "exact_phase_closed_form":"theorem phaseIter_exact" in data["M311_ExactHarmonicPhase.lean"],\n      "exact_phase_composition":"theorem phaseIter_add" in data["M311_ExactHarmonicPhase.lean"],\n      "mode_lock_induction":"trajectory_eq_phaseIter_of_locked" in data["M311_ModeLockBridge.lean"],\n      "concrete_transition_frequency_boundary":"unified_frequency_zero_locked" in data["M311_ModeLockBridge.lean"]}
    hashes={p:hashlib.sha256(v.encode()).hexdigest() for p,v in data.items()}
    return {"lane":"source_custodian","status":"PASS" if all(checks.values()) else "FAIL","checks":checks,"sha256":hashes}

def red_team_lane():
    pop=(ROOT/"M311_Coupled_Population_Dynamics.lean").read_text()
    esc=(ROOT/"M311_Coordinated_Resonance_Escape.lean").read_text()
    seb=(ROOT/"M311_SEB_NonProgress_Witness.lean").read_text()
    uni=(ROOT/"M311_Unified_State_Commuting_Bridge.lean").read_text()
    checks={
      "single_flip_trap_tested":"exact_controller_fixed_point" in esc,
      "coordinated_escape_is_fixture_specific":"coordinated_resonance_escapes_trap" in esc,
      "no_global_reachability_claim":"does not claim that local descent reaches zero energy" in pop,
      "seb_stationary_self_loop":"stationary_state_is_seb_self_loop" in seb,
      "geometry_frequency_bridge_not_claimed":"does not claim" in uni and "causal" in uni,\n      "phase_step_not_fabricated":"does not silently" in (ROOT/"M311_ModeLockBridge.lean").read_text(),\n      "spectral_frequency_gap_disclosed":"does not silently replace" in (ROOT/"M311_ModeLockBridge.lean").read_text()}
    return {"lane":"adversarial_reviewer","status":"PASS" if all(checks.values()) else "FAIL","checks":checks,
      "open_obligations":["Derive Channel-37 coordinate from a source-backed Newton-Rotor / Information-Lagrangian recurrence.","Prove selected-eigenspace bridge from live IHO operator to scalar oscillator frequency; the current exact spectrum does not identify a nonzero phase increment.","Prove the actual Run-41 transition has a nonzero locked phase increment before claiming nonzero long-horizon prediction.",\n      "Prove universal progress/reachability for the actual M-311 population transition.","Prove uniform polynomial bit/time bound and complete UNSAT certificate-generation route."]}

def run(cmd,timeout):
    p=subprocess.run(cmd,cwd=ROOT,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=timeout)
    return {"command":" ".join(cmd),"exit_code":p.returncode,"output":p.stdout[-30000:]}

def kernel_lane(timeout):
    if not shutil.which("lake"):
      return {"lane":"lean_kernel","status":"BLOCKED","reason":"Lake unavailable; use pinned GitHub Actions environment."}
    steps=[]
    for cmd in (["lake","build","M311"],["lake","env","lean","M311.lean"],["lake","env","lean","--trust=0","M311_Unified_State_Axiom_Audit.lean"]):
      r=run(cmd,timeout); steps.append(r)
      if r["exit_code"]!=0: return {"lane":"lean_kernel","status":"FAIL","steps":steps}
    audit=steps[-1]["output"]
    if "sorryAx" in audit: return {"lane":"lean_kernel","status":"FAIL","reason":"sorryAx found","steps":steps}
    unexpected=[]
    for m in re.finditer(r"depends on axioms:\s*\[([^\]]*)\]",audit,re.S):
      unexpected += [x.strip() for x in m.group(1).split(",") if x.strip() and x.strip() not in ALLOWED]
    if unexpected: return {"lane":"lean_kernel","status":"FAIL","reason":"Unexpected axioms: "+", ".join(sorted(set(unexpected))),"steps":steps}
    return {"lane":"lean_kernel","status":"PASS","allowed_axioms":sorted(ALLOWED),"steps":steps}

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--timeout",type=int,default=2400)
    ap.add_argument("--skip-lean",action="store_true")
    a=ap.parse_args()
    started=dt.datetime.now(dt.timezone.utc).isoformat()
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
      fs=[ex.submit(source_lane),ex.submit(red_team_lane)]
      lanes=[f.result() for f in fs]
    lanes.append({"lane":"lean_kernel","status":"NOT_RUN"} if a.skip_lean else kernel_lane(a.timeout))
    status="PASS" if all(x["status"]=="PASS" for x in lanes) else ("BLOCKED" if any(x["status"]=="BLOCKED" for x in lanes) else "FAIL")
    report={"team":"Run 43 unified M-311 proof team","started_utc":started,"finished_utc":dt.datetime.now(dt.timezone.utc).isoformat(),"git_sha":os.getenv("GITHUB_SHA","local"),"branch":os.getenv("GITHUB_REF_NAME","local"),"overall_status":status,"lanes":lanes,"interpretation":"PASS covers only listed audits and Lean checks; it is not a P=NP or universal polynomial SAT proof."}
    OUT.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print(json.dumps(report,indent=2))
    return 0 if status=="PASS" else 1
if __name__=="__main__": sys.exit(main())
