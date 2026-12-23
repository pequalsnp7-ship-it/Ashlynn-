#!/usr/bin/env python3
"""Reproducible full-round SHA-256d Bitcoin-header benchmark.

This is a scheduler-only negative control, not a cryptanalytic shortcut.
The M-311 lane order partitions the 32-bit nonce domain by nonce % lanes
and traverses those lanes in a seed-derived rotation. The configuration
supports 1,000 execution lanes and a symbolic 77-trillion-agent logical
population descriptor; the latter is metadata, NOT 77 trillion running
processes or additional hash capacity. Every candidate is hashed by
Python's hashlib (OpenSSL-backed SHA-256), twice, over the exact 80-byte
Bitcoin header.

No RPC calls, credentials, block construction, or network submissions occur.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from typing import Iterator

NONCE_SPACE = 1 << 32
DEFAULT_LANES = 1000
DEFAULT_LOGICAL_AGENTS = 77_000_000_000_000
GENESIS_HEADER = bytes.fromhex(
    "01000000" + "00" * 32 +
    "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a" +
    "29ab5f49" + "ffff001d" + "1dac2b7c"
)
GENESIS_HASH = "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f"


def sha256d(header: bytes) -> bytes:
    if len(header) != 80:
        raise ValueError("Bitcoin block header must be exactly 80 bytes")
    return hashlib.sha256(hashlib.sha256(header).digest()).digest()


def display_hash(digest: bytes) -> str:
    return digest[::-1].hex()


def compact_to_target(bits: bytes) -> int:
    if len(bits) != 4:
        raise ValueError("nBits must be four little-endian bytes")
    compact = int.from_bytes(bits, "little")
    exponent = compact >> 24
    mantissa = compact & 0x007fffff
    negative = bool(compact & 0x00800000)
    if negative or mantissa == 0 or exponent > 34:
        raise ValueError("invalid compact target")
    if exponent <= 3:
        target = mantissa >> (8 * (3 - exponent))
    else:
        target = mantissa << (8 * (exponent - 3))
    if target <= 0 or target >= (1 << 256):
        raise ValueError("compact target overflows uint256")
    return target


def nonce_order(domain_size: int, lanes: int, seed: int) -> Iterator[int]:
    """Visit each nonce once, grouped by its modulo-lane owner."""
    if domain_size <= 0 or lanes <= 0:
        raise ValueError("domain_size and lanes must be positive")
    rotation = seed % lanes
    lane_order = [(rotation + i) % lanes for i in range(lanes)]
    for offset in range((domain_size + lanes - 1) // lanes):
        for lane in lane_order:
            nonce = offset * lanes + lane
            if nonce < domain_size:
                yield nonce


def set_nonce(header: bytes, nonce: int) -> bytes:
    if len(header) != 80 or not 0 <= nonce < NONCE_SPACE:
        raise ValueError("expected an 80-byte header and uint32 nonce")
    return header[:76] + nonce.to_bytes(4, "little")


def benchmark(header: bytes, budget: int, lanes: int, seed: int, logical_agents: int = DEFAULT_LOGICAL_AGENTS) -> dict:
    if len(header) != 80:
        raise ValueError("header must be exactly 80 bytes")
    if budget < 0:
        raise ValueError("budget must be nonnegative")
    if logical_agents <= 0:
        raise ValueError("logical_agents must be positive")
    target = compact_to_target(header[72:76])
    methods = {
        "baseline_sequential": iter(range(min(budget, NONCE_SPACE))),
        "m311_modulo_lane_order": nonce_order(NONCE_SPACE, lanes, seed),
    }
    results = {}
    for name, nonces in methods.items():
        evaluated = 0
        hit = None
        for nonce in nonces:
            if evaluated >= min(budget, NONCE_SPACE):
                break
            digest = sha256d(set_nonce(header, nonce))
            evaluated += 1
            if int.from_bytes(digest, "little") <= target:
                hit = {"nonce": nonce, "hash": display_hash(digest)}
                break
        results[name] = {"evaluations": evaluated, "hit": hit}
    return {
        "mode": "full_round_sha256d_scheduler_negative_control",
        "target": hex(target),
        "budget": min(budget, NONCE_SPACE),
        "lanes": lanes,
        "logical_agents": logical_agents,
        "logical_agents_are_symbolic": True,
        "seed": seed,
        "results": results,
        "interpretation": (
            "A lane-order difference is not a cryptanalytic advantage. "
            "Compare many blinded templates; count full SHA-256d evaluations."
        ),
    }


REAL_MAINNET_981306_HEADER = bytes.fromhex(
    "0060d43e"
    "762a66dd875e467d98f5cb95c308c55c1bc93ef9601a01000000000000000000"
    "5760aad36786e10ae3909a58a7c1abe91c6acc84e875cf4e3d667c577ad1d55e"
    "4cbf2b6b" "09170217" "a3e93e6e"
)
REAL_MAINNET_981306_HASH = (
    "00000000000000000001fa3b0a4334ea45c8e36c41a14fa662c7e77cbc9345ef"
)
REAL_MAINNET_981307_HEADER = bytes.fromhex(
    "00c01520"
    "ef4593bc7ce7c762a64fa1416ce3c845ea34430a3bfa01000000000000000000"
    "76ab3a56f588a3cb5e20370340ab8f08acfbb3643073f48b1247e60dac83eace"
    "49c02b6b" "09170217" "92d40638"
)
REAL_MAINNET_981307_HASH = (
    "000000000000000000003444ecf96dda0ea9ca487825b6003a98126265d94a75"
)


def self_test() -> None:
    # Historical known-answer remains a primitive regression only.
    genesis_digest = sha256d(GENESIS_HEADER)
    assert display_hash(genesis_digest) == GENESIS_HASH
    assert int.from_bytes(genesis_digest, "little") <= compact_to_target(GENESIS_HEADER[72:76])

    # Real, independently indexed Mainnet block 981306 (not a synthetic header).
    assert len(REAL_MAINNET_981306_HEADER) == 80
    real_digest = sha256d(REAL_MAINNET_981306_HEADER)
    assert display_hash(real_digest) == REAL_MAINNET_981306_HASH
    assert int.from_bytes(real_digest, "little") <= compact_to_target(
        REAL_MAINNET_981306_HEADER[72:76]
    )

    # Adjacent real Mainnet block 981307, independently reconstructed header.
    assert len(REAL_MAINNET_981307_HEADER) == 80
    real_digest_307 = sha256d(REAL_MAINNET_981307_HEADER)
    assert display_hash(real_digest_307) == REAL_MAINNET_981307_HASH
    assert int.from_bytes(real_digest_307, "little") <= compact_to_target(
        REAL_MAINNET_981307_HEADER[72:76]
    )

    for size, lanes in ((1, 1), (17, 4), (64, 7), (257, 32)):
        order = list(nonce_order(size, lanes, seed=19))
        assert len(order) == size
        assert len(set(order)) == size
        assert sorted(order) == list(range(size))

    # Equal-budget full-round test on the real Mainnet 981306 header/target.
    # This measures ordering only; it deliberately does not claim acceleration.
    trial = benchmark(REAL_MAINNET_981306_HEADER, budget=100_000, lanes=DEFAULT_LANES, seed=37)
    baseline = trial["results"]["baseline_sequential"]
    m311 = trial["results"]["m311_modulo_lane_order"]
    assert baseline["evaluations"] == 100_000 and baseline["hit"] is None
    assert m311["evaluations"] == 100_000 and m311["hit"] is None

    print(json.dumps({
        "self_test": "PASS",
        "genesis_hash": display_hash(genesis_digest),
        "mainnet_block_height": 981306,
        "mainnet_block_hash": display_hash(real_digest),
        "mainnet_block_header_meets_its_compact_target": True,
        "second_mainnet_block_height": 981307,
        "second_mainnet_block_hash": display_hash(real_digest_307),
        "lane_order_bijection_tests": 4,
        "configured_execution_lanes": DEFAULT_LANES,
        "symbolic_logical_agents": DEFAULT_LOGICAL_AGENTS,
        "logical_agents_are_running_processes": False,
        "real_mainnet_equal_budget_full_round_hashes": 200000,
        "real_mainnet_equal_budget_result": trial["results"],
    }, indent=2))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--header-hex", help="exact 80-byte header hex; nonce is replaced")
    parser.add_argument("--budget", type=int, default=100000)
    parser.add_argument("--lanes", type=int, default=DEFAULT_LANES)
    parser.add_argument("--logical-agents", type=int, default=DEFAULT_LOGICAL_AGENTS,
                        help="symbolic population capacity metadata; does not spawn agents")
    parser.add_argument("--seed", type=int, default=0)
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return
    if not args.header_hex:
        parser.error("provide --header-hex or use --self-test")
    try:
        header = bytes.fromhex(args.header_hex)
        print(json.dumps(benchmark(header, args.budget, args.lanes, args.seed, args.logical_agents), indent=2))
    except ValueError as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
