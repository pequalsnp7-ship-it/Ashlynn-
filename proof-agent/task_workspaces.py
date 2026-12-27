#!/usr/bin/env python3
"""Independent M-311 proof-task workspaces for the dashboard.

Each workspace owns its queue, state, log and stop event. Lake builds share
one process-wide lock because they write to the same .lake/build directory.
"""
from __future__ import annotations
import subprocess, threading, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD_LOCK = threading.Lock()

TASKS = {
    "boolean-cube": {
        "title": "Boolean Cube",
        "description": "CNF encoding, population transitions, SAT witness and readout.",
        "targets": ["M311_SAT_Witness_Verifier", "M311_SAT_Population_Bridge",
                    "M311_SAT_Symbolic_Population", "M311_SAT_Rep_Transition",
                    "M311_SAT_Readout64"],
    },
    "plucker": {
        "title": "Plücker / Grassmannian",
        "description": "Rational Plücker coordinates and Klein-quadric invariants.",
        "targets": ["M311_Plucker_Klein"],
    },
    "iho-rotor": {
        "title": "IHO / Newton Rotor",
        "description": "Cayley updates, rotor bridge and geometric invariants.",
        "targets": ["M311_Egan_Minkowski_Foundation", "M311_SAT_Rotor_Bridge_Channel37",
                    "M311_IHO_Cayley_Gr24"],
    },
    "seb": {
        "title": "SEB Bridge",
        "description": "Information flow, non-progress witnesses and transition contracts.",
        "targets": ["M311_SEB_NonProgress_Witness", "M311_Progress_Rank_Contract",
                    "M311_Bitcoin_Entry11_Frequency_IHO_SEB"],
    },
    "unsat": {
        "title": "UNSAT Certificates",
        "description": "Resolution certificate representation and independent checking.",
        "targets": ["M311_SAT_Resolution_Certificate", "M311_SAT_Exhaustive_Decision"],
    },
    "bitcoin": {
        "title": "Bitcoin Bridge",
        "description": "Header serialization, SHA-256d bridge and proof integration.",
        "targets": ["M311_Bitcoin_Header_Serialization",
                    "M311_Bitcoin_Entry11_NSIS_Bridge"],
    },
}

class Workspace:
    def __init__(self, key, spec):
        self.key, self.spec = key, spec
        self.lock = threading.RLock()
        self.stop_event = threading.Event()
        self.thread = None
        self.state = {"id": key, "title": spec["title"], "description": spec["description"],
                      "status": "idle", "targets": {t: {"status": "queued"} for t in spec["targets"]},
                      "events": [], "started": None, "finished": None}
        self.process = None

    def log(self, message):
        with self.lock:
            self.state["events"].insert(0, {"time": time.time(), "message": str(message)})
            self.state["events"] = self.state["events"][:60]

    def snapshot(self):
        with self.lock:
            return {**self.state, "targets": {k: dict(v) for k, v in self.state["targets"].items()},
                    "events": list(self.state["events"])}

    def start(self, resume=False):
        with self.lock:
            if self.thread and self.thread.is_alive():
                return False
            if not resume:
                self.state["targets"] = {t: {"status": "queued"} for t in self.spec["targets"]}
            else:
                for t, v in self.state["targets"].items():
                    if v.get("status") != "kernel_checked":
                        v["status"] = "queued"
            self.stop_event.clear()
            self.state.update(status="running", started=time.time(), finished=None)
            self.log("Workspace started.")
            self.thread = threading.Thread(target=self._run, daemon=True)
            self.thread.start()
            return True

    def _run(self):
        for target in self.spec["targets"]:
            if self.stop_event.is_set():
                break
            with self.lock:
                if self.state["targets"][target].get("status") == "kernel_checked":
                    continue
                self.state["targets"][target] = {"status": "running", "started": time.time()}
            self.log("Queued Lean build: " + target)
            try:
                with BUILD_LOCK:
                    if self.stop_event.is_set():
                        break
                    p = subprocess.Popen(["lake", "build", target], cwd=ROOT,
                                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
                    with self.lock:
                        self.process = p
                    try:
                        output, _ = p.communicate(timeout=900)
                    except subprocess.TimeoutExpired:
                        p.kill()
                        output, _ = p.communicate()
                        p.returncode = 124
                    with self.lock:
                        self.process = None
                    status = "kernel_checked" if p.returncode == 0 else (
                        "stopped" if self.stop_event.is_set() else "failed")
                    with self.lock:
                        self.state["targets"][target] = {
                            "status": status, "exit_code": p.returncode,
                            "output": (output or "")[-5000:]}
                    self.log(target + ": " + status)
            except FileNotFoundError:
                with self.lock:
                    self.state["targets"][target] = {
                        "status": "environment_blocked",
                        "output": "Lean/Lake executable is not installed or not on PATH."}
                self.log("Lean toolchain unavailable.")
            except Exception as exc:
                with self.lock:
                    self.state["targets"][target] = {"status": "failed", "output": str(exc)}
                self.log(target + ": " + str(exc))
        with self.lock:
            stopped = self.stop_event.is_set()
            statuses = [v.get("status") for v in self.state["targets"].values()]
            self.state["status"] = "stopped" if stopped else (
                "complete" if all(s == "kernel_checked" for s in statuses) else "attention")
            self.state["finished"] = time.time()
        self.log("Workspace " + self.state["status"] + ".")

    def stop(self):
        self.stop_event.set()
        with self.lock:
            p = self.process
        if p:
            try:
                p.terminate()
            except Exception:
                pass
        self.log("Stop requested.")

WORKSPACES = {key: Workspace(key, spec) for key, spec in TASKS.items()}

def snapshot():
    return [w.snapshot() for w in WORKSPACES.values()]

def start(key, resume=False):
    if key not in WORKSPACES:
        raise KeyError("Unknown task workspace")
    w = WORKSPACES[key]
    return {"accepted": w.start(resume), "workspace": w.snapshot()}

def stop(key):
    if key not in WORKSPACES:
        raise KeyError("Unknown task workspace")
    WORKSPACES[key].stop()
    return WORKSPACES[key].snapshot()
