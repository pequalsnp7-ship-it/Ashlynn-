"""Live campaign runner: parallel work lanes, serialized Lean builds, explicit open proofs."""
from __future__ import annotations

import re
import subprocess
import threading
import time
from pathlib import Path
from typing import Any

from merkle_autonomy import AshlynnAutonomy, LaneResult, WorkItem

ROOT = Path(__file__).resolve().parent.parent
BUILD_LOCK = threading.Semaphore(1)
TARGETS = [
    ("M311_SAT_Witness_Verifier", "SAT witness soundness"),
    ("M311_SAT_Exhaustive_Decision", "Exact reference decision (exponential; not polynomial)"),
    ("M311_SAT_Population_Bridge", "Population-to-SAT bridge"),
    ("M311_SAT_Symbolic_Population", "Symbolic Boolean population"),
    ("M311_Progress_Rank_Contract", "Progress-rank contract"),
    ("M311_SEB_NonProgress_Witness", "SEB non-progress witness"),
    ("M311_Plucker_Klein", "Plücker/Klein invariant"),
    ("M311_Bitcoin_Entry11_Frequency_IHO_SEB", "Bitcoin Entry11 frequency/IHO/SEB"),
    ("M311_Bitcoin_Entry11_NSIS_Bridge", "Bitcoin Entry11 NSIS bridge"),
    ("M311_Bitcoin_Header_Consensus", "Bitcoin 80-byte header and compact-target contract"),
    ("M311", "Aggregate M-311 import root"),
]
OPEN_OBLIGATIONS = [
    ("POLY-SAT-01", "Uniform polynomial worst-case bit-complexity theorem"),
    ("POLY-SAT-02", "Complete efficient SAT reachability without exhaustive fallback"),
    ("POLY-SAT-03", "Polynomial UNSAT decision with independently checkable certificate"),
    ("M311-MANIFOLD-01", "Connect verified PHG/Gr(2,4)/IHO/SEB spectral participation to population ranking"),
    ("BTC-HEADER-01", "Kernel-check the 80-byte header serialization, little-endian digest interpretation, and compact nBits contract"),
    ("BTC-SHA256D-01", "Implement SHA-256 compression and double hashing in Lean; prove correspondence to the 80-byte header digest"),
    ("BTC-POW-01", "Connect the proved SHA-256d function to ValidPoW and prove the genesis-header target comparison"),
    ("BTC-BLOCK-01", "Full block/transaction/Merkle-root/consensus-validity bridge"),
]


class Campaign:
    def __init__(self) -> None:
        self.lock = threading.RLock()
        self.stop_event = threading.Event()
        self.thread: threading.Thread | None = None
        self.status: dict[str, Any] = {"status": "idle", "started": None, "finished": None,
            "results": [], "output": "", "merkle_root": None, "ledger_path": None}

    def snapshot(self) -> dict[str, Any]:
        with self.lock:
            return dict(self.status)

    def start(self, formula: dict[str, Any] | None = None, resume: bool = False,
              lanes: int = 100, logical_agents: int = 500) -> bool:
        with self.lock:
            if self.thread and self.thread.is_alive():
                return False
            self.stop_event.clear()
            self.status = {"status": "running", "started": time.time(), "finished": None,
                "results": [], "output": "Campaign started; work is dispatched to 100 logical lanes.",
                "merkle_root": None, "ledger_path": str(ROOT / "proof-agent" / "m311-campaign-ledger.json")}
            lanes = max(1, min(100, int(lanes)))
            logical_agents = max(1, min(500, int(logical_agents)))
            self.status["lanes"] = lanes
            self.status["logical_agents"] = logical_agents
            self.thread = threading.Thread(target=self._run, args=(formula, lanes, logical_agents), daemon=True,
                name="m311-autonomous-campaign")
            self.thread.start()
            return True

    def stop(self) -> None:
        self.stop_event.set()
        with self.lock:
            self.status["output"] += "\nStop requested. Active Lean build is allowed to finish safely."

    def _source_audit(self) -> LaneResult:
        patterns = {
            "sorry": re.compile(r"\bsorry\b"),
            "admit": re.compile(r"\badmit\b"),
            "axiom": re.compile(r"\baxiom\b"),
            "native_decide": re.compile(r"\bnative_decide\b"),
        }
        hits: list[dict[str, Any]] = []
        for path in ROOT.rglob("*.lean"):
            if ".lake" in path.parts or "build" in path.parts:
                continue
            try:
                lines = path.read_text(encoding="utf-8").splitlines()
            except (OSError, UnicodeError):
                continue
            for number, line in enumerate(lines, 1):
                for label, pattern in patterns.items():
                    if pattern.search(line):
                        hits.append({"file": str(path.relative_to(ROOT)), "line": number,
                                     "kind": label, "text": line.strip()[:240]})
        # This is a source scan only. It is not a substitute for theorem-root #print axioms.
        return LaneResult(0, "LEAN-SOURCE-SCAN", "SOURCE_SCAN_COMPLETED",
            f"Scanned Lean source files; {len(hits)} candidate marker(s) found. "
            "Review findings; theorem-root axiom audit remains a separate requirement.",
            None)

    def _run_item(self, item: WorkItem, lane: int, engine: AshlynnAutonomy) -> LaneResult:
        if self.stop_event.is_set():
            return LaneResult(lane, item.work_id, "STOPPED", "Campaign stop requested before task start.")
        if item.domain == "lean_build":
            target = str(item.payload["target"])
            with BUILD_LOCK:
                if self.stop_event.is_set():
                    return LaneResult(lane, item.work_id, "STOPPED", "Stopped before Lean build.")
                try:
                    proc = subprocess.run(["lake", "build", target], cwd=ROOT,
                        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=900)
                    output = proc.stdout[-10000:]
                    status = "KERNEL_CHECKED" if proc.returncode == 0 else "FAILED"
                    return LaneResult(lane, item.work_id, status,
                        f"lake build {target} exited {proc.returncode}. " + output[-1800:],
                        None)
                except FileNotFoundError:
                    return LaneResult(lane, item.work_id, "ENVIRONMENT_BLOCKED",
                        "Lean/Lake executable is not installed or is not on PATH.")
                except subprocess.TimeoutExpired:
                    return LaneResult(lane, item.work_id, "TIMEOUT",
                        f"Lean build exceeded 900 seconds for {target}.")
        if item.domain == "source_audit":
            return self._source_audit()
        if item.domain == "open_obligation":
            return LaneResult(lane, item.work_id, "OPEN",
                "Tracked as an unresolved mathematical/implementation obligation; no proof is claimed.")
        if item.domain == "sat":
            result = engine.solve_sat(item.payload["formula"],
                generations=item.payload.get("generations", 500),
                population=item.payload.get("population", 256),
                seed=item.payload.get("seed", 311))
            return LaneResult(lane, item.work_id, result["status"],
                str(result), result.get("artifact_sha256"))
        return LaneResult(lane, item.work_id, "UNKNOWN", "No handler registered for this work domain.")

    def _run(self, formula: dict[str, Any] | None, lanes: int, logical_agents: int) -> None:
        engine = AshlynnAutonomy(lanes=lanes, logical_capacity=logical_agents,
            ledger_path=str(ROOT / "proof-agent" / "m311-campaign-ledger.json"))
        for target, title in TARGETS:
            engine.add(WorkItem("LEAN-" + target, "lean_build", title, {"target": target}, 100))
        engine.add(WorkItem("LEAN-SOURCE-SCAN", "source_audit", "Source-level forbidden-marker scan", {}))
        for code, title in OPEN_OBLIGATIONS:
            engine.add(WorkItem(code, "open_obligation", title, {"code": code}))
        if formula is not None:
            engine.add(WorkItem("SAT-USER-CNF", "sat", "Bounded M-311 Boolean population attempt",
                {"formula": formula, "generations": 500, "population": 256, "seed": 311}, 200))
        results = engine.run_lanes(lambda item, lane: self._run_item(item, lane, engine))
        if self.stop_event.is_set():
            results.append(LaneResult(-1, "CAMPAIGN", "STOPPED", "Campaign interrupted by user request."))
        snapshot = engine.save()
        with self.lock:
            self.status.update({"status": "stopped" if self.stop_event.is_set() else "complete",
                "finished": time.time(), "results": [r.__dict__ for r in results],
                "merkle_root": snapshot["merkle_ledger"]["root"],
                "output": "Campaign finished. KERNEL_CHECKED means the named Lean target built; "
                    "OPEN means no theorem is claimed. The source scan does not replace theorem-root "
                    "#print axioms. Polynomial SAT and full Bitcoin consensus obligations remain explicit.",
                "ledger_path": str(engine.ledger_path)})
            engine.save()


campaign = Campaign()
