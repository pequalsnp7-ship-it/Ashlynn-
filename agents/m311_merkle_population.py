#!/usr/bin/env python3
"""Domain-separated Merkle commitments for M-311 logical task manifests.

This commits to materialized records, not to solver correctness or energy savings.
A root over 77T individually materialized leaves still requires O(N) leaf hashing;
virtual ranges are committed as descriptors and must not be misrepresented as
individual agent-state commitments.
"""
from __future__ import annotations
import hashlib
import json
from dataclasses import dataclass
from typing import Iterable, Sequence

def canonical(obj: object) -> bytes:
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode()

def H(tag: bytes, payload: bytes) -> bytes:
    return hashlib.sha256(tag + payload).digest()

def leaf_hash(record: object) -> bytes:
    return H(b"M311\x00LEAF\x00", canonical(record))

def node_hash(left: bytes, right: bytes) -> bytes:
    if len(left) != 32 or len(right) != 32:
        raise ValueError("children must be SHA-256 digests")
    return H(b"M311\x00NODE\x00", left + right)

def empty_root() -> bytes:
    return H(b"M311\x00EMPTY\x00", b"")

@dataclass(frozen=True)
class ProofStep:
    sibling_hex: str
    sibling_is_left: bool

def merkle_root(records: Sequence[object]) -> bytes:
    if not records:
        return empty_root()
    level = [leaf_hash(x) for x in records]
    while len(level) > 1:
        if len(level) & 1:
            level.append(level[-1])  # duplicate last child; verifier mirrors rule
        level = [node_hash(level[i], level[i+1]) for i in range(0, len(level), 2)]
    return level[0]

def merkle_proof(records: Sequence[object], index: int) -> list[ProofStep]:
    if not records or not 0 <= index < len(records):
        raise IndexError("proof index out of range")
    level = [leaf_hash(x) for x in records]
    pos, proof = index, []
    while len(level) > 1:
        if len(level) & 1:
            level.append(level[-1])
        sib = pos ^ 1
        proof.append(ProofStep(level[sib].hex(), sib < pos))
        level = [node_hash(level[i], level[i+1]) for i in range(0, len(level), 2)]
        pos //= 2
    return proof

def verify_proof(record: object, proof: Iterable[ProofStep], root: bytes) -> bool:
    cur = leaf_hash(record)
    for step in proof:
        sibling = bytes.fromhex(step.sibling_hex)
        if len(sibling) != 32:
            return False
        cur = node_hash(sibling, cur) if step.sibling_is_left else node_hash(cur, sibling)
    return cur == root

def virtual_population_manifest(logical_agents: int, shard_size: int, scheduler_version: str) -> dict:
    """Commit compact deterministic shard descriptors, not fabricated per-agent states."""
    if logical_agents < 0 or shard_size <= 0:
        raise ValueError("logical_agents >= 0 and shard_size > 0 required")
    shards = []
    for start in range(0, logical_agents, shard_size):
        stop = min(start + shard_size, logical_agents)
        shards.append({"kind":"virtual_range", "start_inclusive":start,
                      "stop_exclusive":stop, "identity_rule":"agent-id=range-index",
                      "scheduler_version":scheduler_version})
    return {"logical_agents":logical_agents, "shard_size":shard_size,
            "scheduler_version":scheduler_version, "shard_count":len(shards),
            "shard_root":merkle_root(shards).hex(),
            "commitment_semantics":"range descriptors only; no per-agent execution/state attested"}

def self_test() -> None:
    data = [{"id":i,"task":"audit","payload":i%7} for i in range(17)]
    root = merkle_root(data)
    for i, item in enumerate(data):
        assert verify_proof(item, merkle_proof(data, i), root), i
    changed = dict(data[5]); changed["payload"] = 999
    assert not verify_proof(changed, merkle_proof(data, 5), root)
    assert merkle_root([]) == empty_root()
    m = virtual_population_manifest(77_000_000_000_000, 1_000_000_000, "m311-v1")
    assert m["shard_count"] == 77_000
    print(json.dumps({"self_test":"PASS","records":len(data),
                      "root":root.hex(),"tamper_detection":"PASS",
                      "virtual_agents":m["logical_agents"],
                      "descriptor_shards":m["shard_count"],
                      "warning":m["commitment_semantics"]}, indent=2))

if __name__ == "__main__":
    self_test()
