#!/usr/bin/env python3
"""Concurrent Lean 4 verification lanes for the Ashlynn NSIS proof workbench.

These are executable verification workers, not simulated AI agents. They compile
existing Lean targets and preserve the distinction between checked and open claims.
"""
from __future__ import annotations
import os, queue, subprocess, threading, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGETS = [
    "M311_Egan_Minkowski_Foundation",
    "M311_Bitcoin_Block_Certificate",
    "M311_Bitcoin_Boolean_Encoding",
    "M311_Bitcoin_Engine_Reachability",
    "M311_Bitcoin_Entry11_Frequency_IHO_SEB",
    "M311_Bitcoin_Entry11_NSIS_Bridge",
    "M311_Plucker_Klein",
    "M311_SAT_Witness_Verifier",
    "M311_SAT_Exhaustive_Decision",
    "M311_SAT_Population_Bridge",
    "M311_SAT_Symbolic_Population",
    "M311_SEB_NonProgress_Witness",
    "M311_Progress_Rank_Contract",
    "M311",
]
class LeanWorkerPool:
    def __init__(self):
        self.lock = threading.RLock()
        self.stop_event = threading.Event()
        self.q = queue.Queue()
        self.threads = []
        self.target_count = 4
        self.running = False
        self.results = {}
        self.events = []
        self.started = None
        self.finished = None
        self.processes = set()
        self.process_lock = threading.Lock()
        self.max_compilers = threading.Semaphore(1)
    def log(self, msg):
        with self.lock:
            self.events.insert(0, {"time":time.time(),"message":str(msg)})
            self.events = self.events[:200]
    def snapshot(self):
        with self.lock:
            return {"running":self.running,"worker_count":self.target_count,
              "active_workers":sum(t.is_alive() for t in self.threads),
              "active_compilers":len(self.processes),
              "completed":sum(x["status"] in ("KERNEL_CHECKED","FAILED") for x in self.results.values()),
              "targets_total":len(TARGETS),"results":dict(self.results),
              "events":list(self.events),"started":self.started,"finished":self.finished,
              "open_obligations":[
                {"name":"Concrete M-311 Bitcoin population transition","status":"OPEN","plain":"The repository does not yet supply a source-backed transition from the 311-coordinate state to the next state."},
                {"name":"SHA-256d and compact-target implementation","status":"OPEN","plain":"The 80-byte header layout is formalized, but SHA-256d compression, double hashing, nBits decoding, and known-answer tests are not yet integrated."},
                {"name":"Polynomially bounded progress rank","status":"OPEN","plain":"No rank is yet proved to decrease on every actual population transition."},
                {"name":"Complete SAT reachability","status":"OPEN","plain":"The current exact reference covers all 2^n assignments; efficient M-311 reachability is not proved."},
                {"name":"Polynomial worst-case runtime","status":"OPEN","plain":"No polynomial upper bound for all inputs is established."},
                {"name":"Polynomial UNSAT decision","status":"OPEN","plain":"The current UNSAT certificate uses exhaustive coverage."}
              ]}
    def start(self, count=4):
        with self.lock:
            if self.running: return False
            self.stop_event.clear(); self.q=queue.Queue()
            self.results={t:{"status":"QUEUED","plain":"Waiting for a Lean 4 compiler worker."} for t in TARGETS}
            for t in TARGETS: self.q.put(t)
            self.target_count=max(1,min(100,int(count)))
            self.running=True; self.started=time.time(); self.finished=None; self.threads=[]
            self.log("Started Lean 4 verification campaign.")
            self._spawn_locked(self.target_count)
            return True
    def _spawn_locked(self,n):
        existing=sum(t.is_alive() for t in self.threads)
        for i in range(existing,n):
            t=threading.Thread(target=self._worker,args=(i+1,),daemon=True)
            self.threads.append(t);t.start()
    def set_count(self,count):
        with self.lock:
            self.target_count=max(1,min(100,int(count)))
            if self.running:
                self._spawn_locked(self.target_count)
                self.log(f"Worker lane target changed to {self.target_count}.")
            return self.snapshot()
    def stop(self):
        self.stop_event.set()
        with self.process_lock: procs=list(self.processes)
        for p in procs:
            try:p.terminate()
            except Exception:pass
        self.log("Stop requested; active Lean checks are being interrupted.")
    def _worker(self,lane):
        while not self.stop_event.is_set():
            with self.lock:
                if lane>self.target_count: return
            try: target=self.q.get_nowait()
            except queue.Empty: break
            with self.lock:self.results[target]={"status":"RUNNING","worker":lane,"plain":"Lean 4 is compiling this target and checking its proof terms."}
            self.log(f"Worker {lane} started {target}.")
            if not self.max_compilers.acquire(timeout=1):
                self.q.put(target);time.sleep(.2);continue
            try:
                p=subprocess.Popen(["lake","build",target],cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
                with self.process_lock:self.processes.add(p)
                try: out,_=p.communicate(timeout=900)
                except subprocess.TimeoutExpired:
                    p.kill();out,_=p.communicate();p.returncode=124
                with self.process_lock:self.processes.discard(p)
                ok=p.returncode==0
                with self.lock:
                    self.results[target]={"status":"KERNEL_CHECKED" if ok else ("STOPPED" if self.stop_event.is_set() else "FAILED"),
                      "worker":lane,"exit_code":p.returncode,"plain":"Lean 4 compiled this target successfully; this checks its included declarations, not the open P=NP theorem." if ok else "Lean 4 did not complete this target successfully. Read the compiler output below.",
                      "lean_output":(out or "")[-12000:]}
                self.log(f"{target}: {'KERNEL_CHECKED' if ok else 'FAILED'} (exit {p.returncode}).")
            except FileNotFoundError:
                with self.lock:self.results[target]={"status":"ENVIRONMENT_BLOCKED","worker":lane,"plain":"The Lean/Lake executable is not installed or not on PATH in this runtime."}
                self.log("Lean toolchain unavailable; no proof status was changed.")
            except Exception as e:
                with self.lock:self.results[target]={"status":"FAILED","worker":lane,"plain":str(e)}
                self.log(f"{target}: worker error {e}")
            finally:
                self.max_compilers.release();self.q.task_done()
        with self.lock:
            if self.q.empty() or self.stop_event.is_set():
                if not any(t.is_alive() and t is not threading.current_thread() for t in self.threads):
                    self.running=False;self.finished=time.time()
    def wait_for_workers(self):
        for t in list(self.threads):
            if t is not threading.current_thread():t.join()
        with self.lock:self.running=False;self.finished=time.time()
pool=LeanWorkerPool()


if __name__ == "__main__":
    import argparse, json, sys
    parser = argparse.ArgumentParser(description="Run the registered Lean proof targets.")
    parser.add_argument("--workers", type=int, default=100, help="verification lanes (1-100)")
    args = parser.parse_args()
    pool.start(args.workers)
    pool.wait_for_workers()
    result = pool.snapshot()
    print(json.dumps(result, indent=2, sort_keys=True))
    failed = [name for name, item in result["results"].items()
              if item["status"] != "KERNEL_CHECKED"]
    print(f"\nLANES_REQUESTED={result['worker_count']}")
    print(f"TARGETS_CHECKED={sum(x['status'] == 'KERNEL_CHECKED' for x in result['results'].values())}")
    print(f"TARGETS_NOT_CHECKED={len(failed)}")
    if failed:
        print("NOT_CHECKED=" + ",".join(failed))
        sys.exit(1)
