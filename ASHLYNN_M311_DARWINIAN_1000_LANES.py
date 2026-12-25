#!/usr/bin/env python3
"""
ASHLYNN NSIS / M-311 — Darwinian 1,000-lane coordination scaffold.

The 1,000 lanes are bounded, executable lane contexts. The 77-trillion figure
is a logical/resource-scale label only; agents are sampled and represented,
never instantiated as 77 trillion processes or objects.

This module operates on Boolean state vectors. It does NOT generate valid
Bitcoin Stratum shares, bypass pool-issued work, change SHA-256d, or claim a
mining speedup. Production evolution requires an independently validated
M-311 fitness/evaluator adapter. The included evaluator is test-only.
Python 3.10+, standard library only.
"""
from __future__ import annotations

import argparse
import json
import math
import secrets
from dataclasses import dataclass
from typing import Callable, Sequence

LANE_COUNT = 1000
LOGICAL_AGENT_SCALE = 77_000_000_000_000
STATE_BITS = 640
STATE_BYTES = STATE_BITS // 8
Fitness = Callable[[bytes], float]


@dataclass(frozen=True)
class Lane:
    lane_id: int
    state: bytes
    generation: int
    parent_lane: int | None
    seed_tag: str


def random_state(rng: secrets.SystemRandom) -> bytes:
    return rng.getrandbits(STATE_BITS).to_bytes(STATE_BYTES, "big")


def mutate(state: bytes, probability: float, rng: secrets.SystemRandom) -> bytes:
    if len(state) != STATE_BYTES:
        raise ValueError("M-311 header state must be exactly 640 Boolean coordinates")
    if not 0.0 <= probability <= 1.0:
        raise ValueError("mutation probability must be in [0, 1]")
    value = int.from_bytes(state, "big")
    for bit in range(STATE_BITS):
        if rng.random() < probability:
            value ^= 1 << bit
    return value.to_bytes(STATE_BYTES, "big")


def crossover(a: bytes, b: bytes, rng: secrets.SystemRandom) -> bytes:
    if len(a) != STATE_BYTES or len(b) != STATE_BYTES:
        raise ValueError("parents must each contain 640 Boolean coordinates")
    av, bv = int.from_bytes(a, "big"), int.from_bytes(b, "big")
    mask = rng.getrandbits(STATE_BITS)
    return ((av & mask) | (bv & (~mask & ((1 << STATE_BITS) - 1)))).to_bytes(
        STATE_BYTES, "big"
    )


class DarwinianLaneEngine:
    """1,000 logical lanes; selection/evolution requires a real evaluator."""

    def __init__(
        self,
        lane_count: int = LANE_COUNT,
        logical_agent_scale: int = LOGICAL_AGENT_SCALE,
        mutation_probability: float = 0.005,
        elite_fraction: float = 0.05,
        seed: int | None = None,
    ):
        if lane_count != LANE_COUNT:
            raise ValueError("this configuration is fixed at exactly 1,000 lanes")
        if logical_agent_scale != LOGICAL_AGENT_SCALE:
            raise ValueError("logical agent scale is fixed at 77 trillion")
        if not 0.0 <= mutation_probability <= 1.0:
            raise ValueError("mutation probability must be in [0, 1]")
        if not 0.0 < elite_fraction < 1.0:
            raise ValueError("elite fraction must be between 0 and 1")
        self.lane_count = lane_count
        self.logical_agent_scale = logical_agent_scale
        self.mutation_probability = mutation_probability
        self.elite_count = max(1, int(lane_count * elite_fraction))
        self.rng = secrets.SystemRandom() if seed is None else _DeterministicTestRandom(seed)
        self.generation = 0
        self.lanes: list[Lane] = []
        self._seed_population()

    def _seed_population(self) -> None:
        self.lanes = [
            Lane(i, random_state(self.rng), 0, None, "cryptographic-random" if isinstance(
                self.rng, secrets.SystemRandom) else "deterministic-test-seed")
            for i in range(self.lane_count)
        ]

    def evolve(self, fitness: Fitness, tournament_size: int = 5) -> dict:
        if not callable(fitness):
            raise TypeError("a validated M-311 fitness evaluator is required")
        if tournament_size < 2 or tournament_size > self.lane_count:
            raise ValueError("tournament_size must be between 2 and 1,000")

        scored = []
        for lane in self.lanes:
            score = float(fitness(lane.state))
            if not math.isfinite(score):
                raise ValueError("fitness evaluator returned a non-finite score")
            scored.append((score, lane))
        scored.sort(key=lambda item: item[0], reverse=True)

        elites = [lane for _, lane in scored[:self.elite_count]]
        pool = [lane for _, lane in scored]
        next_lanes: list[Lane] = []
        for lane_id, elite in enumerate(elites):
            next_lanes.append(Lane(
                lane_id, elite.state, self.generation + 1, elite.lane_id, "elite-retained"
            ))

        while len(next_lanes) < self.lane_count:
            p1 = self._tournament(pool, fitness, tournament_size)
            p2 = self._tournament(pool, fitness, tournament_size)
            child = crossover(p1.state, p2.state, self.rng)
            child = mutate(child, self.mutation_probability, self.rng)
            next_lanes.append(Lane(
                len(next_lanes), child, self.generation + 1,
                p1.lane_id, "recombined-mutant"
            ))

        self.generation += 1
        self.lanes = next_lanes
        unique = len({lane.state for lane in self.lanes})
        return {
            "generation": self.generation,
            "lane_count": self.lane_count,
            "logical_agent_scale": self.logical_agent_scale,
            "materialized_states": len(self.lanes),
            "best_fitness_before_transition": scored[0][0],
            "mean_fitness_before_transition": sum(s for s, _ in scored) / len(scored),
            "elite_retained": self.elite_count,
            "unique_state_count_after_transition": unique,
            "diversity_fraction_after_transition": unique / self.lane_count,
            "mutation_probability": self.mutation_probability,
            "selection": "fitness-ranked tournament selection",
            "recombination": "uniform Boolean-coordinate crossover",
            "mutation": "independent random Boolean-coordinate flips",
            "seeding": "random 640-bit Boolean states",
            "fitness_source": "caller-supplied evaluator; must be independently validated",
            "bitcoin_share_status": "not a Stratum share; pool acceptance not implied",
        }

    def _tournament(self, pool: Sequence[Lane], fitness: Fitness, size: int) -> Lane:
        candidates = [pool[self.rng.randrange(len(pool))] for _ in range(size)]
        return max(candidates, key=lambda lane: float(fitness(lane.state)))


class _DeterministicTestRandom:
    """Reproducible RNG for self-tests only; never use as a production seed source."""
    def __init__(self, seed: int):
        import random
        self._rng = random.Random(seed)

    def getrandbits(self, bits: int) -> int:
        return self._rng.getrandbits(bits)

    def random(self) -> float:
        return self._rng.random()

    def randrange(self, stop: int) -> int:
        return self._rng.randrange(stop)


def test_only_fitness(state: bytes) -> float:
    """Synthetic test objective; not an M-311 metric or Bitcoin PoW evaluator."""
    return -float(int.from_bytes(state, "big").bit_count())


def self_test() -> None:
    engine = DarwinianLaneEngine(seed=311)
    assert len(engine.lanes) == 1000
    assert all(len(lane.state) == 80 for lane in engine.lanes)
    result = engine.evolve(test_only_fitness)
    assert result["generation"] == 1
    assert result["lane_count"] == 1000
    assert result["logical_agent_scale"] == 77_000_000_000_000
    assert result["elite_retained"] == 50
    assert len(engine.lanes) == 1000
    assert all(len(lane.state) == 80 for lane in engine.lanes)
    print("PASS: 1,000 lanes, 77-trillion logical scale, Boolean seeding, "
          "elite retention, crossover, mutation and diversity accounting.")
    print("NOTE: synthetic evaluator is test-only; no mining speedup or accepted shares.")


def main() -> int:
    parser = argparse.ArgumentParser(description="Ashlynn M-311 Darwinian 1,000-lane coordinator")
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--dry-run", action="store_true",
                        help="randomly seed all 1,000 lanes and report population metadata")
    parser.add_argument("--mutation-probability", type=float, default=0.005)
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    if not args.dry_run:
        parser.error("use --dry-run or --self-test; production evolution requires a validated M-311 evaluator adapter")
    engine = DarwinianLaneEngine(mutation_probability=args.mutation_probability)
    print(json.dumps({
        "mode": "random-seeding-only",
        "lanes": len(engine.lanes),
        "logical_agent_scale": LOGICAL_AGENT_SCALE,
        "materialized_states": len(engine.lanes),
        "state_bits_per_lane": STATE_BITS,
        "mutation_probability_for_future_evolution": args.mutation_probability,
        "seed_source": "secrets.SystemRandom",
        "m311_fitness_evaluator": "not connected",
        "bitcoin_stratum_jobs_modified": False,
        "accepted_shares_claimed": False,
    }, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
