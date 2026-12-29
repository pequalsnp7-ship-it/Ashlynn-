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

from m311_spectral_bridge import (
    CoupledM311State, EigenspaceSelectionCertificate, certify_candidate_eigenspace,
    decode_assignment, encode_assignment, encode_cnf, mutate_geometry,
)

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
    geometry: CoupledM311State
    assignment_frames: tuple
    violations: int
    coupling_energy: int
    principal_eigenvalue: float
    trace_square: int
    trace: int
    eigenspace_alignment_lower: Fraction
    spectral_separation_lower: Fraction
    spectral_matrix_sha256: str | None
    spectral_certificate: EigenspaceSelectionCertificate | None

    @property
    def spectral_certificate_receipt(self) -> dict[str, Any] | None:
        cert = self.spectral_certificate
        if cert is None:
            return None
        return {
            "matrix_sha256": cert.matrix_sha256,
            "eigenvalue_lower": str(cert.eigenvalue_lower),
            "eigenvalue_upper": str(cert.eigenvalue_upper),
            "rayleigh_quotient": str(cert.rayleigh_quotient),
            "residual_norm_upper": str(cert.residual_norm_upper),
            "sin_angle_upper": str(cert.sin_angle_upper),
            "alignment_lower": str(cert.alignment_lower),
            "spectral_separation_lower": str(cert.spectral_separation_lower),
            "simple_top_eigenspace": cert.simple_top_eigenspace,
        }

    @property
    def spectral_score(self) -> Fraction:
        return self.eigenspace_alignment_lower

    @property
    def rank_key(self) -> tuple:
        # Run46 ordering: certified top-eigenspace alignment and separation
        # lead the within-front key; original-CNF verification remains separate.
        return (-self.eigenspace_alignment_lower, -self.spectral_separation_lower,
            self.violations, self.coupling_energy, self.principal_eigenvalue,
            self.trace_square, self.trace, tuple(self.bits))


def _pareto_dominates(left: Individual, right: Individual) -> bool:
    no_worse = (left.violations <= right.violations
        and left.coupling_energy <= right.coupling_energy
        and left.eigenspace_alignment_lower >= right.eigenspace_alignment_lower
        and left.spectral_separation_lower >= right.spectral_separation_lower)
    strictly_better = (left.violations < right.violations
        or left.coupling_energy < right.coupling_energy
        or left.eigenspace_alignment_lower > right.eigenspace_alignment_lower
        or left.spectral_separation_lower > right.spectral_separation_lower)
    return no_worse and strictly_better


def pareto_survival_order(population: list[Individual]) -> list[Individual]:
    """Run46 O(N²) nondominated-front survival over SAT, IHO, and certified spectrum."""
    count = len(population)
    if count < 2:
        return list(population)
    dominates: list[list[int]] = [[] for _ in range(count)]
    domination_count = [0] * count
    for i in range(count):
        for j in range(i+1, count):
            if _pareto_dominates(population[i], population[j]):
                dominates[i].append(j)
                domination_count[j] += 1
            elif _pareto_dominates(population[j], population[i]):
                dominates[j].append(i)
                domination_count[i] += 1
    front = [i for i, degree in enumerate(domination_count) if degree == 0]
    ordered: list[Individual] = []
    while front:
        front.sort(key=lambda i: population[i].rank_key)
        ordered.extend(population[i] for i in front)
        next_front: list[int] = []
        for i in front:
            for j in dominates[i]:
                domination_count[j] -= 1
                if domination_count[j] == 0:
                    next_front.append(j)
        front = next_front
    return ordered


class BooleanPopulation:
    """M-311 factor/Plucker/IHO population with Run46 certified eigenspace survival."""
    MAX_CERTIFIED_FACTOR_NODES = 32

    def __init__(self, variables: int, clauses: list[list[int]], population: int, seed: int):
        self.n, self.clauses = variables, clauses
        self.size = max(16, min(4096, population))
        self.rng = random.Random(seed)
        signed_clauses = tuple(tuple((abs(lit)-1, lit > 0) for lit in clause)
                               for clause in clauses)
        self.source_geometry = CoupledM311State.seed(encode_cnf(variables, signed_clauses))
        self.factor_nodes = len(self.source_geometry.source.factors)
        self.spectral_enabled = 0 < self.factor_nodes <= self.MAX_CERTIFIED_FACTOR_NODES
        self.members = [self._individual(
            [bool(self.rng.getrandbits(1)) for _ in range(variables)],
            mutate_geometry(self.source_geometry, seed+i+1))
            for i in range(self.size)]
        self.generation = 0
        self.last_prune_proofs: list[dict[str, Any]] = []

    def _score(self, bits: list[bool]) -> int:
        return sum(any(bits[abs(lit)-1] == (lit > 0) for lit in clause)
                   for clause in self.clauses)

    def _individual(self, bits: list[bool], geometry: CoupledM311State) -> Individual:
        assignment = tuple(bool(x) for x in bits)
        frames = encode_assignment(assignment)
        if decode_assignment(frames) != assignment:
            raise ValueError("assignment Plucker frame failed exact round trip")
        if not geometry.invariant_report():
            raise ValueError("candidate geometry failed source/Plucker invariants")
        trace, trace_square = geometry.spectral_invariants()
        if self.spectral_enabled:
            eigenvalues, _ = geometry.eigensystem()
            principal = eigenvalues[0] if eigenvalues else 0.0
            cert = certify_candidate_eigenspace(geometry, assignment, bits=20)
        else:
            # Do not run an uncertified dense eigensolver beyond the declared cap.
            principal = 0.0
            cert = None
        alignment = cert.alignment_lower if cert is not None else Fraction(-1)
        separation = cert.spectral_separation_lower if cert is not None else Fraction(-1)
        chart_state = [chart.bivector.as_tuple() for chart in geometry.charts]
        digest = sha256(canonical({"assignment": [int(x) for x in assignment],
                                   "plucker_charts": chart_state}))
        score = self._score(bits)
        return Individual(bits[:], score, digest, geometry, frames,
            len(self.clauses)-score, geometry.coupling_energy(), principal,
            trace_square, trace, alignment, separation,
            cert.matrix_sha256 if cert is not None else None, cert)

    def evolve(self, pruner: DeepNodePruner | None = None) -> Individual:
        ranked = pareto_survival_order(self.members)
        elite_count = max(2, self.size//10)
        next_gen = list(ranked[:elite_count])
        self.last_prune_proofs = []
        attempts = 0
        # Bounded offspring generation: pruned prefix branches are not scored or
        # admitted. If the branch budget is exhausted, retain ranked survivors.
        while len(next_gen) < self.size and attempts < self.size*8:
            attempts += 1
            pool = ranked[:max(elite_count, self.size//2)]
            p1, p2 = self.rng.choice(pool), self.rng.choice(pool)
            child = p1.bits[:]
            if self.n > 1 and self.rng.random() < 0.8:
                cut = self.rng.randrange(1, self.n)
                child[cut:] = p2.bits[cut:]
            mutation_rate = min(0.20, 0.01+0.02*(self.generation % 10)/9)
            for i in range(self.n):
                if self.rng.random() < mutation_rate:
                    child[i] = not child[i]
            if self.n and self.rng.random() < 0.15:
                j = self.rng.randrange(self.n)
                child[j] = not child[j]
            if pruner is not None and self.n:
                prefix = max(1, min(self.n, max(1, self.n // 3)))
                partial = {"assignment": {str(i + 1): child[i] for i in range(prefix)}}
                parent_hash = sha256(canonical({"parents": [p1.digest, p2.digest]}))
                node_hash = DeepNodePruner.commitment(prefix, partial, parent_hash)
                node = MerkleNode(node_hash, prefix, partial, parent_hash)
                was_pruned, certificate = pruner.inspect(node, self.n, self.clauses)
                if was_pruned:
                    if certificate is not None:
                        self.last_prune_proofs.append(certificate)
                    continue
            mask = tuple(bool(self.rng.getrandbits(1)) for _ in p1.geometry.charts)
            geometry = p1.geometry.recombine(p2.geometry, mask)
            geometry = mutate_geometry(geometry,
                self.rng.randrange(1 << 30) + self.generation*131071)
            next_gen.append(self._individual(child, geometry))
        unique: dict[str, Individual] = {};
        for item in next_gen:
            unique.setdefault(item.digest, item)
        for item in ranked:
            if len(unique) >= self.size:
                break
            unique.setdefault(item.digest, item)
        distinct = list(unique.values())
        self.members = pareto_survival_order(distinct)
        if not self.members:
            raise RuntimeError("M-311 population unexpectedly became empty")
        if len(self.members) < self.size:
            self.members += [self.members[i % len(self.members)]
                             for i in range(self.size-len(self.members))]
        self.members = self.members[:self.size]
        self.generation += 1
        return self.members[0]

    @property
    def certified_spectral_count(self) -> int:
        return sum(1 for x in self.members if x.spectral_matrix_sha256 is not None)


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

    @staticmethod
    def commitment(depth: int, state: dict[str, Any],
                   parent_hash: str | None) -> str:
        return sha256(canonical({"depth": depth, "state": state,
                                 "parent_hash": parent_hash}))

    def inspect(self, node: MerkleNode, variables: int,
                clauses: list[list[int]]) -> tuple[bool, dict[str, Any] | None]:
        expected = self.commitment(node.depth, node.state, node.parent_hash)
        if node.node_hash != expected:
            raise ValueError("Merkle node hash does not commit to its depth/state/parent")
        assignment = node.state.get("assignment", {})
        if not isinstance(assignment, dict):
            raise ValueError("partial assignment must be a variable map")
        for key, value in assignment.items():
            if (not isinstance(key, str) or not key.isdigit()
                or not 1 <= int(key) <= variables or type(value) is not bool):
                raise ValueError("partial assignment contains an invalid variable/value")
        state_key = sha256(canonical({"depth": node.depth, "state": node.state}))
        if state_key in self.seen:
            proof = {"kind": "EXACT_DUPLICATE_STATE", "state_hash": state_key,
                     "node_hash": node.node_hash}
            self.pruned.append(proof)
            return True, proof
        self.seen.add(state_key)
        for index, clause in enumerate(clauses):
            # A partial assignment falsifies a clause iff every literal is assigned
            # and every assigned value makes that literal false.
            falsified = all(
                str(abs(lit)) in assignment and
                assignment[str(abs(lit))] != (lit > 0)
                for lit in clause
            )
            if falsified:
                proof = {"kind": "FALSIFIED_CLAUSE", "clause_index": index,
                         "clause": clause, "assignment": assignment,
                         "node_hash": node.node_hash, "parent_hash": node.parent_hash}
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
                  population: int = 256, seed: int = 311) -> dict[str, Any]:
        n, clauses = validate_cnf(formula)
        formula_hash = sha256(canonical({"variables": n, "clauses": clauses}))
        factor_nodes = sum(len(clause) for clause in clauses)
        # Dense exact certification is deliberately bounded. Larger instances
        # still run the Boolean/IHO population, but uncertified spectrum is
        # marked inactive rather than replaced by a fabricated score.
        spectral_enabled = 0 < factor_nodes <= BooleanPopulation.MAX_CERTIFIED_FACTOR_NODES
        spectral_cost = (max(1, factor_nodes)**3 * 20 if spectral_enabled
                         else max(1, factor_nodes)**2)
        population_size = max(16, min(4096, int(population),
            max(16, 2_000_000 // spectral_cost)))
        # Budget the cubic LDL/Jacobi work across the active lanes.
        active_lanes = min(self.lanes, max(1,
            2_000_000 // (population_size * spectral_cost)))
        generation_budget = max(1, min(100_000, generations))
        self.ledger.append("SAT_CAMPAIGN_STARTED", {
            "cnf_sha256": formula_hash, "variables": n, "clauses": len(clauses),
            "literal_factor_nodes": factor_nodes, "generations_per_lane": generation_budget,
            "population_per_lane": population_size, "active_lanes": active_lanes,
            "seed": seed, "spectral_mode": "RUN46_EXACT_DYADIC_TOP_EIGENSPACE" if spectral_enabled
                else "UNCERTIFIED_FACTOR_COUNT_CAP"})

        cancel = threading.Event()

        def run_lane(lane: int) -> dict[str, Any]:
            pop = BooleanPopulation(n, clauses, population_size, seed + lane)
            pruner = DeepNodePruner()
            prune_records = 0
            for _ in range(generation_budget):
                if cancel.is_set():
                    best = pop.members[0]
                    return {"status": "CANCELLED", "lane": lane, "generation": pop.generation,
                        "best_satisfied_clauses": max((x.score for x in pop.members), default=0),
                        "deep_nodes_pruned": len(pruner.pruned),
                        "certified_eigenspace_candidates": pop.certified_spectral_count,
                        "best_alignment_lower": str(best.eigenspace_alignment_lower),
                        "best_matrix_sha256": best.spectral_matrix_sha256,
                        "best_spectral_certificate": best.spectral_certificate_receipt}
                best = pop.evolve(pruner)
                for certificate in pop.last_prune_proofs:
                    if prune_records >= 16:
                        break
                    self.ledger.append("DEEP_NODE_PRUNED", {
                        "lane": lane, "node_hash": certificate.get("node_hash"),
                        "depth": certificate.get("depth", max(1, n // 3)),
                        "certificate": certificate})
                    prune_records += 1
                if verify_sat_witness(n, clauses, best.bits):
                    return {"status": "SAT", "lane": lane,
                        "assignment": [bool(v) for v in best.bits],
                        "generation": pop.generation,
                        "deep_nodes_pruned": len(pruner.pruned),
                        "certified_eigenspace_candidates": pop.certified_spectral_count,
                        "best_alignment_lower": str(best.eigenspace_alignment_lower),
                        "best_matrix_sha256": best.spectral_matrix_sha256,
                        "best_spectral_certificate": best.spectral_certificate_receipt}
            best = pop.members[0]
            return {"status": "UNKNOWN", "lane": lane, "generation": pop.generation,
                "best_satisfied_clauses": max((x.score for x in pop.members), default=0),
                "deep_nodes_pruned": len(pruner.pruned),
                "certified_eigenspace_candidates": pop.certified_spectral_count,
                "best_alignment_lower": str(best.eigenspace_alignment_lower),
                "best_matrix_sha256": best.spectral_matrix_sha256,
                "best_spectral_certificate": best.spectral_certificate_receipt}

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
                "method": "M311_PARALLEL_BOOLEAN_PLUCKER_IHO_CERTIFIED_EIGENSPACE",
                "winning_lane": winner["lane"], "generation": winner["generation"],
                "deep_nodes_pruned": winner["deep_nodes_pruned"],
                "certified_eigenspace_candidates": winner["certified_eigenspace_candidates"],
                "spectral_ranking_active": winner["certified_eigenspace_candidates"] > 0,
                "alignment_lower": winner["best_alignment_lower"],
                "matrix_sha256": winner["best_matrix_sha256"],
                "eigenspace_certificate": winner["best_spectral_certificate"],
                "assignment_plucker_frames": [list(frame.coordinates)
                    for frame in encode_assignment(tuple(bool(v) for v in winner["assignment"]))]}
            artifact_hash = sha256(canonical(artifact))
            self.ledger.append("SAT_WITNESS_VERIFIED", {"artifact": artifact,
                "artifact_sha256": artifact_hash})
            return {"status": "SAT", "artifact": artifact,
                "artifact_sha256": artifact_hash, "active_lanes": active_lanes,
                "lanes_completed": len(outcomes), "merkle_root": self.ledger.root}

        outcome = {"status": "UNKNOWN",
            "reason": "All bounded M-311 population lanes ended without a verified witness; no UNSAT inference is permitted.",
            "active_lanes": active_lanes, "lanes_completed": len(outcomes),
            "best_satisfied_clauses": max((x.get("best_satisfied_clauses", 0) for x in outcomes), default=0),
            "total_clauses": len(clauses),
            "deep_nodes_pruned": sum(x.get("deep_nodes_pruned", 0) for x in outcomes),
            "certified_eigenspace_candidates": sum(
                x.get("certified_eigenspace_candidates", 0) for x in outcomes),
            "spectral_ranking_active": any(
                x.get("certified_eigenspace_candidates", 0) > 0 for x in outcomes)}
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
