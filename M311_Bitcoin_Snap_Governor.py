#!/usr/bin/env python3
"""Exact-rational M-311 snap controller and three-block template governor.

This module controls nonce ordering only. It never predicts a SHA-256d result,
changes the Bitcoin target, or decides whether a share/block is valid.
"""
from __future__ import annotations

from collections import deque
from dataclasses import dataclass
from fractions import Fraction
import hashlib
import json

MASK32 = (1 << 32) - 1
NONCE_SPACE = 1 << 32

# Exact project calibration values from the M-311 Entry11 Lean specification.
P_STAR = (1 << 311) - 45
H_TOPO = Fraction(1787, 2000)
CHANNEL_START = Fraction(72, 5)          # 14.4
CHANNEL_CROSSING = Fraction(2944, 5)      # 588.8
MULTIPLIER_LOW = Fraction(32, 1)
MULTIPLIER_HIGH = Fraction(67, 2)         # 33.5
HYSTERESIS = Fraction(1, 20)              # 0.05
RELEASE_THRESHOLD = CHANNEL_CROSSING - HYSTERESIS  # 588.75
IHO_LOWER = Fraction(21, 5)               # 4.2
IHO_UPPER = Fraction(9, 2)                # 4.5
SNAP_CYCLES = tuple(range(59, 64))
SNAP_STEP = 64
MANIFOLD_DIMENSION = 256
CHANNEL = 37


@dataclass(frozen=True)
class M311Snap:
    boolean_factors: tuple[int, ...]
    phases: tuple[int, ...]
    plucker_coordinates: tuple[int, int, int, int, int, int]
    plucker_residual: int
    entropy_alignment: Fraction
    iho_index: Fraction
    frequency: Fraction
    multiplier: Fraction
    cycle: int
    snap_step: int
    nonce_origin: int
    seed: int


@dataclass(frozen=True)
class BlockTemplate:
    prevhash: str
    job_id: str
    nbits: str
    ntime: str
    observed_at: float


class ThreeBlockGovernor:
    """Retain the three most recent distinct block templates (prevhashes).

    Jobs for the same previous-block hash update the active template rather
    than consuming another history slot. Only the current Stratum job is ever
    mined; history is governor context, not permission to submit stale work.
    """

    def __init__(self) -> None:
        self.history: deque[BlockTemplate] = deque(maxlen=3)
        self.active: BlockTemplate | None = None

    def observe(self, job: dict, observed_at: float) -> bool:
        item = BlockTemplate(
            prevhash=str(job["prevhash"]),
            job_id=str(job["job_id"]),
            nbits=str(job["nbits"]),
            ntime=str(job["ntime"]),
            observed_at=observed_at,
        )
        new_block_template = self.active is None or self.active.prevhash != item.prevhash
        if new_block_template:
            self.history.append(item)
        else:
            self.history[-1] = item
        self.active = item
        return new_block_template

    @property
    def depth(self) -> int:
        return len(self.history)

    def snapshot(self) -> tuple[BlockTemplate, ...]:
        return tuple(self.history)


def _plucker_wedge(phases: tuple[int, ...]) -> tuple[tuple[int, ...], int]:
    # Construct a decomposable bivector p = u ^ v in Gr(2,4).
    u = phases[0:4]
    v = phases[4:8]
    p01 = u[0] * v[1] - u[1] * v[0]
    p02 = u[0] * v[2] - u[2] * v[0]
    p03 = u[0] * v[3] - u[3] * v[0]
    p12 = u[1] * v[2] - u[2] * v[1]
    p13 = u[1] * v[3] - u[3] * v[1]
    p23 = u[2] * v[3] - u[3] * v[2]
    residual = p01 * p23 - p02 * p13 + p03 * p12
    return (p01, p02, p03, p12, p13, p23), residual


def build_m311_snap(job: dict, extranonce1: bytes, extranonce2: bytes,
                    cycle: int = SNAP_STEP) -> M311Snap:
    """Encode the job into Boolean state, map to T^256, then perform step-64 snap.

    The resulting nonce origin only rotates the exhaustive uint32 nonce order.
    Every nonce remains covered exactly once for each coinbase/extranonce.
    """
    if cycle != SNAP_STEP:
        raise ValueError("M-311 snap answer is fixed at step 64")
    seed_material = json.dumps({
        "job_id": str(job["job_id"]),
        "prevhash": str(job["prevhash"]),
        "version": str(job["version"]),
        "nbits": str(job["nbits"]),
        "ntime": str(job["ntime"]),
        "channel": CHANNEL,
        "extranonce1": extranonce1.hex(),
        "extranonce2": extranonce2.hex(),
    }, sort_keys=True, separators=(",", ":")).encode("utf-8")
    seed = int.from_bytes(hashlib.sha256(seed_material).digest(), "big") % P_STAR

    # Boolean encoding is explicit and lossless for the 256-bit state vector.
    boolean_factors = tuple((seed >> i) & 1 for i in range(MANIFOLD_DIMENSION))

    # Deterministic integer torus embedding; no floating-point phase drift.
    x = seed & MASK32
    phases_list: list[int] = []
    for i, bit in enumerate(boolean_factors):
        x = (1664525 * x + 1013904223 + bit + i) & MASK32
        phases_list.append(x)
    phases = tuple(phases_list)

    plucker, plucker_residual = _plucker_wedge(phases)

    ones = sum(boolean_factors)
    zeros = MANIFOLD_DIMENSION - ones
    # Binary entropy is retained as telemetry; H_topo is not a mining gate.
    if ones == 0 or zeros == 0:
        entropy = Fraction(0, 1)
    else:
        # Exact rational balance score (not a floating-point Shannon estimate).
        entropy = Fraction(4 * ones * zeros, MANIFOLD_DIMENSION ** 2)

    iho_index = IHO_LOWER + Fraction(seed % 301, 1000)
    if not IHO_LOWER <= iho_index <= IHO_UPPER:
        raise AssertionError("IHO coordinate escaped its calibrated band")

    # Walk the named Macro-Snap cycle 59..63, then apply the step-64 snap.
    frequency = CHANNEL_START
    for snap_cycle in SNAP_CYCLES:
        frequency = CHANNEL_START + (
            (CHANNEL_CROSSING - CHANNEL_START)
            * Fraction(snap_cycle - 58, 5)
        )
    # Step 64 is the answer on the manifold: exact crossing, high mode.
    frequency = CHANNEL_CROSSING
    multiplier = MULTIPLIER_HIGH if frequency >= CHANNEL_CROSSING else MULTIPLIER_LOW
    if plucker_residual != 0:
        raise AssertionError("constructed Gr(2,4) bivector failed Klein relation")

    # Fold all 256 coordinates through P* and the exact calibration values.
    phase_fold = sum((i + 1) * value for i, value in enumerate(phases))
    rational_fold = (
        int(H_TOPO * 2000)
        + int(iho_index * 1000)
        + int(frequency * 10)
        + int(multiplier * 10)
        + SNAP_STEP
        + len(SNAP_CYCLES)
    )
    nonce_origin = (
        seed + phase_fold * P_STAR + rational_fold
    ) & MASK32

    return M311Snap(
        boolean_factors=boolean_factors,
        phases=phases,
        plucker_coordinates=plucker,
        plucker_residual=plucker_residual,
        entropy_alignment=entropy,
        iho_index=iho_index,
        frequency=frequency,
        multiplier=multiplier,
        cycle=SNAP_CYCLES[-1],
        snap_step=SNAP_STEP,
        nonce_origin=nonce_origin,
        seed=seed,
    )


def nonce_at_snap(origin: int, offset: int) -> int:
    """Cyclic uint32 ordering; offsets 0..2^32-1 enumerate every nonce once."""
    if not 0 <= origin <= MASK32:
        raise ValueError("nonce origin must be uint32")
    if not 0 <= offset < NONCE_SPACE:
        raise ValueError("nonce offset outside complete uint32 domain")
    return (origin + offset) & MASK32


def self_test() -> None:
    assert RELEASE_THRESHOLD == Fraction(11775, 20)
    assert CHANNEL_CROSSING == Fraction(2944, 5)
    assert H_TOPO == Fraction(1787, 2000)
    # Check the cyclic ordering boundary without iterating all 2^32 values.
    assert nonce_at_snap(MASK32, 0) == MASK32
    assert nonce_at_snap(MASK32, 1) == 0
    assert nonce_at_snap(17, MASK32) == 16
    sample = {
        "job_id": "self-test",
        "prevhash": "00" * 32,
        "version": "20000000",
        "nbits": "1d00ffff",
        "ntime": "65a00000",
    }
    snap = build_m311_snap(sample, b"\x01", b"\x00\x00")
    assert len(snap.boolean_factors) == 256
    assert len(snap.phases) == 256
    assert snap.plucker_residual == 0
    assert snap.snap_step == 64
    assert snap.nonce_origin in range(NONCE_SPACE)


if __name__ == "__main__":
    self_test()
    print("M-311 snap self-test passed; PoW remains independently SHA-256d checked.")
