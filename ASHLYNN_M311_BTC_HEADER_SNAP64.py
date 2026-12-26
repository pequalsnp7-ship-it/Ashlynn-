#!/usr/bin/env python3
"""
ASHLYNN NSIS / M-311 — complete Bitcoin header snap validation harness.

This module does NOT invent or implement the missing M-311 step-64 recurrence.
It accepts that recurrence as a callable adapter and repeatedly invokes it with
identical 640-bit Boolean input. Every returned 80-byte header is checked
against a fixed Bitcoin block-template policy and Bitcoin's exact SHA-256d
proof-of-work target.

Bitcoin consensus remains the independent verifier. A deterministic output
is not necessarily a valid proof of work, and a valid header is not necessarily
accepted into the active chain.
Python 3.10+, standard library only.
"""
from __future__ import annotations

import argparse
import hashlib
import importlib
import json
from dataclasses import dataclass
from typing import Callable

HEADER_BYTES = 80
STATE_BITS = 640
STATE_BYTES = 80
DEFAULT_TRIALS = 10_000


def sha256d(data: bytes) -> bytes:
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def decode_compact_target(nbits: int) -> int:
    """Decode Bitcoin's compact target, rejecting negative/zero/overflow values."""
    if not 0 <= nbits <= 0xFFFFFFFF:
        raise ValueError("nBits must be an unsigned 32-bit integer")
    size = nbits >> 24
    word = nbits & 0x007FFFFF
    negative = bool(nbits & 0x00800000)
    if negative:
        raise ValueError("compact target is negative")
    if word == 0:
        raise ValueError("compact target is zero")
    if size <= 3:
        target = word >> (8 * (3 - size))
    else:
        target = word << (8 * (size - 3))
    if target <= 0 or target >= 1 << 256:
        raise ValueError("compact target overflows 256 bits")
    # Bitcoin Core's SetCompact overflow conditions.
    overflow = word != 0 and (
        size > 34 or (word > 0xFF and size > 33) or
        (word > 0xFFFF and size > 32)
    )
    if overflow:
        raise ValueError("compact target overflows Bitcoin's 256-bit range")
    return target


@dataclass(frozen=True)
class BlockHeader:
    version: int
    previous_block_hash: bytes  # 32 wire-order bytes
    merkle_root: bytes          # 32 wire-order bytes
    timestamp: int
    nbits: int
    nonce: int

    def serialize(self) -> bytes:
        if len(self.previous_block_hash) != 32 or len(self.merkle_root) != 32:
            raise ValueError("previous hash and Merkle root must each be 32 bytes")
        for name, value in (("version", self.version), ("timestamp", self.timestamp),
                            ("nBits", self.nbits), ("nonce", self.nonce)):
            if not 0 <= value <= 0xFFFFFFFF:
                raise ValueError(f"{name} must be an unsigned 32-bit integer")
        raw = (
            self.version.to_bytes(4, "little") +
            self.previous_block_hash +
            self.merkle_root +
            self.timestamp.to_bytes(4, "little") +
            self.nbits.to_bytes(4, "little") +
            self.nonce.to_bytes(4, "little")
        )
        if len(raw) != HEADER_BYTES:
            raise AssertionError("serialized Bitcoin header is not 80 bytes")
        return raw

    @classmethod
    def parse(cls, raw: bytes) -> "BlockHeader":
        if len(raw) != HEADER_BYTES:
            raise ValueError("Bitcoin block header must be exactly 80 bytes")
        return cls(
            version=int.from_bytes(raw[0:4], "little"),
            previous_block_hash=raw[4:36],
            merkle_root=raw[36:68],
            timestamp=int.from_bytes(raw[68:72], "little"),
            nbits=int.from_bytes(raw[72:76], "little"),
            nonce=int.from_bytes(raw[76:80], "little"),
        )


@dataclass(frozen=True)
class HeaderPolicy:
    """Fields bound to the selected block template plus permitted time window."""
    version: int
    previous_block_hash: bytes
    merkle_root: bytes
    nbits: int
    min_timestamp: int
    max_timestamp: int

    def validate(self, header: BlockHeader) -> None:
        if header.version != self.version:
            raise ValueError("snap output version differs from the selected template")
        if header.previous_block_hash != self.previous_block_hash:
            raise ValueError("snap output previous-block hash differs from current parent")
        if header.merkle_root != self.merkle_root:
            raise ValueError("snap output Merkle root differs from selected transactions")
        if header.nbits != self.nbits:
            raise ValueError("snap output nBits differs from network/template target")
        if not self.min_timestamp <= header.timestamp <= self.max_timestamp:
            raise ValueError("snap output timestamp is outside the permitted template window")
        decode_compact_target(header.nbits)


SnapFunction = Callable[[bytes], bytes]


def check_header_pow(raw_header: bytes) -> dict:
    header = BlockHeader.parse(raw_header)
    target = decode_compact_target(header.nbits)
    digest = sha256d(raw_header)
    # Bitcoin interprets the raw digest as a little-endian integer for PoW.
    hash_integer = int.from_bytes(digest, "little")
    return {
        "pow_valid": hash_integer <= target,
        "header_hash": digest[::-1].hex(),
        "hash_integer_hex": f"{hash_integer:064x}",
        "target_hex": f"{target:064x}",
        "nBits": f"{header.nbits:08x}",
    }


def run_determinism_trials(
    snap64: SnapFunction,
    boolean_state: bytes,
    policy: HeaderPolicy,
    trials: int = DEFAULT_TRIALS,
) -> dict:
    """Invoke the same step-64 adapter on identical input and compare all 640 bits."""
    if len(boolean_state) != STATE_BYTES:
        raise ValueError("M-311 input must be exactly 640 Boolean bits (80 bytes)")
    if trials < 1:
        raise ValueError("trials must be positive")

    first: bytes | None = None
    identical = True
    calls = 0
    for _ in range(trials):
        candidate = snap64(bytes(boolean_state))
        calls += 1
        if not isinstance(candidate, (bytes, bytearray)) or len(candidate) != HEADER_BYTES:
            raise ValueError("step-64 adapter must return exactly one serialized 80-byte header")
        candidate = bytes(candidate)
        parsed = BlockHeader.parse(candidate)
        policy.validate(parsed)
        if first is None:
            first = candidate
        elif candidate != first:
            identical = False

    assert first is not None
    pow_result = check_header_pow(first)
    return {
        "status": "completed",
        "trials": calls,
        "identical_input_each_trial": True,
        "all_640_output_bits_identical": identical,
        "deterministic_for_this_fixed_input": identical,
        "serialized_header_bytes": len(first),
        "serialized_header_hex": first.hex(),
        "header_fields": {
            "version": BlockHeader.parse(first).version,
            "previous_block_hash_wire_hex": BlockHeader.parse(first).previous_block_hash.hex(),
            "merkle_root_wire_hex": BlockHeader.parse(first).merkle_root.hex(),
            "timestamp": BlockHeader.parse(first).timestamp,
            "nBits": f"{BlockHeader.parse(first).nbits:08x}",
            "nonce": BlockHeader.parse(first).nonce,
        },
        **pow_result,
        "interpretation": (
            "repeatability only; PoW validity is reported separately. "
            "Node acceptance and active-chain inclusion require Bitcoin Core."
        ),
    }


def load_snap(spec: str) -> SnapFunction:
    """Load an adapter as 'python.module:function_name'."""
    if ":" not in spec:
        raise ValueError("adapter must use python.module:function_name syntax")
    module_name, function_name = spec.split(":", 1)
    function = getattr(importlib.import_module(module_name), function_name)
    if not callable(function):
        raise TypeError("configured step-64 adapter is not callable")
    return function


def self_test() -> None:
    # Bitcoin genesis header: serialization, parsing, SHA-256d and compact target.
    genesis_hex = (
        "01000000"
        "0000000000000000000000000000000000000000000000000000000000000000"
        "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a"
        "29ab5f49"
        "ffff001d"
        "1dac2b7c"
    )
    genesis = bytes.fromhex(genesis_hex)
    assert len(genesis) == HEADER_BYTES
    parsed = BlockHeader.parse(genesis)
    assert parsed.serialize() == genesis
    assert decode_compact_target(parsed.nbits) == 0xFFFF << (8 * (0x1D - 3))
    genesis_pow = check_header_pow(genesis)
    assert genesis_pow["pow_valid"]
    assert genesis_pow["header_hash"] == (
        "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f"
    )

    # Harness plumbing test only: deterministic fixture adapter, NOT M-311 step 64.
    fixture = BlockHeader(
        version=parsed.version,
        previous_block_hash=parsed.previous_block_hash,
        merkle_root=parsed.merkle_root,
        timestamp=parsed.timestamp,
        nbits=parsed.nbits,
        nonce=parsed.nonce,
    ).serialize()
    policy = HeaderPolicy(
        version=parsed.version,
        previous_block_hash=parsed.previous_block_hash,
        merkle_root=parsed.merkle_root,
        nbits=parsed.nbits,
        min_timestamp=parsed.timestamp,
        max_timestamp=parsed.timestamp,
    )
    result = run_determinism_trials(lambda _state: fixture, bytes(STATE_BYTES), policy, 10_000)
    assert result["trials"] == 10_000
    assert result["all_640_output_bits_identical"]
    assert result["pow_valid"]
    print("PASS: 80-byte header round trip; genesis SHA-256d; compact target; 10,000 repeatability calls.")
    print("LIMIT: fixture adapter only. This does not implement or verify the M-311 step-64 recurrence.")


def main() -> int:
    parser = argparse.ArgumentParser(description="M-311 full Bitcoin header snap64 validation")
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--adapter", help="actual step-64 adapter as python.module:function_name")
    parser.add_argument("--state-hex", help="exact 80-byte/640-bit Boolean state")
    parser.add_argument("--template-header-hex", help="80-byte Bitcoin template header")
    parser.add_argument("--min-time", type=int)
    parser.add_argument("--max-time", type=int)
    parser.add_argument("--trials", type=int, default=DEFAULT_TRIALS)
    args = parser.parse_args()

    if args.self_test:
        self_test()
        return 0
    if not all((args.adapter, args.state_hex, args.template_header_hex)):
        parser.error("production validation requires --adapter, --state-hex and --template-header-hex")
    template = BlockHeader.parse(bytes.fromhex(args.template_header_hex))
    min_time = template.timestamp if args.min_time is None else args.min_time
    max_time = template.timestamp if args.max_time is None else args.max_time
    policy = HeaderPolicy(
        template.version, template.previous_block_hash, template.merkle_root,
        template.nbits, min_time, max_time,
    )
    result = run_determinism_trials(
        load_snap(args.adapter), bytes.fromhex(args.state_hex), policy, args.trials
    )
    print(json.dumps(result, indent=2, sort_keys=True))
    return 0 if result["all_640_output_bits_identical"] else 2


if __name__ == "__main__":
    raise SystemExit(main())
