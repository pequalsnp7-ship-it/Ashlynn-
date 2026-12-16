#!/usr/bin/env python3
"""Summarize raw M-311 benchmark CSV without hiding correctness or coverage."""
from __future__ import annotations
import argparse, csv, json, random, statistics
from collections import defaultdict
from pathlib import Path

VERIFIED = {"verified_sat", "verified_unsat"}

def number(value):
    try:
        if value in ("", None): return None
        return float(value)
    except (TypeError, ValueError):
        return None

def load_rows(path):
    with path.open(newline="", encoding="utf-8") as stream:
        return list(csv.DictReader(stream))

def summarize_solver(rows):
    instances = {r["instance"] for r in rows}
    verified = [r for r in rows if r.get("verification") in VERIFIED]
    solved_instances = {r["instance"] for r in verified}
    walls = [x for r in rows if (x := number(r.get("wall_seconds"))) is not None]
    cpus = [x for r in rows if (x := number(r.get("child_process_cpu_seconds"))) is not None]
    energies = [x for r in rows if (x := number(r.get("rapl_total_joules"))) is not None]
    verified_energies = [x for r in verified if (x := number(r.get("rapl_total_joules"))) is not None]
    return {
        "runs": len(rows), "instances_attempted": len(instances),
        "verified_runs": len(verified), "solved_instances": len(solved_instances),
        "solved_instance_ids": sorted(solved_instances),
        "coverage_fraction": len(solved_instances) / len(instances) if instances else 0.0,
        "timeouts": sum(r.get("status") == "TIMEOUT" for r in rows),
        "invalid_sat_witnesses": sum(r.get("verification") == "invalid_sat_witness" for r in rows),
        "unsat_solver_report_only": sum(r.get("verification") == "unsat_solver_report_only" for r in rows),
        "median_wall_seconds": statistics.median(walls) if walls else None,
        "median_child_cpu_seconds": statistics.median(cpus) if cpus else None,
        "median_package_joules_all_runs": statistics.median(energies) if energies else None,
        "median_package_joules_verified_runs": statistics.median(verified_energies) if verified_energies else None,
        "total_package_joules": sum(energies) if energies else None,
        "energy_measurements": len(energies)
    }

def paired_energy_savings(candidate_rows, baseline_rows, iterations=4000, seed=311):
    def key(r): return (r["instance"], r.get("repeat", "1"))
    c = {key(r): r for r in candidate_rows if r.get("verification") in VERIFIED}
    b = {key(r): r for r in baseline_rows if r.get("verification") in VERIFIED}
    if set(c) != set(b):
        return {"comparable":False,"reason":"verified instance/repetition coverage differs; no energy-saving percentage reported"}
    pairs=[]
    for k in sorted(c):
        ce, be = number(c[k].get("rapl_total_joules")), number(b[k].get("rapl_total_joules"))
        if ce is None or be is None:
            return {"comparable":False,"reason":"energy measurement missing for one or more paired verified runs"}
        if be <= 0:
            return {"comparable":False,"reason":"baseline energy must be positive for every paired verified run"}
        pairs.append((be-ce)/be*100.0)
    if not pairs:
        return {"comparable":False,"reason":"no paired verified runs have usable positive baseline energy measurements"}
    rng=random.Random(seed); boot=[]
    for _ in range(iterations):
        boot.append(statistics.median([pairs[rng.randrange(len(pairs))] for _ in pairs]))
    boot.sort()
    lo=boot[max(0,int(0.025*len(boot))-1)]
    hi=boot[min(len(boot)-1,int(0.975*len(boot)))]
    return {"comparable":True,"paired_verified_runs":len(pairs),
        "median_energy_saving_percent":statistics.median(pairs),
        "bootstrap_95_percent_interval":[lo,hi],
        "method":"paired per-instance/per-repetition package-energy ratios; percentile bootstrap; descriptive, not a proof of causation"}

def analyze(rows, candidate, baselines):
    groups=defaultdict(list)
    for row in rows: groups[row["solver"]].append(row)
    summaries={name:summarize_solver(data) for name,data in sorted(groups.items())}
    comparisons={}
    if candidate in groups:
        for baseline in baselines:
            if baseline in groups:
                comparisons[baseline]=paired_energy_savings(groups[candidate],groups[baseline])
    return {"schema":"ashlynn-m311-energy-analysis-v1","candidate_solver":candidate,
        "total_unique_instances":len({r["instance"] for r in rows}),"solvers":summaries,
        "candidate_vs_baselines":comparisons,
        "guardrails":[
            "Only verified SAT witnesses and independently checked UNSAT certificates count as solved.",
            "Solver-reported UNSAT without a checked proof certificate does not count as solved.",
            "Energy-saving percentages are withheld when verified instance/repetition coverage differs.",
            "RAPL package energy is a shared machine counter, not isolated process energy; cross-CPU comparisons are not valid.",
            "A measured comparison does not establish polynomial-time complexity or P=NP."]}

def markdown_report(report):
    lines=["# SAT benchmark analysis","",f"Candidate: **{report['candidate_solver']}**",
        f"Unique instances: **{report['total_unique_instances']}**","",
        "| Solver | Runs | Verified runs | Instance coverage | Median wall (s) | Median package J (verified) |",
        "|---|---:|---:|---:|---:|---:|"]
    for name,s in report["solvers"].items():
        lines.append(f"| {name} | {s['runs']} | {s['verified_runs']} | {s['solved_instances']}/{s['instances_attempted']} | {s['median_wall_seconds']} | {s['median_package_joules_verified_runs']} |")
    lines += ["","## Paired energy comparisons",""]
    if not report["candidate_vs_baselines"]: lines.append("No candidate/baseline comparison was available.")
    for baseline,c in report["candidate_vs_baselines"].items():
        if c["comparable"]:
            lo,hi=c["bootstrap_95_percent_interval"]
            lines.append(f"- {report['candidate_solver']} vs {baseline}: median paired package-energy saving {c['median_energy_saving_percent']:.3f}% (bootstrap 95% interval {lo:.3f}% to {hi:.3f}%).")
        else: lines.append(f"- {report['candidate_solver']} vs {baseline}: no saving claim — {c['reason']}.")
    lines += ["","## Interpretation safeguards",""]+[f"- {x}" for x in report["guardrails"]]
    return "\n".join(lines)+"\n"

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("csv",type=Path); ap.add_argument("--candidate",default="m311")
    ap.add_argument("--baseline",action="append",default=[])
    ap.add_argument("--json-out",type=Path,default=Path("m311_energy_analysis.json"))
    ap.add_argument("--markdown-out",type=Path,default=Path("m311_energy_analysis.md"))
    args=ap.parse_args()
    report=analyze(load_rows(args.csv),args.candidate,args.baseline or ["kissat","cadical"])
    args.json_out.write_text(json.dumps(report,indent=2),encoding="utf-8")
    args.markdown_out.write_text(markdown_report(report),encoding="utf-8")
    print(markdown_report(report)); return 0

if __name__=="__main__": raise SystemExit(main())
