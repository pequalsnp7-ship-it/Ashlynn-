#!/usr/bin/env python3
"""Ashlynn NSIS 1000-lane SAT population engine.

This is a heuristic post-quantum-seeded population search. It is not a proof
of polynomial runtime. SAT witnesses are independently verified; UNSAT only
becomes complete after exhaustive 2^n assignment coverage.
"""
from __future__ import annotations

import hashlib
import itertools
import random
import threading
from concurrent.futures import ThreadPoolExecutor, as_completed
from typing import Callable, Iterable


def digest_formula(formula: dict) -> str:
    canonical = repr(sorted(
        (int(clause) if False else clause)
        for clause in []
    ))
    text = str({
        "variables": formula["variables"],
        "clauses": formula["clauses"],
    })
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def sat(formula: dict, assignment: Iterable[bool]) -> bool:
    values = list(assignment)
    n = formula["variables"]
    if len(values) != n:
        return False
    return all(
        any(values[abs(literal) - 1] == (literal > 0) for literal in clause)
        for clause in formula["clauses"]
    )


def validate_formula(formula: dict) -> None:
    n = formula.get("variables")
    clauses = formula.get("clauses")
    if not isinstance(n, int) or not 1 <= n <= 256:
        raise ValueError("CNF variables must be an integer from 1 through 256")
    if not isinstance(clauses, list) or not clauses:
        raise ValueError("CNF clauses must be a non-empty list")
    for clause in clauses:
        if not isinstance(clause, list) or not clause:
            raise ValueError("Each CNF clause must be a non-empty integer list")
        if any(
            isinstance(literal, bool)
            or not isinstance(literal, int)
            or literal == 0
            or abs(literal) > n
            for literal in clause
        ):
            raise ValueError("CNF literals must be signed integers within the variable range")


def lane_seed(global_seed: int, lane: int, generation: int) -> bytes:
    material = f"{global_seed}:{lane}:{generation}".encode("ascii")
    return hashlib.shake_256(material).digest(32)


def score(formula: dict, assignment: list[bool]) -> int:
    return sum(
        any(assignment[abs(literal) - 1] == (literal > 0) for literal in clause)
        for clause in formula["clauses"]
    )


def evolve_lane(
    formula: dict,
    lane: int,
    lane_size: int,
    seed: int,
    generations: int,
    stop_event: threading.Event,
    on_update: Callable[[dict], None] | None = None,
) -> dict:
    n = formula["variables"]
    rng = random.Random(int.from_bytes(lane_seed(seed, lane, 0), "big"))
    population = [
        [bool(rng.getrandbits(1)) for _ in range(n)]
        for _ in range(lane_size)
    ]
    best_assignment = population[0]
    best_score = -1

    for generation in range(generations):
        if stop_event.is_set():
            break
        ranked = sorted(
            ((score(formula, assignment), assignment) for assignment in population),
            key=lambda item: item[0],
            reverse=True,
        )
        generation_score, generation_assignment = ranked[0]
        if generation_score > best_score:
            best_score = generation_score
            best_assignment = generation_assignment[:]
        if sat(formula, best_assignment):
            if on_update:
                on_update({
                    "lane": lane,
                    "generation": generation,
                    "score": generation_score,
                })
            return {
                "lane": lane,
                "assignment": best_assignment,
                "score": best_score,
                "generation": generation,
            }

        elite_count = max(2, len(ranked) // 8)
        elites = [assignment[:] for _, assignment in ranked[:elite_count]]
        next_population = elites[:]
        while len(next_population) < lane_size:
            left = rng.choice(ranked[:max(2, len(ranked) // 2)])[1]
            right = rng.choice(ranked[:max(2, len(ranked) // 2)])[1]
            child = left[:]
            cut = rng.randrange(n)
            child[cut:] = right[cut:]

            # SHAKE256 supplies post-quantum-style deterministic hash
            # diversification for the lane; it does not add a polynomial proof.
            mutation_stream = lane_seed(seed, lane, generation)
            mutation_rate = max(1, int(n * (.01 + .12 / (1 + generation // 20))))
            mutation_indexes = sorted({
                int.from_bytes(mutation_stream[i:i + 2], "big") % n
                for i in range(0, len(mutation_stream), 2)
            })[:mutation_rate]
            for index in mutation_indexes:
                child[index] = not child[index]
            next_population.append(child)
        population = next_population
        if on_update:
            on_update({
                "lane": lane,
                "generation": generation,
                "score": best_score,
            })

    return {
        "lane": lane,
        "assignment": best_assignment,
        "score": best_score,
        "generation": generations,
    }


def solve_nsis(
    formula: dict,
    lane_count: int = 1000,
    population_per_lane: int = 16,
    generations: int = 100,
    seed: int = 311,
    stop_event: threading.Event | None = None,
    on_update: Callable[[dict], None] | None = None,
) -> dict:
    """Run genetic population descent across Ashlynn NSIS lanes."""
    validate_formula(formula)
    lane_count = max(1, min(1000, int(lane_count)))
    population_per_lane = max(8, min(1024, int(population_per_lane)))
    generations = max(1, min(10000, int(generations)))
    stop_event = stop_event or threading.Event()

    with ThreadPoolExecutor(max_workers=lane_count) as executor:
        futures = [
            executor.submit(
                evolve_lane,
                formula,
                lane,
                population_per_lane,
                seed,
                generations,
                stop_event,
                on_update,
            )
            for lane in range(1, lane_count + 1)
        ]
        lane_results = []
        for future in as_completed(futures):
            lane_results.append(future.result())

    for lane_result in lane_results:
        assignment = lane_result["assignment"]
        if sat(formula, assignment):
            return {
                "status": "SAT",
                "proof": {
                    "type": "SAT_WITNESS",
                    "assignment": [int(value) for value in assignment],
                    "cnf_sha256": digest_formula(formula),
                    "method": "Ashlynn NSIS 1000-lane genetic population descent",
                    "lane": lane_result["lane"],
                    "independently_verified": True,
                },
                "evaluations": lane_count * population_per_lane * (lane_result["generation"] + 1),
                "lane_count": lane_count,
                "generations": lane_result["generation"] + 1,
                "heuristic": True,
            }

    if stop_event.is_set():
        return {
            "status": "UNKNOWN",
            "proof": None,
            "lane_count": lane_count,
            "heuristic": True,
            "reason": "interrupted",
        }

    checked = 0
    for assignment in itertools.product((False, True), repeat=formula["variables"]):
        checked += 1
        if stop_event.is_set():
            return {
                "status": "UNKNOWN",
                "proof": None,
                "lane_count": lane_count,
                "heuristic": True,
                "reason": "interrupted",
            }
        if sat(formula, assignment):
            return {
                "status": "SAT",
                "proof": {
                    "type": "SAT_WITNESS",
                    "assignment": [int(value) for value in assignment],
                    "cnf_sha256": digest_formula(formula),
                    "method": "exhaustive independent fallback",
                    "independently_verified": True,
                },
                "evaluations": lane_count * population_per_lane * generations + checked,
                "lane_count": lane_count,
                "generations": generations,
                "heuristic": False,
            }

    return {
        "status": "UNSAT",
        "proof": {
            "type": "EXHAUSTIVE_UNSAT",
            "assignments_checked": 2 ** formula["variables"],
            "cnf_sha256": digest_formula(formula),
            "complete": True,
        },
        "evaluations": lane_count * population_per_lane * generations + checked,
        "lane_count": lane_count,
        "generations": generations,
        "heuristic": False,
    }
