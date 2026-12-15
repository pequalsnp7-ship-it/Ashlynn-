#!/usr/bin/env python3
"""Create, upgrade, and verify OpenTimestamps proofs for an M-311 Git commit.

The timestamped JSON is a commitment record for an exact Git commit. OpenTimestamps
submits only the record's digest to calendar servers; source files are not uploaded.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import subprocess
from pathlib import Path


def git(repo: Path, *args: str) -> str:
    return subprocess.check_output(["git", "-C", str(repo), *args], text=True).strip()


def safe_commit(value: str) -> str:
    if not re.fullmatch(r"[0-9a-f]{40}", value):
        raise SystemExit("Expected a full 40-character Git commit SHA.")
    return value


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("operation", choices=("stamp", "upgrade", "verify"))
    parser.add_argument("--repo", default=".")
    parser.add_argument("--commit", help="Full commit SHA; defaults to checked-out HEAD.")
    parser.add_argument("--output-dir", default="proofs/opentimestamps")
    args = parser.parse_args()

    repo = Path(args.repo).resolve()
    out = (repo / args.output_dir).resolve()
    out.mkdir(parents=True, exist_ok=True)

    if args.operation == "stamp":
        commit = safe_commit(args.commit or git(repo, "rev-parse", "HEAD"))
        tree = git(repo, "rev-parse", f"{commit}^{{tree}}")
        committed_at = git(repo, "show", "-s", "--format=%cI", commit)
        record = {
            "format": "ashlynn-nsis-m311-opentimestamps-v1",
            "purpose": "Bitcoin-anchored proof of existence for an exact Git commit",
            "repository": "https://github.com/pequalsnp7-ship-it/Ashlynn-",
            "git_commit": commit,
            "git_tree": tree,
            "git_commit_time_metadata": committed_at,
            "ref": __import__("os").environ.get("TARGET_REF", ""),
            "github_run_id": __import__("os").environ.get("GITHUB_RUN_ID", ""),
            "timestamp_protocol": "OpenTimestamps",
            "timestamp_notary": "Bitcoin blockchain",
            "scope_note": (
                "This proves the committed record existed no later than its Bitcoin "
                "attestation. It does not prove authorship, ownership, correctness, "
                "novelty, or the truth of any mathematical claim."
            ),
        }
        manifest = out / f"{commit}.json"
        manifest.write_text(json.dumps(record, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        subprocess.run(["ots", "stamp", str(manifest)], check=True)
        proof = Path(str(manifest) + ".ots")
        if not proof.is_file():
            raise SystemExit("ots stamp returned without creating the expected .ots proof.")
        print(f"MANIFEST={manifest}")
        print(f"PROOF={proof}")
        print("STATUS=submitted; Bitcoin confirmation may still be pending")
        return 0

    commit = safe_commit(args.commit or git(repo, "rev-parse", "HEAD"))
    manifest = out / f"{commit}.json"
    proof = Path(str(manifest) + ".ots")
    if not manifest.is_file() or not proof.is_file():
        raise SystemExit(f"Missing manifest/proof pair for {commit} in {out}")
    if args.operation == "upgrade":
        subprocess.run(["ots", "upgrade", str(proof)], check=True)
        print(f"UPGRADED_PROOF={proof}")
        return 0
    subprocess.run(["ots", "verify", str(proof)], check=True)
    print(f"VERIFIED_PROOF={proof}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
