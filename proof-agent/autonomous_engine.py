#!/usr/bin/env python3
"""Bounded autonomous research scheduler for Ashlynn NSIS / M-311.

Runs deterministic validation and proof-check tasks, records each result in
SQLite, skips unchanged successful tasks on --resume, and emits a JSON ledger.
It is an orchestration agent, not an LLM: it does not invent theorem proofs,
edit source code, infer P=NP, or convert heuristic success into proof status.
"""
from __future__ import annotations
import argparse, hashlib, json, shutil, sqlite3, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
AGENT = ROOT / "proof-agent"

TASKS = [
    {
        "name":"python_compile",
        "command":[sys.executable,"-m","py_compile",
                   "proof-agent/m311_runtime.py","proof-agent/autonomous_engine.py",
                   "proof-agent/test_m311_runtime.py","benchmarks/analyze_energy_results.py"],
        "cwd":ROOT,
        "inputs":["proof-agent/m311_runtime.py","proof-agent/autonomous_engine.py","proof-agent/test_m311_runtime.py"],
        "deps":[]
    },
    {
        "name":"m311_runtime_conformance",
        "command":[sys.executable,"-m","unittest","-v","test_m311_runtime.py"],
        "cwd":AGENT,
        "inputs":["proof-agent/m311_runtime.py","proof-agent/test_m311_runtime.py"],
        "deps":["python_compile"]
    },
    {
        "name":"benchmark_harness_tests",
        "command":[sys.executable,"-m","unittest","discover","-s","benchmarks","-p","test_*.py","-v"],
        "cwd":ROOT,
        "inputs":["benchmarks/m311_energy_benchmark.py","benchmarks/test_m311_energy_benchmark.py","benchmarks/analyze_energy_results.py","benchmarks/test_analyze_energy_results.py"],
        "deps":["python_compile"]
    },
    {
        "name":"lean_kernel_build",
        "command":["lake","build","M311"],
        "cwd":ROOT,
        "inputs":["lean-toolchain","lakefile.lean","M311.lean"],
        "deps":["python_compile"],
        "requires":"lake"
    },
    {
        "name":"architecture_boundary_audit",
        "command":None,
        "cwd":ROOT,
        "inputs":["proof-agent/M311_RUNTIME.md","benchmarks/M311_BENCHMARK_READINESS.md"],
        "deps":["m311_runtime_conformance"],
        "audit":True
    }
]


class AutonomousEngine:
    def __init__(self, state_dir: Path, timeout: int = 1800):
        self.state_dir = state_dir
        self.state_dir.mkdir(parents=True, exist_ok=True)
        self.db_path = state_dir / "agent.sqlite3"
        self.report_path = state_dir / "latest_report.json"
        self.timeout = timeout
        with sqlite3.connect(self.db_path) as db:
            db.execute("""CREATE TABLE IF NOT EXISTS task_runs(
                name TEXT PRIMARY KEY, fingerprint TEXT, status TEXT,
                started REAL, finished REAL, exit_code INTEGER,
                output TEXT, attempts INTEGER DEFAULT 0)""")
            db.execute("""CREATE TABLE IF NOT EXISTS events(
                ts REAL, task TEXT, status TEXT, message TEXT)""")

    def fingerprint(self, task):
        h = hashlib.sha256()
        h.update(json.dumps(task.get("command"), sort_keys=True).encode())
        h.update(str(task["cwd"]).encode())
        for rel in task["inputs"]:
            path = ROOT / rel
            h.update(rel.encode())
            if path.is_file():
                h.update(hashlib.sha256(path.read_bytes()).digest())
            else:
                h.update(b"MISSING")
        return h.hexdigest()

    def previous(self, name):
        with sqlite3.connect(self.db_path) as db:
            row = db.execute("SELECT fingerprint,status,attempts FROM task_runs WHERE name=?",(name,)).fetchone()
        return row

    def record(self, name, fingerprint, status, started, exit_code, output, message):
        now = time.time()
        with sqlite3.connect(self.db_path) as db:
            old = db.execute("SELECT attempts FROM task_runs WHERE name=?",(name,)).fetchone()
            attempts = (old[0] if old else 0) + 1
            db.execute("""INSERT OR REPLACE INTO task_runs
                (name,fingerprint,status,started,finished,exit_code,output,attempts)
                VALUES(?,?,?,?,?,?,?,?)""",
                (name,fingerprint,status,started,now,exit_code,(output or "")[-12000:],attempts))
            db.execute("INSERT INTO events VALUES(?,?,?,?)",(now,name,status,message))

    def execute(self, task, resume):
        name, started = task["name"], time.time()
        fp = self.fingerprint(task)
        old = self.previous(name)
        if resume and old and old[0] == fp and old[1] == "PASS":
            return {"name":name,"status":"SKIPPED_UNCHANGED","message":"Previous successful result reused; source fingerprint unchanged."}
        if task.get("requires") == "lake" and not shutil.which("lake"):
            self.record(name,fp,"BLOCKED",started,None,"","Lake executable is not installed in this environment.")
            return {"name":name,"status":"BLOCKED","message":"Lake unavailable; GitHub Actions Lean workflow is the authoritative remote check."}
        for dep in task.get("deps",[]):
            row = self.previous(dep)
            if not row or row[1] not in ("PASS",):
                self.record(name,fp,"BLOCKED",started,None,"",f"Dependency {dep} has not passed in this run.")
                return {"name":name,"status":"BLOCKED","message":f"Dependency {dep} has not passed."}
        try:
            if task.get("audit"):
                runtime_doc = (ROOT/"proof-agent/M311_RUNTIME.md").read_text(encoding="utf-8")
                readiness = (ROOT/"benchmarks/M311_BENCHMARK_READINESS.md").read_text(encoding="utf-8")
                required = ["does not define a causal", "UNKNOWN"]
                ok = all(x in runtime_doc for x in required) and "full M-311 execution adapter not yet qualified" in readiness
                status, code, output = ("PASS",0,"Architecture boundary explicitly records missing causal coupling and UNKNOWN semantics.") if ok else ("FAIL",1,"Architecture boundary audit did not find all required scope statements.")
            else:
                proc = subprocess.run(task["command"],cwd=task["cwd"],capture_output=True,
                                      text=True,timeout=self.timeout)
                code = proc.returncode
                output = (proc.stdout or "") + "\n" + (proc.stderr or "")
                status = "PASS" if code == 0 else "FAIL"
            self.record(name,fp,status,started,code,output,status)
            return {"name":name,"status":status,"exit_code":code,"output":output[-5000:]}
        except subprocess.TimeoutExpired as exc:
            output = (exc.stdout or "") + "\nTIMEOUT"
            self.record(name,fp,"TIMEOUT",started,124,str(output),"Task exceeded timeout.")
            return {"name":name,"status":"TIMEOUT","message":"Task exceeded timeout."}
        except Exception as exc:
            self.record(name,fp,"FAIL",started,1,str(exc),str(exc))
            return {"name":name,"status":"FAIL","message":str(exc)}

    def run(self, resume=False):
        results = []
        for task in TASKS:
            result = self.execute(task,resume)
            results.append(result)
        report = {
            "engine":"Ashlynn NSIS / M-311 bounded autonomous research scheduler",
            "timestamp_utc":time.strftime("%Y-%m-%dT%H:%M:%SZ",time.gmtime()),
            "resume_mode":resume,
            "results":results,
            "interpretation":{
                "PASS":"A deterministic test or configured check completed successfully.",
                "BLOCKED":"Required local tool or dependency is unavailable; not a mathematical failure.",
                "FAIL":"A configured check failed and requires inspection.",
                "SKIPPED_UNCHANGED":"A prior PASS was reused because its source fingerprint is unchanged."
            },
            "open_claims":[
                "Causal IHO/Pluecker-to-Boolean coupling is not yet formalized in the unified Lean bridge.",
                "Global SAT reachability for the current one-bit controller is false in the known local-trap example.",
                "Polynomial worst-case SAT decision and universal UNSAT proof remain open.",
                "No M-311 energy-efficiency result has been measured yet."
            ]
        }
        self.report_path.write_text(json.dumps(report,indent=2),encoding="utf-8")
        return report


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--resume",action="store_true",help="reuse successful task results when source fingerprints match")
    ap.add_argument("--state-dir",type=Path,default=AGENT/".autonomous_state")
    ap.add_argument("--timeout",type=int,default=1800)
    args=ap.parse_args()
    report=AutonomousEngine(args.state_dir,args.timeout).run(args.resume)
    print(json.dumps(report,indent=2))
    return 1 if any(x["status"]=="FAIL" or x["status"]=="TIMEOUT" for x in report["results"]) else 0


if __name__=="__main__":
    sys.exit(main())
