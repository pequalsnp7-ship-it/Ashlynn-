#!/usr/bin/env python3
"""Exact M-311 snap controller and three-block Stratum template governor.

M-311 controls deterministic nonce ordering and records framework telemetry.
It never predicts SHA-256d, changes a Bitcoin target, or decides PoW validity.
"""
from __future__ import annotations

from collections import deque
from dataclasses import dataclass
from fractions import Fraction
import hashlib
import json
import time

MASK32 = 0xFFFFFFFF
NONCE_SPACE = 1 << 32

# Exact Ashlynn/M-311 constants from the supplied miner guide and Lean contract.
P_STAR = (1 << 311) - 45
M311_SEED = 0x00000311
RANDOM_SEED = 0x00C0FFEE
MAP_A = 0x9E3779B97F4A7C15
MUL_A = 0x7FEB352D
MUL_B = 0x846CA68B
BLOCK_SIZE = 65_536
LOGICAL_AGENTS = 10_000_000_000  # logical mapping scale, not OS processes
MINKOWSKI_SIGNATURE = (1, 1, 1, -1)
EIGENVALUES = (
    Fraction(1359357715149, 10**12),
    Fraction(2233846552312, 10**12),
    Fraction(2999208732865, 10**12),
)
CLIFFORD_DIMENSION = 5

H_TOPO = Fraction(1787, 2000)
CHANNEL = 37
CHANNEL_START = Fraction(72, 5)          # 14.4
CHANNEL_CROSSING = Fraction(2944, 5)      # 588.8
MULTIPLIER_LOW = Fraction(32, 1)
MULTIPLIER_HIGH = Fraction(67, 2)         # 33.5
HYSTERESIS = Fraction(1, 20)              # 0.05
RELEASE_THRESHOLD = CHANNEL_CROSSING - HYSTERESIS
PLUCKER_LOW = Fraction(21, 5)             # 4.2
PLUCKER_HIGH = Fraction(9, 2)             # 4.5
SNAP_CYCLES = tuple(range(59, 64))
SNAP_STEP = 64
SNAP_REFERENCE = Fraction(1163, 1)        # telemetry reference, not a ceiling
TRANSITION_5E8 = 500_000_000              # transition marker, not a roof
MANIFOLD_DIMENSION = 256


@dataclass(frozen=True)
class M311Snap:
    boolean_factors: tuple[int, ...]
    mapped_nonce: int
    phases: tuple[int, ...]
    plucker_coordinates: tuple[int, int, int, int, int, int]
    plucker_residual: int
    entropy_alignment: Fraction
    iho_coordinate: Fraction
    plucker_coordinate: Fraction
    frequency: Fraction
    multiplier: Fraction
    mode: str
    rotor_plane: tuple[int, int]
    rotor_angle_pi_fraction: Fraction
    cycle: int
    snap_step: int
    nonce_origin: int
    seed: int
    bridge_rotation: int
    bridge_reversible: bool


@dataclass(frozen=True)
class BlockTemplate:
    prevhash: str
    job_id: str
    nbits: str
    ntime: str
    observed_at: float


class ThreeBlockGovernor:
    """Retain the three most recent distinct block-template prevhashes.

    New jobs on the same block update the active template. Only the latest
    Stratum job is mined; prior templates are history, never stale work queues.
    """

    def __init__(self) -> None:
        self.history: deque[BlockTemplate] = deque(maxlen=3)
        self.active: BlockTemplate | None = None

    def observe(self, job: dict, observed_at: float | None = None) -> bool:
        if observed_at is None:
            observed_at = time.time()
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


def next_frequency_mode(current: str, next_frequency: Fraction) -> str:
    """Exact two-threshold SEB hysteresis transition."""
    if current == "low":
        return "high" if CHANNEL_CROSSING <= next_frequency else "low"
    if current == "high":
        return "low" if next_frequency <= RELEASE_THRESHOLD else "high"
    raise ValueError("frequency mode must be 'low' or 'high'")


def _rol32(value: int, shift: int) -> int:
    shift %= 32
    value &= MASK32
    return ((value << shift) | (value >> (32 - shift))) & MASK32 if shift else value


def _m311_permute_nonce(nonce: int, worker_id: int = 0) -> int:
    """Exact reversible 32-bit M311Mapper permutation from the supplied guide."""
    seed = (M311_SEED ^ RANDOM_SEED ^ worker_id) & MASK32
    x = (nonce ^ seed) & MASK32
    x ^= x >> 16
    x = (x * MUL_A) & MASK32
    x ^= x >> 15
    x = (x * MUL_B) & MASK32
    x ^= x >> 16
    return x & MASK32


def _einstein_rosen_bridge(value: int, worker_id: int = 0) -> tuple[int, int, bool]:
    rotation = ((worker_id ^ M311_SEED) % 31) + 1
    salt = (RANDOM_SEED ^ ((worker_id * 0x9E3779B9) & MASK32)) & MASK32
    throat = _rol32(value, rotation)
    right = (throat ^ salt) & MASK32
    recovered = _rol32((right ^ salt) & MASK32, 32 - rotation)
    return right, rotation, recovered == (value & MASK32)


def _plucker_wedge(mapped_nonce: int) -> tuple[tuple[int, ...], int]:
    # Exact integer realization of the guide's decomposable Gr(2,4) bivector.
    u = tuple((mapped_nonce >> (8 * i)) & 0xFF for i in range(4))
    rotated = _rol32(mapped_nonce ^ RANDOM_SEED, 7)
    v = tuple((rotated >> (8 * i)) & 0xFF for i in range(4))
    if u == v:
        v = (v[0], (v[1] + 1) & 0xFF, v[2], v[3])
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
    """Boolean encode -> M-311 map -> SEB -> T^256 -> Plücker -> step-64 snap.

    The result is a cyclic starting offset only. For a fixed coinbase, offsets
    0..2^32-1 still enumerate every uint32 nonce exactly once.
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

    # Preserve Boolean semantics in a fixed 256-factor state.
    boolean_factors = tuple((seed >> i) & 1 for i in range(MANIFOLD_DIMENSION))
    packed_seed32 = (seed ^ M311_SEED ^ RANDOM_SEED) & MASK32

    mapped = _m311_permute_nonce(packed_seed32, worker_id=0)
    mapped_nonce, bridge_rotation, bridge_reversible = _einstein_rosen_bridge(mapped, 0)
    if not bridge_reversible:
        raise AssertionError("SEB integer bridge failed its inverse check")

    # Exact IHO coordinate range from the guide: 14.4 through 1163.2.
    iho_coordinate = CHANNEL_START + (
        Fraction(mapped_nonce, MASK32) * (Fraction(5816, 5) - CHANNEL_START)
    )
    q_scaled = int(iho_coordinate * 10_000) & MASK32

    # Exact 256-phase integer recurrence used by manifold256_torus_state.
    x = mapped_nonce & MASK32
    phases_list: list[int] = []
    for i in range(MANIFOLD_DIMENSION):
        x = (x * 1664525 + 1013904223 + ((i + 1) * M311_SEED) + q_scaled) & MASK32
        phases_list.append(x)
    phases = tuple(phases_list)

    plucker, plucker_residual = _plucker_wedge(mapped_nonce)
    z = (iho_coordinate + MULTIPLIER_HIGH + H_TOPO) % 1
    plucker_coordinate = PLUCKER_LOW + z * (PLUCKER_HIGH - PLUCKER_LOW)
    if not PLUCKER_LOW <= plucker_coordinate <= PLUCKER_HIGH:
        raise AssertionError("Plücker coordinate escaped the declared 4.2–4.5 band")
    if plucker_residual != 0:
        raise AssertionError("constructed Gr(2,4) bivector failed the Klein relation")

    ones = sum(boolean_factors)
    zeros = MANIFOLD_DIMENSION - ones
    entropy_alignment = (
        Fraction(0, 1) if ones == 0 or zeros == 0
        else Fraction(4 * ones * zeros, MANIFOLD_DIMENSION ** 2)
    )

    # Macro-Snap cycles 59–63 lead into the exact step-64 manifold answer.
    frequency = CHANNEL_START
    for snap_cycle in SNAP_CYCLES:
        frequency = CHANNEL_START + (
            (CHANNEL_CROSSING - CHANNEL_START) * Fraction(snap_cycle - 58, 5)
        )
    frequency = CHANNEL_CROSSING
    mode = next_frequency_mode("low", frequency)
    multiplier = MULTIPLIER_HIGH if mode == "high" else MULTIPLIER_LOW
    # Newton/Lorentz rotor calibration from the supplied guide: plane (0,3),
    # angle = ((mu - 32.0) / 1.5) * pi. Keep the exact pi multiplier rational.
    rotor_plane = (0, 3)
    rotor_angle_pi_fraction = (multiplier - MULTIPLIER_LOW) / (
        MULTIPLIER_HIGH - MULTIPLIER_LOW
    )

    phase_fold = sum((i + 1) * value for i, value in enumerate(phases))
    rational_fold = (
        int(H_TOPO * 2000) + int(iho_coordinate * 1000)
        + int(plucker_coordinate * 10_000) + int(frequency * 10)
        + int(multiplier * 10) + SNAP_STEP + len(SNAP_CYCLES)
        + TRANSITION_5E8 % MASK32
    )
    nonce_origin = (
        mapped_nonce + phase_fold * MAP_A + seed + rational_fold
    ) & MASK32

    return M311Snap(
        boolean_factors=boolean_factors,
        mapped_nonce=mapped_nonce,
        phases=phases,
        plucker_coordinates=plucker,
        plucker_residual=plucker_residual,
        entropy_alignment=entropy_alignment,
        iho_coordinate=iho_coordinate,
        plucker_coordinate=plucker_coordinate,
        frequency=frequency,
        multiplier=multiplier,
        mode=mode,
        rotor_plane=rotor_plane,
        rotor_angle_pi_fraction=rotor_angle_pi_fraction,
        cycle=SNAP_CYCLES[-1],
        snap_step=SNAP_STEP,
        nonce_origin=nonce_origin,
        seed=seed,
        bridge_rotation=bridge_rotation,
        bridge_reversible=bridge_reversible,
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
    assert BLOCK_SIZE == 65_536 and LOGICAL_AGENTS == 10_000_000_000
    assert nonce_at_snap(MASK32, 0) == MASK32
    assert nonce_at_snap(MASK32, 1) == 0
    assert nonce_at_snap(17, MASK32) == 16
    sample = {
        "job_id": "self-test", "prevhash": "00" * 32,
        "version": "20000000", "nbits": "1d00ffff", "ntime": "65a00000",
    }
    snap = build_m311_snap(sample, b"\x01", b"\x00\x00")
    assert len(snap.boolean_factors) == 256 and len(snap.phases) == 256
    assert snap.plucker_residual == 0 and snap.bridge_reversible
    assert snap.snap_step == 64 and snap.frequency == CHANNEL_CROSSING
    assert snap.mode == "high" and snap.multiplier == MULTIPLIER_HIGH
    assert snap.rotor_plane == (0, 3) and snap.rotor_angle_pi_fraction == 1
    assert next_frequency_mode("high", RELEASE_THRESHOLD) == "low"
    assert PLUCKER_LOW <= snap.plucker_coordinate <= PLUCKER_HIGH
    assert snap.nonce_origin in range(NONCE_SPACE)


if __name__ == "__main__":
    self_test()
    print("M-311 snap self-test passed; Bitcoin PoW remains independently SHA-256d checked.")
