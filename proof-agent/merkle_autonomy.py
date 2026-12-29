#!/usr/bin/env python3
"""Merkle-rooted autonomous coordinator for Ashlynn NSIS / M-311.

100 lanes are schedulable execution lanes; 77 trillion is a logical capacity
label, never a claim that that many processes or agents are instantiated.
Heuristic SAT exploration returns SAT only with an independently checked
witness. It returns UNKNOWN on exhaustion of its budget; it never fabricates
UNSAT and never silently falls back to exhaustive enumeration.
"""
from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor, as_completed
from dataclasses import asdict, dataclass
from fractions import Fraction
import argparse
import hashlib
import json
import random
import threading
import time
from pathlib import Path
from typing import Any, Callable, Iterable

LOGICAL_AGENT_CAPACITY = 77_000_000_000_000
MAX_LANES = 100
ENGINE_VERSION = "m311-merkle-autonomy/0.1"


def canonical(value: Any) -> bytes:
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def sha256(value: bytes) -> str:
    return hashlib.sha256(value).hexdigest()


def merkle_digest(value: bytes) -> str:
    # SHA3-256 is used for the tamper-evident work ledger; this is hash-based
    # integrity, not a post-quantum digital signature or an external timestamp.
    return hashlib.sha3_256(value).hexdigest()


class MerkleLedger:
    """Append-only content-addressed event ledger with a reproducible root."""
    def __init__(self) -> None:
        self._leaves: list[str] = []
        self._records: list[dict[str, Any]] = []
        self._lock = threading.RLock()

    def append(self, kind: str, payload: dict[str, Any]) -> str:
        with self._lock:
            record = {"seq": len(self._records), "time_ns": time.time_ns(),
                      "kind": kind, "payload": payload}
            leaf = merkle_digest(canonical(record))
            self._records.append(record)
            self._leaves.append(leaf)
            return leaf

    @property
    def root(self) -> str:
        with self._lock:
            level = list(self._leaves)
        if not level:
            return merkle_digest(b"")
        while len(level) > 1:
            if len(level) % 2:
                level.append(level[-1])
            level = [merkle_digest(bytes.fromhex(level[i]) + bytes.fromhex(level[i + 1]))
                     for i in range(0, len(level), 2)]
        return level[0]

    def inclusion_proof(self, index: int) -> dict[str, Any]:
        """Return a compact Merkle path for one committed event."""
        with self._lock:
            level = list(self._leaves)
        if index < 0 or index >= len(level):
            raise IndexError("Merkle leaf index out of range")
        original = index
        steps: list[dict[str, str]] = []
        while len(level) > 1:
            if len(level) % 2:
                level.append(level[-1])
            sibling = index - 1 if index % 2 else index + 1
            steps.append({"side": "left" if index % 2 else "right",
                          "hash": level[sibling]})
            level = [merkle_digest(bytes.fromhex(level[i]) + bytes.fromhex(level[i + 1]))
                     for i in range(0, len(level), 2)]
            index //= 2
        return {"index": original, "leaf_hash": self._leaves[original], "steps": steps}

    @staticmethod
    def verify_inclusion(leaf_hash: str, proof: dict[str, Any], expected_root: str) -> bool:
        current = leaf_hash
        for step in proof.get("steps", []):
            sibling = step["hash"]
            if step["side"] == "left":
                current = merkle_digest(bytes.fromhex(sibling) + bytes.fromhex(current))
            elif step["side"] == "right":
                current = merkle_digest(bytes.fromhex(current) + bytes.fromhex(sibling))
            else:
                return False
        return current == expected_root

    def export(self) -> dict[str, Any]:
        with self._lock:
            records = list(self._records)
            leaves = list(self._leaves)
        return {"format": "M311-MERKLE-LEDGER-SHA3-256-1", "root": self.root,
                "leaf_hashes": leaves, "records": records}


@dataclass(frozen=True)
class WorkItem:
    work_id: str
    domain: str
    title: str
    payload: dict[str, Any]
    priority: int = 0


@dataclass
class LaneResult:
    lane: int
    work_id: str
    status: str
    detail: str
    artifact_hash: str | None = None


def validate_spectral_profile(profile: dict[str, Any]) -> tuple[Fraction, int, tuple[Fraction, ...]]:
    """Read exact rational spectral data; floats are deliberately rejected."""
    if not isinstance(profile, dict):
        raise ValueError("m311_spectral must be an object")
    def rational(value: Any) -> Fraction:
        if (not isinstance(value, list) or len(value) != 2 or
                any(type(x) is not int for x in value) or value[1] <= 0):
            raise ValueError("spectral rationals must be [integer_numerator, positive_denominator]")
        return Fraction(value[0], value[1])
    eigenvalue = rational(profile.get("eigenvalue"))
    dimension = profile.get("eigenspace_dimension")
    vector = profile.get("eigenvector")
    if type(dimension) is not int or dimension < 0:
        raise ValueError("eigenspace_dimension must be a nonnegative integer")
    if not isinstance(vector, list) or len(vector) != 4:
        raise ValueError("eigenvector must contain exactly four rational coordinates")
    return eigenvalue, dimension, tuple(rational(x) for x in vector)


def boolean_plucker_projection(bits: list[bool]) -> tuple[int, int, int, int, int, int]:
    """Eight-bit parity projection used only for ranking, never SAT semantics."""
    features = [bool(bits[i]) if i < len(bits) else False for i in range(8)]
    u = [int(x) for x in features[:4]]
    v = [int(x) for x in features[4:]]
    p12 = u[0] * v[1] - u[1] * v[0]
    p13 = u[0] * v[2] - u[2] * v[0]
    p14 = u[0] * v[3] - u[3] * v[0]
    p23 = u[1] * v[2] - u[2] * v[1]
    p24 = u[1] * v[3] - u[3] * v[1]
    p34 = u[2] * v[3] - u[3] * v[2]
    assert p12 * p34 - p13 * p24 + p14 * p23 == 0
    return (p12, p13, p14, p23, p24, p34)


def m311_spectral_participation(bits: list[bool],
        profile: dict[str, Any]) -> Fraction:
    """Exact score matching M311_Spectral_Population_Ranking.lean."""
    eigenvalue, dimension, eigenvector = validate_spectral_profile(profile)
    plucker = boolean_plucker_projection(bits)
    vector_mass = sum((abs(x) for x in eigenvector), Fraction(0))
    plucker_mass = sum(abs(x) for x in plucker)
    return (abs(eigenvalue) * dimension *
        (1 + vector_mass) * (1 + plucker_mass))


def verify_sat_witness(variables: int, clauses: list[list[int]], assignment: list[bool]) -> bool:
    if len(assignment) != variables or any(type(v) is not bool for v in assignment):
        return False
    for clause in clauses:
        if not clause:
            return False
        if not any(assignment[abs(lit) - 1] == (lit > 0) for lit in clause):
            return False
    return True


def validate_cnf(formula: dict[str, Any]) -> tuple[int, list[list[int]]]:
    n = formula.get("variables")
    clauses = formula.get("clauses")
    if type(n) is not int or not 1 <= n <= 65_536 or not isinstance(clauses, list):
        raise ValueError("CNF requires 1..65,536 variables and a clause list")
    for clause in clauses:
        if not isinstance(clause, list):
            raise ValueError("CNF clauses must be literal lists (an empty clause is false)")
        if any(type(lit) is not int or lit == 0 or abs(lit) > n for lit in clause):
            raise ValueError("CNF literals must be nonzero signed variable indices")
    return n, clauses


@dataclass
class Individual:
    bits: list[bool]
    score: int
    digest: str
    spectral_score_num: int = 0
    spectral_score_den: int = 1

    @property
    def spectral_score(self) -> Fraction:
        return Fraction(self.spectral_score_num, self.spectral_score_den)


class BooleanPopulation:
    """Boolean fitness plus exact-rational M-311 spectral participation ranking."""
    def __init__(self, variables: int, clauses: list[list[int]], population: int,
                 seed: int, evaluator: Callable[[list[bool]], Fraction] | None = None):
        self.n, self.clauses = variables, clauses
        self.size = max(16, min(4096, population))
        self.rng = random.Random(seed)
        self.evaluator = evaluator
        self.members = [self._individual([bool(self.rng.getrandbits(1)) for _ in range(variables)])
                        for _ in range(self.size)]
        self.generation = 0

    def _score(self, bits: list[bool]) -> int:
        return sum(any(bits[abs(lit) - 1] == (lit > 0) for lit in clause)
                   for clause in self.clauses)

    def _individual(self, bits: list[bool]) -> Individual:
        spectral = self.evaluator(bits) if self.evaluator else Fraction(0)
        spectral = Fraction(spectral)
        return Individual(bits, self._score(bits),
            sha256(canonical([int(x) for x in bits])),
            spectral.numerator, spectral.denominator)

    @staticmethod
    def rank_key(item: Individual) -> tuple[int, Fraction, str]:
        # Boolean clause fitness remains primary; spectral participation is an
        # actual secondary selection coordinate, not diagnostic-only telemetry.
        return (item.score, item.spectral_score, item.digest)

    def evolve(self) -> Individual:
        ranked = sorted(self.members, key=self.rank_key, reverse=True)
        elite_count = max(2, self.size // 10)
        next_gen = [Individual(x.bits[:], x.score, x.digest,
            x.spectral_score_num, x.spectral_score_den) for x in ranked[:elite_count]]
        # Selection pressure, recombination, mutation, dithering, and diversity retention.
        while len(next_gen) < self.size:
            pool = ranked[:max(elite_count, self.size // 2)]
            p1, p2 = self.rng.choice(pool), self.rng.choice(pool)
            child = p1.bits[:]
            if self.n > 1 and self.rng.random() < 0.8:
                cut = self.rng.randrange(1, self.n)
                child[cut:] = p2.bits[cut:]
            mutation_rate = min(0.20, 0.01 + 0.02 * (self.generation % 10) / 9)
            for i in range(self.n):
                if self.rng.random() < mutation_rate:
                    child[i] = not child[i]
            # Dither one randomly selected bit to maintain exploration.
            if self.n and self.rng.random() < 0.15:
                j = self.rng.randrange(self.n)
                child[j] = not child[j]
            next_gen.append(self._individual(child))
        # Preserve distinct genomes before filling duplicate slots.
        unique: dict[str, Individual] = {}
        for item in next_gen:
            unique.setdefault(item.digest, item)
        if len(unique) < self.size:
            for item in ranked:
                unique.setdefault(item.digest, item)
                if len(unique) >= self.size:
                    break
        distinct = list(unique.values())
        # Keep configured population width when the Boolean space is small.
        self.members = (distinct + [distinct[i % len(distinct)] for i in range(self.size - len(distinct))])[:self.size]
        self.generation += 1
        return max(self.members, key=self.rank_key)


@dataclass(frozen=True)
class MerkleNode:
    node_hash: str
    depth: int
    state: dict[str, Any]
    parent_hash: str | None


class DeepNodePruner:
    """Only prune with a checkable contradiction or exact-state deduplication.

    Fitness, age, or low population rank are never accepted as pruning proofs.
    """
    def __init__(self) -> None:
        self.seen: set[str] = set()
        self.pruned: list[dict[str, Any]] = []

    def inspect(self, node: MerkleNode, variables: int,
                clauses: list[list[int]]) -> tuple[bool, dict[str, Any] | None]:
        state_key = sha256(canonical(node.state))
        if state_key in self.seen:
            proof = {"kind": "EXACT_DUPLICATE_STATE", "state_hash": state_key}
            self.pruned.append(proof)
            return True, proof
        self.seen.add(state_key)
        assignment = node.state.get("assignment", {})
        for index, clause in enumerate(clauses):
            # A partial assignment falsifies a clause iff every literal is assigned
            # and every assigned value makes that literal false.
            falsified = all(
                str(abs(lit)) in assignment and
                bool(assignment[str(abs(lit))]) != (lit > 0)
                for lit in clause
            )
            if falsified:
                proof = {"kind": "FALSIFIED_CLAUSE", "clause_index": index,
                         "clause": clause, "assignment": assignment}
                self.pruned.append(proof)
                return True, proof
        return False, None


class AshlynnAutonomy:
    """100-lane campaign coordinator and proof-artifact recorder."""
    def __init__(self, lanes: int = MAX_LANES, logical_capacity: int = LOGICAL_AGENT_CAPACITY,
                 ledger_path: str | None = None):
        self.lanes = max(1, min(MAX_LANES, int(lanes)))
        self.logical_capacity = int(logical_capacity)
        self.ledger = MerkleLedger()
        self.ledger_path = Path(ledger_path) if ledger_path else None
        self.items: list[WorkItem] = []
        self.results: list[LaneResult] = []
        self._lock = threading.RLock()
        self.ledger.append("ENGINE_CREATED", {"version": ENGINE_VERSION,
            "lanes": self.lanes, "logical_agent_capacity": self.logical_capacity,
            "capacity_is_virtual": True})

    def add(self, item: WorkItem) -> None:
        with self._lock:
            self.items.append(item)
            self.ledger.append("WORK_QUEUED", asdict(item))

    def solve_sat(self, formula: dict[str, Any], generations: int = 500,
                  population: int = 256, seed: int = 311,
                  spectral_profile: dict[str, Any] | None = None) -> dict[str, Any]:
        n, clauses = validate_cnf(formula)
        # Hash only the Boolean instance: spectral ranking metadata must never
        # change the identity or semantics of the CNF being certified.
        formula_hash = sha256(canonical({"variables": n, "clauses": clauses}))
        spectral_profile_hash = sha256(canonical(spectral_profile)) if spectral_profile is not None else None
        if spectral_profile is not None:
            validate_spectral_profile(spectral_profile)
        evaluator = (lambda bits: m311_spectral_participation(bits, spectral_profile)) if spectral_profile is not None else None
        # Bound per-campaign Boolean storage. Small CNFs use all 100 lanes;
        # larger formulas reduce population width/lane count rather than OOM.
        population_size = max(16, min(4096, int(population), max(16, 2_000_000 // n)))
        active_lanes = min(self.lanes, max(1, 2_000_000 // (population_size * n)))
        generation_budget = max(1, min(100_000, generations))
        self.ledger.append("SAT_CAMPAIGN_STARTED", {"cnf_sha256": formula_hash,
            "variables": n, "clauses": len(clauses), "generations_per_lane": generation_budget,
            "population_per_lane": population_size, "active_lanes": active_lanes, "seed": seed,
            "spectral_ranking_active": evaluator is not None,
            "spectral_profile_sha256": spectral_profile_hash})

        cancel = threading.Event()

        def run_lane(lane: int) -> dict[str, Any]:
            pop = BooleanPopulation(n, clauses, population_size, seed + lane, evaluator=evaluator)
            pruner = DeepNodePruner()
            prune_records = 0
            for _ in range(generation_budget):
                if cancel.is_set():
                    return {"status": "CANCELLED", "lane": lane, "generation": pop.generation,
                        "best_satisfied_clauses": max((x.score for x in pop.members), default=0),
                        "deep_nodes_pruned": len(pruner.pruned),
                        "best_spectral_score": str(max(pop.members, key=pop.rank_key).spectral_score)}
                best = pop.evolve()
                # Prefix assignments form partial subspace nodes. Only exact duplicate
                # states or a clause explicitly falsified by the fixed prefix are pruned.
                prefix = max(1, min(n, max(1, n // 3)))
                for candidate in pop.members[:min(4, len(pop.members))]:
                    partial = {"assignment": {str(i + 1): candidate.bits[i] for i in range(prefix)}}
                    node_hash = sha256(canonical(partial))
                    node = MerkleNode(node_hash, prefix, partial, None)
                    was_pruned, certificate = pruner.inspect(node, n, clauses)
                    if was_pruned and prune_records < 16:
                        self.ledger.append("DEEP_NODE_PRUNED", {
                            "lane": lane, "node_hash": node_hash, "depth": prefix,
                            "certificate": certificate})
                        prune_records += 1
                if verify_sat_witness(n, clauses, best.bits):
                    return {"status": "SAT", "lane": lane,
                        "assignment": [bool(v) for v in best.bits],
                        "generation": pop.generation,
                        "deep_nodes_pruned": len(pruner.pruned),
                        "best_spectral_score": str(max(pop.members, key=pop.rank_key).spectral_score)}
            return {"status": "UNKNOWN", "lane": lane, "generation": pop.generation,
                "best_satisfied_clauses": max((x.score for x in pop.members), default=0),
                "deep_nodes_pruned": len(pruner.pruned),
                "best_spectral_score": str(max(pop.members, key=pop.rank_key).spectral_score)}

        outcomes: list[dict[str, Any]] = []
        winner: dict[str, Any] | None = None
        with ThreadPoolExecutor(max_workers=active_lanes, thread_name_prefix="m311-sat-lane") as pool:
            futures = [pool.submit(run_lane, lane) for lane in range(active_lanes)]
            for future in as_completed(futures):
                result = future.result()
                outcomes.append(result)
                self.ledger.append("SAT_LANE_RESULT", result)
                if result["status"] == "SAT" and winner is None:
                    winner = result
                    cancel.set()

        if winner is not None:
            artifact = {"kind": "SAT_WITNESS", "cnf_sha256": formula_hash,
                "assignment": [int(v) for v in winner["assignment"]],
                "verified": verify_sat_witness(n, clauses, winner["assignment"]),
                "method": "M311_PARALLEL_BOOLEAN_POPULATION",
                "winning_lane": winner["lane"],
                "generation": winner["generation"],
                "deep_nodes_pruned": winner["deep_nodes_pruned"],
                "spectral_ranking_active": evaluator is not None,
                "spectral_profile_sha256": spectral_profile_hash,
                "spectral_score": winner.get("best_spectral_score", "0/1")}
            artifact_hash = sha256(canonical(artifact))
            self.ledger.append("SAT_WITNESS_VERIFIED", {"artifact": artifact,
                "artifact_sha256": artifact_hash})
            return {"status": "SAT", "artifact": artifact,
                "artifact_sha256": artifact_hash, "active_lanes": active_lanes,
                "lanes_completed": len(outcomes), "merkle_root": self.ledger.root}

        outcome = {"status": "UNKNOWN",
            "reason": "All bounded population lanes ended without a verified witness; no UNSAT inference is permitted.",
            "active_lanes": active_lanes, "lanes_completed": len(outcomes),
            "best_satisfied_clauses": max((x.get("best_satisfied_clauses", 0) for x in outcomes), default=0),
            "total_clauses": len(clauses),
            "deep_nodes_pruned": sum(x.get("deep_nodes_pruned", 0) for x in outcomes),
            "best_spectral_score": max((Fraction(x.get("best_spectral_score", "0")) for x in outcomes), default=Fraction(0)).__str__(),
            "spectral_ranking_active": evaluator is not None,
            "spectral_profile_sha256": spectral_profile_hash}
        self.ledger.append("SAT_CAMPAIGN_UNKNOWN", outcome)
        outcome["merkle_root"] = self.ledger.root
        return outcome

    def run_lanes(self, handler: Callable[[WorkItem, int], LaneResult]) -> list[LaneResult]:
        with self._lock:
            queue_items = sorted(self.items, key=lambda x: (-x.priority, x.work_id))
        if not queue_items:
            return []
        self.ledger.append("LANES_DISPATCHED", {"items": len(queue_items), "lanes": self.lanes})
        out: list[LaneResult] = []
        with ThreadPoolExecutor(max_workers=self.lanes, thread_name_prefix="m311-lane") as pool:
            futures = {pool.submit(handler, item, i % self.lanes): item
                       for i, item in enumerate(queue_items)}
            for future in as_completed(futures):
                item = futures[future]
                try:
                    result = future.result()
                except Exception as exc:
                    result = LaneResult(-1, item.work_id, "FAILED", f"{type(exc).__name__}: {exc}")
                out.append(result)
                self.ledger.append("LANE_RESULT", asdict(result))
        with self._lock:
            self.results.extend(out)
        return sorted(out, key=lambda x: (x.lane, x.work_id))

    def save(self, path: str | None = None) -> dict[str, Any]:
        target = Path(path) if path else self.ledger_path
        snapshot = {"engine": ENGINE_VERSION, "logical_agent_capacity": self.logical_capacity,
            "lanes": self.lanes, "merkle_ledger": self.ledger.export(),
            "results": [asdict(x) for x in self.results]}
        if target:
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(json.dumps(snapshot, indent=2, sort_keys=True), encoding="utf-8")
        return snapshot


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lanes", type=int, default=100)
    parser.add_argument("--formula", help="JSON file containing {variables, clauses}")
    parser.add_argument("--generations", type=int, default=500)
    parser.add_argument("--population", type=int, default=256)
    parser.add_argument("--seed", type=int, default=311)
    parser.add_argument("--ledger", default="m311-merkle-ledger.json")
    args = parser.parse_args()
    engine = AshlynnAutonomy(args.lanes, ledger_path=args.ledger)
    if args.formula:
        formula = json.loads(Path(args.formula).read_text(encoding="utf-8"))
        result = engine.solve_sat(formula, args.generations, args.population, args.seed)
        print(json.dumps(result, indent=2))
    else:
        print(json.dumps({"engine": ENGINE_VERSION, "lanes": engine.lanes,
            "logical_agent_capacity": engine.logical_capacity,
            "capacity_is_virtual": True, "status": "READY",
            "note": "Add SAT input or register proof/BTC work items; no theorem is claimed."}, indent=2))
    engine.save()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
