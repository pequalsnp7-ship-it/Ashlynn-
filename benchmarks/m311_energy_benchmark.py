#!/usr/bin/env python3
"""Reproducible SAT benchmark runner for Ashlynn NSIS / M-311.

Executes configured solver commands, independently checks SAT witnesses against
DIMACS CNF, and records measurements. UNSAT is not independently verified unless
an external proof checker command is supplied and succeeds.
"""
from __future__ import annotations
import argparse, csv, json, os, re, shlex, subprocess, sys, time
from pathlib import Path
from typing import Optional

STATUS_RE = re.compile(r"^\s*s\s+(SATISFIABLE|UNSATISFIABLE|UNKNOWN)\s*$", re.I)
VALUE_RE = re.compile(r"^\s*v\s+(.+)$", re.I)

def parse_dimacs(path: Path):
    clauses, current, nvars, declared_clauses = [], [], None, None
    with path.open("r", encoding="utf-8", errors="replace") as f:
        for raw in f:
            line = raw.strip()
            if not line or line.startswith("c"): continue
            if line.startswith("p"):
                parts = line.split()
                if len(parts) != 4 or parts[1].lower() != "cnf":
                    raise ValueError(f"{path}: expected p cnf VARS CLAUSES")
                nvars, declared_clauses = int(parts[2]), int(parts[3]); continue
            for token in line.split():
                lit = int(token)
                if lit == 0: clauses.append(current); current = []
                else: current.append(lit)
    if nvars is None: raise ValueError(f"{path}: missing DIMACS problem line")
    if current: raise ValueError(f"{path}: final clause lacks terminating zero")
    if len(clauses) != declared_clauses:
        raise ValueError(f"{path}: header declares {declared_clauses} clauses but parsed {len(clauses)}")
    return nvars, clauses

def verify_model(path: Path, model: set[int]):
    nvars, clauses = parse_dimacs(path)
    if any(abs(x) > nvars for x in model):
        return False, "model contains variable outside declared range"
    if any(-x in model for x in model):
        return False, "model assigns both polarities to at least one variable"
    assigned = {abs(lit) for lit in model}
    expected = set(range(1, nvars + 1))
    if assigned != expected:
        missing = sorted(expected - assigned)
        return False, f"model does not assign every declared variable; missing {missing[:20]}"
    for i, clause in enumerate(clauses, 1):
        if not any(lit in model for lit in clause):
            return False, f"clause {i} is not satisfied"
    return True, f"verified {len(clauses)} clauses over {nvars} variables"

def parse_output(stdout: str):
    status, model, saw_model = None, set(), False
    for line in stdout.splitlines():
        match = STATUS_RE.match(line)
        if match: status = match.group(1).upper()
        vm = VALUE_RE.match(line)
        if vm:
            saw_model = True
            for tok in vm.group(1).split():
                lit = int(tok)
                if lit: model.add(lit)
    return status, model, saw_model

def rapl_read():
    root, readings = Path("/sys/class/powercap"), {}
    if not root.exists(): return readings
    for p in root.glob("intel-rapl*/energy_uj"):
        try:
            zone = p.parent
            nf, rf = zone / "name", zone / "max_energy_range_uj"
            name = nf.read_text().strip() if nf.exists() else zone.name
            if not name.startswith("package-"): continue
            readings[name] = {"energy_uj": int(p.read_text().strip()),
                              "max_range_uj": int(rf.read_text().strip()) if rf.exists() else None}
        except (OSError, ValueError): pass
    return readings

def rapl_delta(before, after):
    result = {}
    for name, end in after.items():
        if name not in before: continue
        delta = end["energy_uj"] - before[name]["energy_uj"]
        maximum = end["max_range_uj"] or before[name]["max_range_uj"]
        if delta < 0 and maximum: delta += maximum
        result[name] = delta / 1_000_000.0
    return result

def clear_proof_certificate(proof_path: Path):
    """Remove any certificate left by a prior run before launching a solver."""
    try:
        proof_path.unlink()
    except FileNotFoundError:
        pass


def unsat_proof_preflight(proof_path: Path, checker: Optional[str]):
    if not checker:
        return False, "no independent proof checker configured"
    if "{proof}" not in checker:
        return False, "checker command must explicitly consume the {proof} certificate"
    if not proof_path.is_file() or proof_path.stat().st_size == 0:
        return False, "solver did not emit a nonempty proof certificate"
    return True, "proof certificate exists and checker consumes it"


def run_one(name, command, instance, timeout_s, proof_path, unsat_checker, repeat_index=1):
    # Never let a previous warm-up/repeat certificate verify this invocation.
    clear_proof_certificate(proof_path)
    tokens = [t.format(instance=str(instance), proof=str(proof_path)) for t in shlex.split(command)]
    before = rapl_read()
    wall_start = time.perf_counter()
    child_start = os.times().children_user + os.times().children_system
    try:
        proc = subprocess.run(tokens, capture_output=True, text=True, timeout=timeout_s)
        timed_out, rc, stdout, stderr = False, proc.returncode, proc.stdout, proc.stderr
    except subprocess.TimeoutExpired as exc:
        timed_out, rc = True, None
        stdout = exc.stdout.decode(errors="replace") if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        stderr = exc.stderr.decode(errors="replace") if isinstance(exc.stderr, bytes) else (exc.stderr or "")
    wall = time.perf_counter()-wall_start
    child_end = os.times().children_user + os.times().children_system
    cpu = child_end-child_start
    joules = rapl_delta(before, rapl_read())
    status, model, saw_model = parse_output(stdout)
    verification, detail = "not_verified", ""
    if status == "SATISFIABLE" and saw_model:
        ok, detail = verify_model(instance, model)
        verification = "verified_sat" if ok else "invalid_sat_witness"
    elif status == "SATISFIABLE":
        detail = "SAT reported but no standard DIMACS v-lines were emitted"
    elif status == "UNSATISFIABLE":
        ready, preflight_detail = unsat_proof_preflight(proof_path, unsat_checker)
        if not ready:
            verification, detail = "unsat_solver_report_only", preflight_detail
        else:
            check = [t.format(instance=str(instance), proof=str(proof_path))
                     for t in shlex.split(unsat_checker)]
            try:
                checked = subprocess.run(check, capture_output=True, text=True, timeout=timeout_s)
                verification = "verified_unsat" if checked.returncode == 0 else "unsat_check_failed"
                detail = f"checker exit={checked.returncode}: {checked.stdout[-400:]} {checked.stderr[-400:]}"
            except subprocess.TimeoutExpired:
                verification, detail = "unsat_check_timeout", "independent proof checker timed out"
    elif timed_out: detail = "timeout"
    else: detail = "no recognized solver status"
    return {
        "solver": name, "instance": str(instance), "repeat": repeat_index,
        "status": status or ("TIMEOUT" if timed_out else "NO_STATUS"),
        "return_code": rc, "wall_seconds": round(wall, 6),
        "child_process_cpu_seconds": round(cpu, 6),
        "rapl_joules_by_zone": json.dumps(joules, sort_keys=True),
        "rapl_total_joules": round(sum(joules.values()), 6) if joules else "",
        "energy_method": "Linux RAPL package counters; shared machine, sequential run" if joules else "unavailable",
        "verification": verification, "verification_detail": detail,
        "stdout_tail": stdout[-1000:].replace("\n", "\\n"),
        "stderr_tail": stderr[-1000:].replace("\n", "\\n")
    }

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--instance", action="append", required=True, help="DIMACS CNF path; repeatable")
    ap.add_argument("--solver", action="append", required=True, help="NAME=COMMAND; include {instance}")
    ap.add_argument("--timeout", type=float, default=300.0)
    ap.add_argument("--repeat", type=int, default=5, help="measured repetitions per solver/instance")
    ap.add_argument("--warmup", type=int, default=1, help="unrecorded warm-up runs per solver/instance")
    ap.add_argument("--output", default="m311_energy_results.csv")
    ap.add_argument("--unsat-checker", help="checker command; use {instance} and {proof}")
    ap.add_argument("--proof-dir", default="proofs")
    args = ap.parse_args()
    solvers = []
    for item in args.solver:
        if "=" not in item: ap.error("--solver must be NAME=COMMAND")
        name, command = item.split("=", 1)
        if "{instance}" not in command: ap.error(f"{name}: command must include {{instance}}")
        solvers.append((name, command))
    if args.repeat < 1 or args.warmup < 0: ap.error("--repeat must be >= 1 and --warmup must be >= 0")
    instances = [Path(x).resolve() for x in args.instance]
    for p in instances:
        if not p.is_file(): ap.error(f"instance not found: {p}")
        parse_dimacs(p)
    proof_dir = Path(args.proof_dir); proof_dir.mkdir(parents=True, exist_ok=True)
    rows = []
    for instance in instances:
        for name, command in solvers:
            proof = (proof_dir / f"{instance.stem}.{name}.drat").resolve()
            for warmup_index in range(args.warmup):
                print(f"WARMUP {warmup_index + 1}/{args.warmup} {name} {instance.name}", flush=True)
                run_one(name, command, instance, args.timeout, proof, args.unsat_checker, 0)
    for repeat_index in range(1, args.repeat + 1):
        # Rotate solver order between repetitions to reduce systematic order bias.
        offset = (repeat_index - 1) % len(solvers)
        ordered_solvers = solvers[offset:] + solvers[:offset]
        for instance in instances:
            for name, command in ordered_solvers:
                proof = (proof_dir / f"{instance.stem}.{name}.drat").resolve()
                print(f"RUN {repeat_index}/{args.repeat} {name} {instance}", flush=True)
                row = run_one(name, command, instance, args.timeout, proof, args.unsat_checker, repeat_index)
                rows.append(row)
                print(f"RESULT {name} {instance.name}: {row['status']} / {row['verification']} / {row['wall_seconds']}s", flush=True)
    out = Path(args.output)
    with out.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        writer.writeheader(); writer.writerows(rows)
    print(f"WROTE {out.resolve()} ({len(rows)} rows)")
    return 2 if any(r["verification"] == "invalid_sat_witness" for r in rows) else 0

if __name__ == "__main__":
    sys.exit(main())
