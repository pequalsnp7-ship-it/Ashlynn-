#!/usr/bin/env python3
"""
Paired SHA256d throughput benchmark: conventional vs M-311 lane allocation.

Both arms hash the exact same distinct 80-byte header candidates, using the
same hashlib SHA256d implementation, process count, and total work. Only the
nonce-to-worker allocation differs. This measures scheduling throughput, not
a change in SHA256d probability or a polynomial-time algorithm.

Run locally on the target device. For meaningful results use >=30 trials,
close background apps, keep power/thermal conditions stable, and retain JSON.
"""
import argparse
import hashlib
import json
import math
import os
import random
import statistics
import struct
import time
from concurrent.futures import ProcessPoolExecutor


def sha256d(data):
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def scan_contiguous(args):
    prefix, start_nonce, count = args
    checksum = 0
    for nonce in range(start_nonce, start_nonce + count):
        d = sha256d(prefix + struct.pack("<I", nonce))
        checksum ^= int.from_bytes(d[:8], "little")
    return count, checksum


def scan_lanes(args):
    prefix, base_nonce, count, lane_count, worker_index, worker_count = args
    checksum = 0
    local_count = 0
    # Logical lane k owns offsets k, k+lane_count, ...
    for lane in range(worker_index, lane_count, worker_count):
        offset = lane
        while offset < count:
            d = sha256d(prefix + struct.pack("<I", base_nonce + offset))
            checksum ^= int.from_bytes(d[:8], "little")
            local_count += 1
            offset += lane_count
    return local_count, checksum


def run_arm(executor, mode, prefix, total_hashes, workers, agents):
    base_nonce = 0
    per_worker = [total_hashes // workers] * workers
    for i in range(total_hashes % workers):
        per_worker[i] += 1
    if mode == "baseline":
        tasks = []
        cursor = base_nonce
        for n in per_worker:
            tasks.append((prefix, cursor, n))
            cursor += n
        fn = scan_contiguous
    else:
        tasks = [
            (prefix, base_nonce, total_hashes, agents, w, workers)
            for w in range(workers)
        ]
        fn = scan_lanes
    started = time.perf_counter()
    results = list(executor.map(fn, tasks))
    elapsed = time.perf_counter() - started
    count = sum(x[0] for x in results)
    checksum = 0
    for _, value in results:
        checksum ^= value
    if count != total_hashes:
        raise RuntimeError(f"coverage mismatch: {count} != {total_hashes}")
    return {
        "mode": mode,
        "hashes": count,
        "elapsed_seconds": elapsed,
        "hashes_per_second": count / elapsed,
        "checksum": f"{checksum:016x}",
    }


def bootstrap_ci(values, samples=10000, seed=311):
    rng = random.Random(seed)
    means = []
    n = len(values)
    for _ in range(samples):
        means.append(statistics.mean(values[rng.randrange(n)] for _ in range(n)))
    means.sort()
    return means[int(0.025 * samples)], means[int(0.975 * samples)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--trials", type=int, default=30)
    ap.add_argument("--hashes", type=int, default=250000)
    ap.add_argument("--workers", type=int, default=os.cpu_count() or 1)
    ap.add_argument("--agents", type=int, default=1000)
    ap.add_argument("--output", default="m311_paired_benchmark.json")
    args = ap.parse_args()
    if args.trials < 2 or args.hashes < 1 or args.workers < 1:
        ap.error("trials >=2, hashes >=1, and workers >=1 are required")
    if not 1 <= args.agents <= 1000:
        ap.error("agents must be 1..1000")
    # Fixed 76-byte header prefix; nonce is the final 4 bytes.
    prefix = hashlib.sha256(b"ASHLYNN-M311-PAIRED-BENCH-SEED-311").digest()
    prefix = (prefix * 3)[:76]
    rng = random.Random(20261209)
    pairs = []
    ratios = []
    print("Paired benchmark: same candidate count, same SHA256d, same workers")
    print("hashes/trial =", args.hashes, "workers =", args.workers,
          "logical_lanes =", args.agents, "trials =", args.trials, flush=True)
    with ProcessPoolExecutor(max_workers=args.workers) as executor:
        # Warm both arms once; warm-up is excluded from the recorded trials.
        run_arm(executor, "baseline", prefix, min(args.hashes, 10000),
                args.workers, args.agents)
        run_arm(executor, "m311", prefix, min(args.hashes, 10000),
                args.workers, args.agents)
        for trial in range(args.trials):
            order = ["baseline", "m311"]
            rng.shuffle(order)
            observed = {}
            for mode in order:
                observed[mode] = run_arm(executor, mode, prefix,
                                         args.hashes, args.workers, args.agents)
            # Pair ratio >1 means M-311 arm had higher measured throughput.
            if observed["m311"]["checksum"] != observed["baseline"]["checksum"]:
                raise RuntimeError("arms hashed different candidate sets")
            ratio = (observed["m311"]["hashes_per_second"] /
                     observed["baseline"]["hashes_per_second"])
            ratios.append(ratio)
            pairs.append({
                "trial": trial + 1,
                "order": order,
                "baseline": observed["baseline"],
                "m311": observed["m311"],
                "throughput_ratio_m311_over_baseline": ratio,
            })
            print(f"trial {trial+1:02d}: baseline "
                  f"{observed['baseline']['hashes_per_second']:.1f} H/s | "
                  f"M-311 {observed['m311']['hashes_per_second']:.1f} H/s | "
                  f"ratio {ratio:.4f}", flush=True)
    log_ratios = [math.log(x) for x in ratios]
    mean_log = statistics.mean(log_ratios)
    ci_low, ci_high = bootstrap_ci(log_ratios)
    summary = {
        "claim_tested": "M-311 lane allocation throughput vs contiguous allocation",
        "same_hash_function": "double SHA-256 via Python hashlib",
        "same_candidate_count_per_arm": args.hashes,
        "workers": args.workers,
        "logical_agents": args.agents,
        "trials": args.trials,
        "geometric_mean_ratio": math.exp(mean_log),
        "bootstrap_95pct_ci_geometric_ratio": [math.exp(ci_low), math.exp(ci_high)],
        "median_ratio": statistics.median(ratios),
        "fraction_of_pairs_m311_faster": sum(x > 1 for x in ratios) / len(ratios),
        "pairs": pairs,
        "interpretation": (
            "A ratio above 1 with a confidence interval wholly above 1 supports "
            "a throughput advantage on this device/configuration only. It does "
            "not show higher probability per hash, a SHA256d shortcut, or "
            "mainnet profitability."
        ),
    }
    with open(args.output, "w", encoding="utf-8") as f:
        json.dump(summary, f, indent=2)
    print("\nGEOMETRIC MEAN M-311 / baseline:", summary["geometric_mean_ratio"])
    print("BOOTSTRAP 95% CI:", summary["bootstrap_95pct_ci_geometric_ratio"])
    print("M-311 faster paired trials:", summary["fraction_of_pairs_m311_faster"])
    print("Saved:", args.output)


if __name__ == "__main__":
    main()
