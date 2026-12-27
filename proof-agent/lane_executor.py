"""Bounded executor for the M-311 lane registry.

Each lane executes a real Lake target build. Lake builds share the project
cache and are therefore serialized; the executor pool is bounded independently.
A successful build means that target kernel-checks, not that the global SAT
completeness or P=NP theorem is proved.
"""
from __future__ import annotations

import os
import subprocess
import threading
import time
from concurrent.futures import ThreadPoolExecutor

from lane_registry import claim_next, dispatch, finish_lane
from task_workspaces import BUILD_LOCK, ROOT

WORKERS = max(1, min(4, os.cpu_count() or 2))
STOP = threading.Event()
POOL = None
START_LOCK = threading.Lock()

TARGETS = {
    "boolean-cube": ("M311_SAT_Witness_Verifier", "M311_SAT_Population_Bridge",
                    "M311_SAT_Symbolic_Population", "M311_SAT_Rep_Transition",
                    "M311_SAT_Readout64"),
    "plucker": ("M311_Plucker_Klein",),
    "iho-rotor": ("M311_Egan_Minkowski_Foundation",
                  "M311_SAT_Rotor_Bridge_Channel37", "M311_IHO_Cayley_Gr24"),
    "seb": ("M311_SEB_NonProgress_Witness", "M311_Progress_Rank_Contract",
            "M311_Bitcoin_Entry11_Frequency_IHO_SEB"),
    "unsat": ("M311_SAT_Resolution_Certificate", "M311_SAT_Exhaustive_Decision"),
    "bitcoin": ("M311_Bitcoin_Header_Serialization", "M311_Bitcoin_Entry11_NSIS_Bridge"),
}


def _execute(lane, worker_id):
    domain = lane["domain"]
    choices = TARGETS.get(domain)
    if not choices:
        finish_lane(lane["lane_id"], "failed", error=f"No executor for domain {domain}")
        return
    target = choices[int(lane["shard"]) % len(choices)]
    try:
        with BUILD_LOCK:
            proc = subprocess.run(
                ["lake", "build", target], cwd=ROOT, text=True,
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=900,
                check=False)
        if proc.returncode == 0:
            finish_lane(lane["lane_id"], "complete",
                        checkpoint={"target": target, "exit_code": 0,
                                    "worker": worker_id, "checked_at": time.time()})
        else:
            finish_lane(lane["lane_id"], "failed",
                        checkpoint={"target": target, "exit_code": proc.returncode,
                                    "output_tail": (proc.stdout or "")[-4000:]},
                        error=f"lake build {target} exited {proc.returncode}")
    except FileNotFoundError:
        finish_lane(lane["lane_id"], "environment_blocked",
                    checkpoint={"target": target},
                    error="Lean/Lake is not installed or not on PATH.")
    except subprocess.TimeoutExpired as exc:
        finish_lane(lane["lane_id"], "failed",
                    checkpoint={"target": target,
                                "output_tail": str(exc.stdout or "")[-4000:]},
                    error=f"Timed out building {target} after 900 seconds.")
    except Exception as exc:
        finish_lane(lane["lane_id"], "failed",
                    checkpoint={"target": target}, error=str(exc))


def _worker(index):
    worker_id = f"m311-lake-{index:02d}"
    while not STOP.is_set():
        dispatch(WORKERS)
        lane = claim_next(worker_id)
        if lane is None:
            STOP.wait(1.5)
            continue
        _execute(lane, worker_id)


def start():
    global POOL
    with START_LOCK:
        if POOL is not None:
            return {"started": False, "workers": WORKERS}
        STOP.clear()
        POOL = ThreadPoolExecutor(max_workers=WORKERS, thread_name_prefix="m311-lane")
        for index in range(WORKERS):
            POOL.submit(_worker, index)
        return {"started": True, "workers": WORKERS}


def stop():
    global POOL
    with START_LOCK:
        STOP.set()
        if POOL is not None:
            POOL.shutdown(wait=False, cancel_futures=True)
            POOL = None
        return {"stopping": True}
