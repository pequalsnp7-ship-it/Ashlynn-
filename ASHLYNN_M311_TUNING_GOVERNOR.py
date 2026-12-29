#!/usr/bin/env python3
"""M-311 header proposal boundary and three-acceptance Bitcoin mainnet governor.

This module deliberately separates:
  1) an M-311 tuning state (exactly 640 Boolean header coordinates),
  2) deterministic header serialization,
  3) independent SHA256d/target verification, and
  4) node acceptance plus active-chain confirmation.

It does NOT invent the missing Entry11 rotor recurrence, predict SHA256d
preimages, enumerate nonces, or claim a polynomial-time mining algorithm.
A caller must supply the 640 coordinates produced by its actual M-311 tuner.
"""
from __future__ import annotations

import hashlib
import json
import os
import struct
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Iterable, Sequence


def sha256d(data: bytes) -> bytes:
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def compact_target(bits_hex: str) -> int:
    if len(bits_hex) != 8:
        raise ValueError("nBits must be exactly four bytes")
    bits = int(bits_hex, 16)
    exponent, mantissa = bits >> 24, bits & 0x007fffff
    if bits & 0x00800000 or mantissa == 0:
        raise ValueError("negative or zero compact target")
    target = (mantissa << (8 * (exponent - 3))
              if exponent >= 3 else mantissa >> (8 * (3 - exponent)))
    if target <= 0 or target >= 1 << 256:
        raise ValueError("compact target out of range")
    # Reject non-canonical compact encodings.
    size = (target.bit_length() + 7) // 8
    canonical = ((target >> (8 * (size - 3))) if size > 3
                 else (target << (8 * (3 - size))))
    canonical = (size << 24) | (canonical & 0x007fffff)
    if canonical != bits:
        raise ValueError("non-canonical compact target")
    return target


@dataclass(frozen=True)
class TuningState:
    """A complete M-311 output state, not an arbitrary nonce suggestion."""
    header_coordinates: tuple[bool, ...]
    cycle: int
    channel: int = 37

    def __post_init__(self) -> None:
        if len(self.header_coordinates) != 640:
            raise ValueError("M-311 header state must contain exactly 640 Boolean coordinates")
        if any(type(bit) is not bool for bit in self.header_coordinates):
            raise TypeError("header coordinates must be Boolean")
        if self.cycle < 0:
            raise ValueError("cycle must be non-negative")
        if self.channel != 37:
            raise ValueError("Bitcoin Entry11 tuning state must use Channel 37")


@dataclass(frozen=True)
class HeaderProposal:
    header: bytes
    cycle: int
    digest_display: str
    hash_integer: int
    target: int
    meets_target: bool


class TuningCandidateGenerator:
    """Serializes one M-311 Boolean manifold state into one Bitcoin header.

    No coordinate is altered here: this preserves the exact output of the
    upstream tuner. It intentionally does not mutate or scan nonce values.
    """
    @staticmethod
    def propose(state: TuningState, expected_parent: str,
                expected_bits: str, minimum_time: int,
                maximum_time: int) -> HeaderProposal:
        bits = state.header_coordinates
        raw = bytearray(80)
        for byte_index in range(80):
            value = 0
            for bit in bits[byte_index * 8:(byte_index + 1) * 8]:
                value = (value << 1) | int(bit)
            raw[byte_index] = value
        header = bytes(raw)
        if header[4:36] != bytes.fromhex(expected_parent)[::-1]:
            raise ValueError("tuned header parent does not match current template")
        if header[72:76] != bytes.fromhex(expected_bits)[::-1]:
            raise ValueError("tuned header nBits does not match current template")
        timestamp = struct.unpack("<I", header[68:72])[0]
        if not minimum_time <= timestamp <= maximum_time:
            raise ValueError("tuned header timestamp is outside template bounds")
        target = compact_target(expected_bits)
        digest = sha256d(header)
        value = int.from_bytes(digest, "little")
        return HeaderProposal(header, state.cycle, digest[::-1].hex(),
                              value, target, value <= target)


@dataclass(frozen=True)
class AcceptedBlock:
    height: int
    block_hash: str
    accepted_at: int


class ThreeBlockGovernor:
    """Mainnet-only, no-timeout governor; counts three distinct active-chain blocks.

    rpc(method, params) must be an authenticated Bitcoin Core JSON-RPC adapter.
    The callback is injected so this module never stores or prints credentials.
    """
    REQUIRED_ACCEPTANCES = 3

    def __init__(self, rpc: Callable[[str, list], object],
                 journal: str | os.PathLike[str] = "m311_mainnet_acceptances.json"):
        self.rpc = rpc
        self.journal = Path(journal)
        self.accepted: list[AcceptedBlock] = []
        self._load_journal()

    def _load_journal(self) -> None:
        if not self.journal.exists():
            return
        data = json.loads(self.journal.read_text(encoding="utf-8"))
        if data.get("chain") != "main":
            raise RuntimeError("governor journal is not marked for mainnet")
        seen = set()
        for row in data.get("accepted", []):
            item = AcceptedBlock(int(row["height"]), str(row["hash"]),
                                 int(row["accepted_at"]))
            if item.block_hash in seen:
                continue
            seen.add(item.block_hash)
            self.accepted.append(item)

    def _save_journal(self) -> None:
        payload = {
            "chain": "main",
            "required_acceptances": self.REQUIRED_ACCEPTANCES,
            "accepted": [item.__dict__ for item in self.accepted],
        }
        temp = self.journal.with_suffix(self.journal.suffix + ".tmp")
        temp.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
        temp.replace(self.journal)

    def mainnet_guard(self) -> dict:
        info = self.rpc("getblockchaininfo", [])
        if not isinstance(info, dict) or info.get("chain") != "main":
            raise RuntimeError("three-block governor refuses any non-mainnet node")
        return info

    @property
    def complete(self) -> bool:
        return len(self.accepted) >= self.REQUIRED_ACCEPTANCES

    def record_submission(self, block_hash: str, height: int,
                          submit_result: object) -> bool:
        """Count only null submitblock response AND active-chain hash confirmation."""
        self.mainnet_guard()
        if submit_result is not None:
            return False
        if len(block_hash) != 64:
            raise ValueError("block hash must be 32-byte display hex")
        if self.complete:
            return True
        active_hash = self.rpc("getblockhash", [int(height)])
        if active_hash != block_hash:
            return False
        if any(item.block_hash == block_hash for item in self.accepted):
            return False
        self.accepted.append(AcceptedBlock(int(height), block_hash, int(time.time())))
        self._save_journal()
        return True

    def run_until_three(self, submit_next: Callable[[], tuple[str, int, object]]) -> tuple[AcceptedBlock, ...]:
        """Run indefinitely until three distinct blocks are accepted and active."""
        self.mainnet_guard()
        while not self.complete:
            block_hash, height, result = submit_next()
            self.record_submission(block_hash, height, result)
        return tuple(self.accepted[:self.REQUIRED_ACCEPTANCES])


def self_test() -> None:
    # The Bitcoin genesis header validates the exact 80-byte serialization and
    # SHA256d byte order. It is a historical header, not a current mining result.
    genesis = bytes.fromhex(
        "01000000" + "00" * 32 +
        "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a" +
        "29ab5f49" + "ffff001d" + "1dac2b7c")
    coords = tuple(bool((byte >> shift) & 1)
                   for byte in genesis for shift in range(7, -1, -1))
    state = TuningState(coords, cycle=64)
    proposal = TuningCandidateGenerator.propose(
        state, "00" * 32, "1d00ffff", 1231006505, 1231006505)
    assert proposal.header == genesis
    assert proposal.digest_display == "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f"
    assert proposal.meets_target
    assert len(proposal.header) == 80

    calls = []
    def fake_rpc(method, params):
        calls.append((method, params))
        if method == "getblockchaininfo":
            return {"chain": "main"}
        if method == "getblockhash":
            return "ab" * 32
        raise AssertionError(method)

    import tempfile
    with tempfile.TemporaryDirectory() as directory:
        gov = ThreeBlockGovernor(fake_rpc, Path(directory) / "journal.json")
        assert gov.record_submission("ab" * 32, 900000, None)
        assert len(gov.accepted) == 1
        assert not gov.record_submission("ab" * 32, 900000, None)
        assert len(gov.accepted) == 1
        assert not gov.record_submission("cd" * 32, 900001, "rejected")
    print("PASS: M-311 Boolean-state to exact 80-byte proposal; genesis SHA256d/target verification; mainnet-only governor; accepted-block de-duplication")


if __name__ == "__main__":
    self_test()
