#!/usr/bin/env python3
"""Deterministic 77-trillion logical-unit / 100-worker dispatch harness.

This validates logical address-space partition and dispatch. It does NOT
enumerate 77 trillion units or claim 77 trillion M-311 computations.
Actual M-311 proof/runtime tasks are checked separately by project CI.
"""
from __future__ import annotations
import argparse
import concurrent.futures
import hashlib
import json
import time
from pathlib import Path


def shard_bounds(total: int, workers: int, worker_id: int) -> tuple[int, int]:
    q, r = divmod(total, workers)
    start = worker_id * q + min(worker_id, r)
    return start, start + q + (1 if worker_id < r else 0)


def run_worker(worker_id: int, total: int, workers: int, samples: int) -> dict:
    start, stop = shard_bounds(total, workers, worker_id)
    width = stop - start
    count = min(samples, width)
    points = ([start] if count == 1 else
              [start + (j * (width - 1)) // (count - 1) for j in range(count)])
    digest = hashlib.sha256()
    for logical_id in points:
        if not start <= logical_id < stop:
            raise RuntimeError(f"worker {worker_id} received out-of-shard id {logical_id}")
        digest.update(logical_id.to_bytes(16, "big"))
    return {
        "worker_id": worker_id,
        "start_inclusive": start,
        "stop_exclusive": stop,
        "logical_units_assigned": width,
        "sampled_units_checked": count,
        "sample_sha256": digest.hexdigest(),
        "status": "PASS",
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--logical-units", type=int, default=77_000_000_000_000)
    ap.add_argument("--workers", type=int, default=100)
    ap.add_argument("--samples-per-worker", type=int, default=1024)
    ap.add_argument("--ledger", type=Path, default=Path("logical-worker-ledger.json"))
    args = ap.parse_args()
    if min(args.logical_units, args.workers, args.samples_per_worker) <= 0:
        ap.error("all numeric arguments must be positive")
    started = time.time()
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = [pool.submit(run_worker, wid, args.logical_units, args.workers,
                               args.samples_per_worker) for wid in range(args.workers)]
        results = sorted((f.result() for f in futures), key=lambda x: x["worker_id"])
    cursor = 0
    for item in results:
        if item["start_inclusive"] != cursor:
            raise RuntimeError("worker ranges contain a gap or overlap")
        cursor = item["stop_exclusive"]
    if cursor != args.logical_units or len(results) != args.workers:
        raise RuntimeError("worker ranges do not cover the complete logical space")
    report = {
        "engine": "Ashlynn NSIS / M-311 deterministic logical worker dispatcher",
        "logical_units": args.logical_units,
        "workers": args.workers,
        "execution_model": "concurrent logical worker threads on one CI runner",
        "logical_units_per_worker": args.logical_units // args.workers,
        "sampled_units_checked": sum(x["sampled_units_checked"] for x in results),
        "partition_status": "PASS: disjoint, gap-free, complete coverage",
        "worker_results": results,
        "elapsed_seconds": round(time.time() - started, 6),
        "scope": [
            "77 trillion is a virtual logical address space partitioned deterministically; it was not exhaustively enumerated.",
            "This run validates allocation and dispatch, not 77 trillion M-311 solves.",
            "Mathematical/runtime correctness is checked by separate Lean and M-311 conformance jobs."
        ],
    }
    args.ledger.parent.mkdir(parents=True, exist_ok=True)
    args.ledger.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({k: v for k, v in report.items() if k != "worker_results"}, indent=2))
    print(f"workers_passed={len(results)}")
    print(f"ledger={args.ledger}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
