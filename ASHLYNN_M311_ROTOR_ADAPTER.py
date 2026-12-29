#!/usr/bin/env python3
"""Fail-closed adapter from a source-backed M-311 rotor to Bitcoin PoW.

The adapter does not implement or guess the Newton Rotor recurrence. It loads
an engine supplied by the project and enforces the handoff contract:
  * six typed Boolean chunks / exactly 640 coordinates;
  * Channel 37;
  * exactly 64 explicit transitions;
  * readout is a Boolean 640-vector;
  * version, parent, Merkle root and nBits remain template-bound;
  * timestamp remains in the node's allowed range;
  * SHA256d and target comparison are independent and authoritative.

Engine API:
  factory() -> engine
  engine.initialize(chunks, *, channel) -> state
  engine.step(state, *, channel, cycle) -> state
  engine.readout(state) -> sequence[bool]  # exactly 640 bits

The engine's equations, spectral ranking, mutation/recombination, IHO/SEB
semantics and Newton Rotor update remain the engine's responsibility. This
adapter refuses to silently substitute a nonce scan when no engine is present.
"""
from __future__ import annotations

import hashlib
import importlib
import struct
from dataclasses import dataclass
from typing import Any, Callable, Sequence

HEADER_FIELDS = (
    ("version", 0, 4),
    ("previous_block_hash", 4, 32),
    ("merkle_root", 36, 32),
    ("timestamp", 68, 4),
    ("nBits", 72, 4),
    ("nonce", 76, 4),
)
CHUNK_LENGTHS = (32, 256, 256, 32, 32, 32)
CHANNEL = 37
READOUT_CYCLE = 64


def sha256d(data: bytes) -> bytes:
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def encode_header(header: bytes) -> tuple[tuple[bool, ...], ...]:
    if len(header) != 80:
        raise ValueError("Bitcoin header must be exactly 80 bytes")
    return tuple(
        tuple(bool((byte >> shift) & 1)
              for byte in header[offset:offset + width]
              for shift in range(7, -1, -1))
        for _name, offset, width in HEADER_FIELDS
    )


def flatten(chunks: Sequence[Sequence[bool]]) -> tuple[bool, ...]:
    if len(chunks) != 6:
        raise ValueError("M-311 input must contain six typed Boolean chunks")
    if tuple(len(c) for c in chunks) != CHUNK_LENGTHS:
        raise ValueError("M-311 chunk shape must be 32/256/256/32/32/32")
    bits = tuple(bit for chunk in chunks for bit in chunk)
    if len(bits) != 640 or any(type(bit) is not bool for bit in bits):
        raise TypeError("M-311 state must be exactly 640 Boolean coordinates")
    return bits


def decode_header(bits: Sequence[bool]) -> bytes:
    if len(bits) != 640 or any(type(bit) is not bool for bit in bits):
        raise ValueError("rotor readout must be exactly 640 Boolean coordinates")
    out = bytearray()
    for start in range(0, 640, 8):
        value = 0
        for bit in bits[start:start + 8]:
            value = (value << 1) | int(bit)
        out.append(value)
    return bytes(out)


def compact_target(bits_hex: str) -> int:
    if len(bits_hex) != 8:
        raise ValueError("nBits must be exactly four bytes")
    compact = int(bits_hex, 16)
    exponent, mantissa = compact >> 24, compact & 0x007fffff
    if compact & 0x00800000 or mantissa == 0:
        raise ValueError("negative or zero compact target")
    target = (mantissa << (8 * (exponent - 3))
              if exponent >= 3 else mantissa >> (8 * (3 - exponent)))
    if target <= 0 or target >= (1 << 256):
        raise ValueError("compact target out of range")
    return target


@dataclass(frozen=True)
class RotorCandidate:
    header: bytes
    cycle: int
    digest_display: str
    hash_integer: int
    target: int
    meets_target: bool


def load_factory(spec: str) -> Callable[[], Any]:
    """Load 'python.module:factory_name'; no guessed default engine."""
    if ":" not in spec:
        raise ValueError("--m311-engine must be python.module:factory_name")
    module_name, factory_name = spec.split(":", 1)
    module = importlib.import_module(module_name)
    factory = getattr(module, factory_name)
    if not callable(factory):
        raise TypeError("configured M-311 factory is not callable")
    return factory


def generate_candidate(
    engine: Any,
    template_header: bytes,
    *,
    minimum_time: int,
    maximum_time: int,
    expected_bits_hex: str,
) -> RotorCandidate:
    """Run one 64-cycle Channel-37 trajectory and independently verify readout."""
    if len(template_header) != 80:
        raise ValueError("template header must be exactly 80 bytes")
    if not 0 <= minimum_time <= maximum_time <= 0xffffffff:
        raise ValueError("invalid template timestamp interval")

    chunks = encode_header(template_header)
    flatten(chunks)  # enforce exact typed shape before handing off
    state = engine.initialize(chunks, channel=CHANNEL)

    for cycle in range(1, READOUT_CYCLE + 1):
        state = engine.step(state, channel=CHANNEL, cycle=cycle)

    readout = tuple(engine.readout(state))
    flatten((readout[:32], readout[32:288], readout[288:544],
             readout[544:576], readout[576:608], readout[608:640]))
    header = decode_header(readout)

    # M-311 may tune timestamp/nonce, but may not change this block template.
    immutable_ranges = ((0, 4), (4, 36), (36, 68), (72, 76))
    for start, end in immutable_ranges:
        if header[start:end] != template_header[start:end]:
            raise ValueError(
                f"rotor altered consensus template field bytes {start}:{end}"
            )

    timestamp = struct.unpack("<I", header[68:72])[0]
    if not minimum_time <= timestamp <= maximum_time:
        raise ValueError("rotor timestamp is outside Bitcoin Core template bounds")

    if header[72:76] != bytes.fromhex(expected_bits_hex)[::-1]:
        raise ValueError("rotor readout nBits differs from template")

    target = compact_target(expected_bits_hex)
    digest = sha256d(header)
    value = int.from_bytes(digest, "little")
    return RotorCandidate(
        header=header,
        cycle=READOUT_CYCLE,
        digest_display=digest[::-1].hex(),
        hash_integer=value,
        target=target,
        meets_target=value <= target,
    )


def self_test() -> None:
    genesis = bytes.fromhex(
        "01000000" + "00" * 32
        + "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a"
        + "29ab5f49" + "ffff001d" + "1dac2b7c"
    )
    chunks = encode_header(genesis)
    assert tuple(map(len, chunks)) == CHUNK_LENGTHS
    assert decode_header(flatten(chunks)) == genesis
    assert sha256d(genesis)[::-1].hex() == (
        "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f"
    )

    class IdentityContractTestEngine:
        def initialize(self, input_chunks, *, channel):
            assert channel == CHANNEL
            return flatten(input_chunks)

        def step(self, state, *, channel, cycle):
            assert channel == CHANNEL
            assert 1 <= cycle <= READOUT_CYCLE
            return state

        def readout(self, state):
            return state

    proposal = generate_candidate(
        IdentityContractTestEngine(), genesis,
        minimum_time=1231006505, maximum_time=1231006505,
        expected_bits_hex="1d00ffff",
    )
    assert proposal.header == genesis
    assert proposal.cycle == 64 and proposal.meets_target
    print("PASS: 640-bit codec, Channel-37/64-step adapter contract, genesis SHA256d/target verification")


if __name__ == "__main__":
    self_test()
