"""1000-lane island population engine for Ashlynn M-311.

The 77T logical-agent namespace is partitioned arithmetically across lanes.
It is an addressable logical population, NOT 77T instantiated processes or
materialized individuals. Only bounded island populations are evaluated.
"""
from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
import math
import random
from threading import Event
from typing import Callable, Sequence

from boolean_chunks import BooleanChunkedProblem, encode_boolean_problem

LANE_COUNT = 1000
LOGICAL_AGENT_COUNT = 77_000_000_000_000
DEFAULT_GENERATIONS = 100


def logical_agent_range(lane: int) -> tuple[int, int]:
    if not 0 <= lane < LANE_COUNT:
        raise ValueError("lane must be in [0, 999]")
    start = (lane * LOGICAL_AGENT_COUNT) // LANE_COUNT
    end = ((lane + 1) * LOGICAL_AGENT_COUNT) // LANE_COUNT
    return start, end  # half-open interval


@dataclass
class Island:
    lane: int
    population: list[tuple[bool, ...]]
    rng: random.Random
    logical_start: int
    logical_end: int
    # Hold one anchor fixed while the deterministic innovation sweep visits
    # every Boolean coordinate. This makes the n probes a complete 1-flip
    # neighborhood of that anchor, rather than n flips of moving best states.
    probe_anchor: tuple[bool, ...] | None = None
    probe_cursor: int = 0


def _fitness(clauses: Sequence[Sequence[int]] | BooleanChunkedProblem,
             bits: tuple[bool, ...]) -> int:
    if isinstance(clauses, BooleanChunkedProblem):
        return clauses.score(bits)
    return sum(
        any(bits[abs(lit) - 1] == (lit > 0) for lit in clause)
        for clause in clauses
    )


def _probe_assignment(bits: tuple[bool, ...], coordinate: int) -> tuple[bool, ...]:
    """Flip exactly one scheduled Boolean coordinate."""
    if not bits or not 0 <= coordinate < len(bits):
        raise ValueError("innovation coordinate must index a nonempty assignment")
    return tuple(not bit if index == coordinate else bit
                 for index, bit in enumerate(bits))


def _make_island(lane: int, n: int, size: int, seed: int) -> Island:
    rng = random.Random(seed + lane * 0x9E3779B1)
    start, end = logical_agent_range(lane)
    pop = [tuple(bool(rng.getrandbits(1)) for _ in range(n)) for _ in range(size)]
    return Island(lane, pop, rng, start, end)


def _evolve_one(
    island: Island, clauses: Sequence[Sequence[int]], generation: int
) -> tuple[Island, int, tuple[bool, ...], int, int]:
    scored = [(_fitness(clauses, candidate), candidate) for candidate in island.population]
    scored.sort(key=lambda item: (item[0], item[1]), reverse=True)
    best_score, best = scored[0]

    # Elite retention preserves the strongest candidates exactly.
    elite_count = max(2, len(scored) // 8)
    next_population = [candidate for _, candidate in scored[:elite_count]]
    parent_pool = [candidate for _, candidate in scored[:max(4, len(scored) // 2)]]
    n = len(best)

    # Mutation adapts slowly; crossover and mutation are the variation operators.
    mutation_rate = min(0.14, 0.01 + 0.001 * (generation // 5))
    while len(next_population) < len(island.population):
        left = island.rng.choice(parent_pool)
        right = island.rng.choice(parent_pool)
        if n > 1 and island.rng.random() < 0.5:
            cut = island.rng.randrange(1, n)
            child = list(left[:cut] + right[cut:])
        else:
            child = [left[i] if island.rng.getrandbits(1) else right[i] for i in range(n)]

        for i in range(n):
            if island.rng.random() < mutation_rate:
                child[i] = not child[i]
        next_population.append(tuple(child))

    # Deterministic M-311 innovation: visit every one-bit neighbor of a fixed
    # anchor in coordinate order. The probe is evaluated next generation.
    if island.probe_anchor is None or len(island.probe_anchor) != n:
        island.probe_anchor = best
        island.probe_cursor = generation % n
    probe_coordinate = island.probe_cursor
    innovation_probe = _probe_assignment(island.probe_anchor, probe_coordinate)
    next_population[elite_count] = innovation_probe
    if probe_coordinate + 1 == n:
        island.probe_anchor = best
        island.probe_cursor = 0
    else:
        island.probe_cursor = probe_coordinate + 1

    # Diversity repair / resampling: replace duplicate-heavy tail with fresh
    # individuals, without touching elites or the scheduled innovation probe.
    unique = set(next_population)
    diversity_floor = max(2, len(next_population) // 3)
    if len(unique) < diversity_floor:
        for index in range(len(next_population) - 1, elite_count, -1):
            if len(unique) >= diversity_floor:
                break
            candidate = tuple(bool(island.rng.getrandbits(1)) for _ in range(n))
            next_population[index] = candidate
            unique.add(candidate)

    island.population = next_population
    return island, best_score, best, len(scored), len(unique)


def run_island_genetics(
    clauses: Sequence[Sequence[int]],
    variables: int,
    population: int = 128,
    seed: int = 311,
    generations: int = DEFAULT_GENERATIONS,
    stop_event: Event | None = None,
    on_generation: Callable[[dict], None] | None = None,
) -> dict:
    """Run 100 bounded islands; returns a SAT candidate or UNKNOWN.

    Each complete n-generation innovation cycle injects all n one-bit
    neighbors of one fixed anchor per island. The independent caller must
    re-run the original-CNF verifier before accepting a candidate. This
    neighborhood sweep is not exhaustive SAT search and proves no UNSAT
    result. No exhaustive fallback and no UNSAT inference are performed.
    """
    if variables < 1:
        raise ValueError("variables must be positive")
    if generations < 1:
        raise ValueError("generations must be positive")
    # Canonicalize once. All 1000 islands evaluate the same immutable,
    # lossless chunked Boolean problem; no lane scores a different formula.
    problem = encode_boolean_problem(clauses, variables)
    if not problem.coverage_exact:
        raise AssertionError("M-311 Boolean chunk coverage failed")
    lane_size = max(8, min(64, math.ceil(max(1, population) / LANE_COUNT)))
    islands = [_make_island(i, variables, lane_size, seed) for i in range(LANE_COUNT)]
    evaluations = 0
    best_score = -1
    best_candidate: tuple[bool, ...] | None = None
    best_lane = -1
    history = []

    with ThreadPoolExecutor(max_workers=min(LANE_COUNT, 32), thread_name_prefix="m311-lane") as pool:
        for generation in range(generations):
            if stop_event is not None and stop_event.is_set():
                break
            futures = [
                pool.submit(_evolve_one, island, problem, generation)
                for island in islands
            ]
            results = [future.result() for future in futures]
            islands = [item[0] for item in results]
            evaluations += sum(item[3] for item in results)
            generation_best = max(results, key=lambda item: (item[1], item[2]))
            if generation_best[1] > best_score:
                best_score, best_candidate = generation_best[1], generation_best[2]
                best_lane = generation_best[0].lane
            record = {
                "generation": generation,
                "lanes_active": LANE_COUNT,
                "evaluations": evaluations,
                "best_satisfied_clauses": best_score,
                "total_clauses": problem.clause_count,
                "boolean_encoding": problem.manifest(),
                "best_lane": best_lane,
                "diversity_min": min(item[4] for item in results),
                "logical_agents_addressable": LOGICAL_AGENT_COUNT,
                "logical_agents_per_lane": LOGICAL_AGENT_COUNT // LANE_COUNT,
                "innovation_coordinates_next": min(island.probe_cursor for island in islands),
            }
            history.append(record)
            if on_generation is not None:
                on_generation(record)
            if best_score == problem.clause_count:
                return {
                    "status": "CANDIDATE_FOUND",
                    "candidate": list(best_candidate or ()),
                    "best_lane": best_lane,
                    "generations": generation + 1,
                    "evaluations": evaluations,
                    "lanes_used": LANE_COUNT,
                    "lane_population": lane_size,
                    "materialized_population": LANE_COUNT * lane_size,
                    "logical_agents_addressable": LOGICAL_AGENT_COUNT,
                    "logical_agents_per_lane": LOGICAL_AGENT_COUNT // LANE_COUNT,
                    "boolean_encoding": problem.manifest(),
                    "history": history,
                }

    return {
        "status": "UNKNOWN",
        "candidate": list(best_candidate) if best_candidate is not None else None,
        "best_lane": best_lane,
        "generations": len(history),
        "evaluations": evaluations,
        "lanes_used": LANE_COUNT,
        "lane_population": lane_size,
        "materialized_population": LANE_COUNT * lane_size,
        "logical_agents_addressable": LOGICAL_AGENT_COUNT,
        "logical_agents_per_lane": LOGICAL_AGENT_COUNT // LANE_COUNT,
        "boolean_encoding": problem.manifest(),
        "history": history,
    }
