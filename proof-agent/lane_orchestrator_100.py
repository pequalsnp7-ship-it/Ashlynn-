#!/usr/bin/env python3
"""100-lane M-311 proof/falsification dispatcher.

Workers are untrusted proposers. A lane is never promoted unless its candidate
passes BOTH the configured comparator and the independent safe verifier.
Without worker/comparator/verifier commands this program only writes a manifest
and an honest NOT_CONFIGURED dispatch report; it does not claim execution.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import os
import shlex
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

LANE_BANDS = (
    (1, 25, "algebra_contraction", "lean_subgoal"),
    (26, 45, "loss_bounds", "lean_inequality"),
    (46, 65, "counterexample_hunt", "falsifier"),
    (66, 85, "grid_contingency", "sim_sweep"),
    (86, 95, "red_team_audit", "loophole_check"),
    (96, 100, "synthesis_ledger", "radar_merge"),
)
TARGET = "AshlynnNSIS.Grid.Loss.total_loss_nonincreasing_on_cohesive_manifold"
PLACEHOLDERS = ("{lane_json}", "{workdir}", "{repo_root}", "{candidate}", "{lane_id}")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def atomic_write(path: Path, data: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = path.with_suffix(path.suffix + ".tmp")
    temp.write_text(data, encoding="utf-8")
    os.replace(temp, path)


def build_manifest(target: str) -> list[dict[str, Any]]:
    lanes: list[dict[str, Any]] = []
    for start, end, angle, kind in LANE_BANDS:
        for lane_no in range(start, end + 1):
            lanes.append({
                "lane": f"L{lane_no:03d}",
                "lane_number": lane_no,
                "angle": angle,
                "kind": kind,
                "target": target,
                "trust_tier": "untrusted_proposer",
                "seed": 1000 + lane_no,
            })
    if len(lanes) != 100 or len({x["lane"] for x in lanes}) != 100:
        raise RuntimeError("lane partition must contain exactly 100 unique lanes")
    return lanes


def command_argv(template: str, values: dict[str, str]) -> list[str]:
    # No shell is used: substitutions remain individual argv tokens.
    argv = shlex.split(template)
    if not argv:
        raise ValueError("configured command cannot be empty")
    return [part.format(**values) for part in argv]


def run_command(
    template: str,
    values: dict[str, str],
    *,
    cwd: Path,
    timeout_s: int,
    log_path: Path,
) -> dict[str, Any]:
    argv = command_argv(template, values)
    started = time.monotonic()
    try:
        completed = subprocess.run(
            argv, cwd=cwd, text=True, stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT, timeout=timeout_s, check=False,
            env={**os.environ, "M311_LANE_ID": values["lane_id"]},
        )
        output = completed.stdout or ""
        atomic_write(log_path, output)
        return {
            "argv": argv,
            "exit_code": completed.returncode,
            "timed_out": False,
            "elapsed_s": round(time.monotonic() - started, 4),
            "log": str(log_path),
            "output_tail": output[-4000:],
        }
    except subprocess.TimeoutExpired as exc:
        output = exc.stdout or ""
        if isinstance(output, bytes):
            output = output.decode("utf-8", errors="replace")
        atomic_write(log_path, str(output) + "\n[TIMEOUT]")
        return {
            "argv": argv, "exit_code": None, "timed_out": True,
            "elapsed_s": round(time.monotonic() - started, 4),
            "log": str(log_path), "output_tail": str(output)[-4000:],
        }
    except OSError as exc:
        atomic_write(log_path, f"[EXECUTION ERROR] {exc}\n")
        return {
            "argv": argv, "exit_code": None, "timed_out": False,
            "elapsed_s": round(time.monotonic() - started, 4),
            "log": str(log_path), "output_tail": str(exc),
        }


def execute_lane(
    lane: dict[str, Any],
    *,
    run_dir: Path,
    repo_root: Path,
    worker_command: str | None,
    comparator_command: str | None,
    verifier_command: str | None,
    timeout_s: int,
) -> dict[str, Any]:
    started = time.monotonic()
    lane_dir = run_dir / "work" / lane["lane"]
    lane_dir.mkdir(parents=True, exist_ok=False)
    lane_json = lane_dir / "lane.json"
    candidate = lane_dir / "candidate.lean"
    atomic_write(lane_json, json.dumps(lane, sort_keys=True, indent=2) + "\n")
    values = {
        "lane_json": str(lane_json.resolve()),
        "workdir": str(lane_dir.resolve()),
        "repo_root": str(repo_root.resolve()),
        "candidate": str(candidate.resolve()),
        "lane_id": lane["lane"],
    }
    result: dict[str, Any] = {
        "lane": lane["lane"], "angle": lane["angle"], "kind": lane["kind"],
        "trust_tier": lane["trust_tier"], "status": "NOT_CONFIGURED",
        "promoted_to_judge": False, "candidate": str(candidate),
    }
    if worker_command is None:
        result["detail"] = "No worker command configured; lane was manifested, not executed."
        result["elapsed_s"] = round(time.monotonic() - started, 4)
        return result

    worker = run_command(
        worker_command, values, cwd=repo_root, timeout_s=timeout_s,
        log_path=lane_dir / "worker.log",
    )
    result["worker"] = worker
    if worker["timed_out"]:
        result["status"] = "WORKER_TIMEOUT"
    elif worker["exit_code"] != 0:
        result["status"] = "WORKER_FAILED"
    elif not candidate.is_file():
        result["status"] = "NO_CANDIDATE"
        result["detail"] = "Worker exited zero but did not produce candidate.lean."
    elif comparator_command is None or verifier_command is None:
        result["status"] = "AWAITING_GATES"
        result["detail"] = "Candidate exists, but comparator and independent verifier are not both configured."
    else:
        comparator = run_command(
            comparator_command, values, cwd=repo_root, timeout_s=timeout_s,
            log_path=lane_dir / "comparator.log",
        )
        result["comparator"] = comparator
        if comparator["timed_out"] or comparator["exit_code"] != 0:
            result["status"] = "COMPARATOR_REJECTED"
        else:
            verifier = run_command(
                verifier_command, values, cwd=repo_root, timeout_s=timeout_s,
                log_path=lane_dir / "safe_verify.log",
            )
            result["verifier"] = verifier
            if verifier["timed_out"] or verifier["exit_code"] != 0:
                result["status"] = "VERIFIER_REJECTED"
            else:
                result["status"] = "GATES_PASSED"
                result["promoted_to_judge"] = True
                result["candidate_sha256"] = sha256_file(candidate)
    result["elapsed_s"] = round(time.monotonic() - started, 4)
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo-root", type=Path, default=Path.cwd())
    parser.add_argument("--artifacts", type=Path, default=Path("artifacts/m311_lanes"))
    parser.add_argument("--target", default=TARGET)
    parser.add_argument("--workers", type=int, default=16)
    parser.add_argument("--timeout", type=int, default=900)
    parser.add_argument("--worker-command", help="argv template; must write {candidate}")
    parser.add_argument("--comparator-command", help="argv template; must validate {candidate}")
    parser.add_argument("--verifier-command", help="argv template; must run safe_verify --disallow-partial on {candidate}")
    args = parser.parse_args()

    if not 1 <= args.workers <= 100:
        parser.error("--workers must be between 1 and 100")
    if args.timeout < 1:
        parser.error("--timeout must be positive")
    if bool(args.comparator_command) != bool(args.verifier_command):
        parser.error("comparator and verifier must be configured together")
    repo_root = args.repo_root.resolve()
    if not repo_root.is_dir():
        parser.error(f"repo root does not exist: {repo_root}")

    lanes = build_manifest(args.target)
    manifest_text = "".join(json.dumps(row, sort_keys=True) + "\n" for row in lanes)
    manifest_hash = hashlib.sha256(manifest_text.encode()).hexdigest()
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    run_id = f"{stamp}-{manifest_hash[:12]}"
    run_dir = args.artifacts.resolve() / run_id
    run_dir.mkdir(parents=True, exist_ok=False)
    manifest_path = run_dir / "manifest.jsonl"
    atomic_write(manifest_path, manifest_text)

    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = [
            pool.submit(
                execute_lane, lane, run_dir=run_dir, repo_root=repo_root,
                worker_command=args.worker_command,
                comparator_command=args.comparator_command,
                verifier_command=args.verifier_command,
                timeout_s=args.timeout,
            )
            for lane in lanes
        ]
        results = [future.result() for future in futures]

    counts: dict[str, int] = {}
    for row in results:
        counts[row["status"]] = counts.get(row["status"], 0) + 1
    summary = {
        "schema_version": 1,
        "run_id": run_id,
        "target": args.target,
        "manifest": str(manifest_path),
        "manifest_sha256": manifest_hash,
        "lane_count": len(results),
        "worker_limit": args.workers,
        "timeout_s": args.timeout,
        "commands_configured": {
            "worker": bool(args.worker_command),
            "comparator": bool(args.comparator_command),
            "safe_verify_disallow_partial": bool(args.verifier_command),
        },
        "status_counts": counts,
        "promoted_count": sum(bool(row["promoted_to_judge"]) for row in results),
        "results": results,
        "interpretation": (
            "Dispatch metadata only; this report is not a theorem proof. "
            "Only GATES_PASSED means the configured comparator and verifier both exited zero."
        ),
    }
    report_path = run_dir / "dispatch.json"
    atomic_write(report_path, json.dumps(summary, indent=2, sort_keys=True) + "\n")
    print(json.dumps({
        "run_id": run_id, "lanes": len(results), "status_counts": counts,
        "promoted": summary["promoted_count"], "manifest": str(manifest_path),
        "report": str(report_path),
    }, indent=2))
    return 0 if all(row["status"] in {"GATES_PASSED", "NOT_CONFIGURED"} for row in results) else 2


if __name__ == "__main__":
    sys.exit(main())
