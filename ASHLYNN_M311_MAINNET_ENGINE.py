"""M-311 constrained Boolean-population candidate generator for Bitcoin headers.

The six-field header remains the canonical 640-bit Boolean state. For a fixed
Bitcoin Core template, the 608 non-nonce bits are constrained; the 32 nonce
bits are the active candidate coordinates. Every emitted header is independently
checked with Bitcoin SHA-256d by this module and again by the miner's verifier.

IMPORTANT: SHA-256d behaves as a cryptographic pseudorandom function. Digest
ranking is not a useful gradient, and this population method is not claimed to
beat exhaustive nonce enumeration or ASIC hardware. The exact project Newton
Rotor recurrence is not specified in the checked-in source, so this module does
not invent one or mislabel a generic mutation schedule as that recurrence.
"""
from __future__ import annotations

import hashlib
import secrets
from collections.abc import Callable, Iterator
from dataclasses import dataclass


@dataclass(frozen=True)
class Candidate:
    nonce: int
    header: bytes
    digest: bytes
    score: int


def sha256d(header: bytes) -> bytes:
    if len(header) != 80:
        raise ValueError("candidate header must be exactly 80 bytes")
    return hashlib.sha256(hashlib.sha256(header).digest()).digest()


def _bits32(value: int) -> tuple[bool, ...]:
    return tuple(bool((value >> bit) & 1) for bit in range(31, -1, -1))


def _from_bits32(bits: tuple[bool, ...]) -> int:
    if len(bits) != 32 or any(type(bit) is not bool for bit in bits):
        raise ValueError("nonce manifold point must be 32 Boolean coordinates")
    value = 0
    for bit in bits:
        value = (value << 1) | int(bit)
    return value


def _crossover(a: int, b: int, cut: int) -> int:
    if not 1 <= cut <= 31:
        raise ValueError("crossover cut must be inside the 32-bit nonce")
    low_mask = (1 << (32 - cut)) - 1
    return (a & ~low_mask) | (b & low_mask)


def _mutate(value: int, rng: secrets.SystemRandom, rate: float) -> int:
    for bit in range(32):
        if rng.random() < rate:
            value ^= 1 << bit
    return value


def iter_m311_candidates(
    make_header: Callable[[int], bytes],
    target: int,
    *,
    population_size: int = 100,
    mutation_rate: float = 1 / 32,
) -> Iterator[Candidate]:
    """Evolve 32-bit nonce points on the fixed-template Boolean slice.

    Each generation retains the best 8 members, uses rank-biased parent
    selection, single-cut recombination, and coordinate mutation. Fitness is
    the exact 256-bit SHA256d integer (lower is better), not a surrogate.
    Candidates are emitted in ranked order and all remain subject to the
    caller's independent consensus checks.
    """
    if population_size < 16:
        raise ValueError("population_size must be at least 16")
    if not 0.0 <= mutation_rate <= 1.0:
        raise ValueError("mutation_rate must be between 0 and 1")
    if not 0 < target < (1 << 256):
        raise ValueError("target must be a positive 256-bit integer")

    rng = secrets.SystemRandom()
    population = {rng.getrandbits(32) for _ in range(population_size)}
    while len(population) < population_size:
        population.add(rng.getrandbits(32))

    generation = 0
    while True:
        ranked: list[Candidate] = []
        for nonce in population:
            # Round-trip through the typed Boolean nonce coordinates. The
            # enclosing 608 template bits are supplied unchanged by make_header.
            nonce_state = _bits32(nonce)
            nonce = _from_bits32(nonce_state)
            header = make_header(nonce)
            digest = sha256d(header)
            score = int.from_bytes(digest, "little")
            ranked.append(Candidate(nonce, header, digest, score))

        ranked.sort(key=lambda item: item.score)
        for candidate in ranked:
            yield candidate

        elite_count = min(8, population_size // 2)
        elites = [item.nonce for item in ranked[:elite_count]]
        parent_pool = [item.nonce for item in ranked[: max(elite_count, population_size // 2)]]
        next_population = set(elites)
        while len(next_population) < population_size:
            a = parent_pool[rng.randrange(len(parent_pool))]
            b = parent_pool[rng.randrange(len(parent_pool))]
            child = _crossover(a, b, rng.randrange(1, 32))
            child = _mutate(child, rng, mutation_rate)
            next_population.add(child)
        population = next_population
        generation += 1
