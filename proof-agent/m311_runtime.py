#!/usr/bin/env python3
"""Executable reference for the currently formalized M-311 coupled core.

Mirrors M311.CoupledPopulation.exactCoupledStep: K=n+m+1, Boolean violation
energy, SEB correlation, information diversity, exact integer Lagrangian,
consensus/transverse spectral participation, stable descending ranking, and
the first strictly descending one-bit population move.

Scope boundary: the current Lean unified bridge carries IHO/frequency and
Pluecker state as exact admissibility metadata but does not yet make them
causal inputs to Boolean candidate ranking. This runtime validates those
invariants without inventing the missing coupling law. It has no exhaustive
fallback and never declares UNSAT. No witness means UNKNOWN.
"""
from __future__ import annotations
import argparse, hashlib, json, random, sys
from dataclasses import dataclass
from fractions import Fraction
from pathlib import Path
from typing import Any


def parse_dimacs(path: Path):
    nvars = declared = None
    clauses, current = [], []
    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith("c"): continue
        if line.startswith("p"):
            if nvars is not None: raise ValueError("multiple DIMACS headers")
            parts = line.split()
            if len(parts) != 4 or parts[1].lower() != "cnf":
                raise ValueError("expected p cnf VARS CLAUSES")
            nvars, declared = int(parts[2]), int(parts[3])
            if nvars < 0 or declared < 0: raise ValueError("negative DIMACS dimensions")
            continue
        if nvars is None: raise ValueError("clause before DIMACS header")
        for token in line.split():
            lit = int(token)
            if lit == 0: clauses.append(tuple(current)); current = []
            else:
                if abs(lit) > nvars: raise ValueError(f"literal {lit} exceeds variable count")
                current.append(lit)
    if nvars is None: raise ValueError("missing DIMACS header")
    if current: raise ValueError("last clause lacks terminating zero")
    if len(clauses) != declared: raise ValueError(f"declared {declared} clauses, parsed {len(clauses)}")
    return nvars, tuple(clauses)


def formula_digest(n, clauses):
    data = {"variables": n, "clauses": [list(c) for c in clauses]}
    return hashlib.sha256(json.dumps(data, sort_keys=True, separators=(",", ":")).encode()).hexdigest()


def verify_assignment(n, clauses, assignment):
    if len(assignment) != n: return False
    return all(any(assignment[abs(x)-1] == (x > 0) for x in clause) for clause in clauses)


def member_violation_energy(a, clauses):
    return sum(not any(a[abs(x)-1] == (x > 0) for x in c) for c in clauses)


def boolean_energy(pop, clauses):
    return sum(member_violation_energy(a, clauses) for a in pop)


def information_diversity(pop):
    k, n = len(pop), len(pop[0]) if pop else 0
    return sum(pop[r][i] != pop[s][i] for r in range(k) for s in range(k) for i in range(n))


def seb_correlation(pop):
    k, n = len(pop), len(pop[0]) if pop else 0
    return sum(pop[r][i] == pop[r][j] for r in range(k) for i in range(n) for j in range(n))


def lagrangian_scale(n, k):
    return k*k*n*n + k*k*n + 1


def information_lagrangian(pop, clauses):
    k, n = len(pop), len(pop[0]) if pop else 0
    cap = k*k*n
    return boolean_energy(pop, clauses)*lagrangian_scale(n, k) + seb_correlation(pop) + cap - min(information_diversity(pop), cap)


def spectral_participation(pop):
    k, n = len(pop), len(pop[0]) if pop else 0
    scores = []
    for i in range(n):
        spins = [1 if pop[r][i] else -1 for r in range(k)]
        consensus = sum(spins)
        centered = [k*x - consensus for x in spins]
        scores.append(abs(consensus) + sum(x != 0 for x in centered))
    return scores


def lagrangian_delta_for_flip(pop, clauses, role, coordinate):
    k, n = len(pop), len(pop[0]) if pop else 0
    old = pop[role][coordinate]
    changed = pop[role][:]
    changed[coordinate] = not old
    delta_e = (member_violation_energy(changed, clauses)
               - member_violation_energy(pop[role], clauses))
    delta_c = sum(-2 if old == pop[role][j] else 2 for j in range(n) if j != coordinate)
    delta_d = sum(2 if old == pop[s][coordinate] else -2 for s in range(k) if s != role)
    # D is bounded by K^2*n, so the Lean min(D,K^2*n) equals D.
    return delta_e*lagrangian_scale(n, k) + delta_c - delta_d


@dataclass
class M311RuntimeState:
    nvars: int
    clauses: tuple
    population: list
    metadata: list
    frequency_state: dict
    plucker_state: dict
    step_index: int = 0

    @property
    def k(self): return len(self.population)
    @property
    def digest(self): return formula_digest(self.nvars, self.clauses)

    def joint_admissible(self):
        f, p = self.frequency_state, self.plucker_state
        frequency_ok = (
            Fraction(f["frequency"]) >= Fraction(72, 5)
            and f["multiplier"] == ("32" if f["mode"] == "low" else "33.5")
            and Fraction(21, 5) <= Fraction(f["iho_index"]) <= Fraction(9, 2)
        )
        klein_ok = p["p12"]*p["p34"] - p["p13"]*p["p24"] + p["p14"]*p["p23"] == 0
        return frequency_ok and klein_ok

    def check_invariants(self):
        if self.k != self.nvars + len(self.clauses) + 1:
            raise ValueError("population capacity is not n+m+1")
        if len(self.metadata) != self.k: raise ValueError("role metadata count mismatch")
        if any(len(a) != self.nvars for a in self.population): raise ValueError("assignment width mismatch")
        if not self.joint_admissible(): raise ValueError("IHO/SEB or Pluecker admissibility failed")


def initial_state(n, clauses, seed=311):
    k = n + len(clauses) + 1
    rng = random.Random(seed)
    pop = [[bool(rng.getrandbits(1)) for _ in range(n)] for _ in range(k)]
    metadata = [{"clause_focus": r % len(clauses) if clauses else None, "phase": r % 4} for r in range(k)]
    frequency = {"frequency":"72/5", "mode":"low", "multiplier":"32",
                 "cycle":59, "iho_index":"21/5", "channel_crossing":"2944/5", "hysteresis":"1/20"}
    # Pluecker minors of u=(1,0,0,0), v=(0,1,0,0).
    plucker = {"p12":1, "p13":0, "p14":0, "p23":0, "p24":0, "p34":0}
    state = M311RuntimeState(n, clauses, pop, metadata, frequency, plucker)
    state.check_invariants()
    return state


def candidate_order(pop):
    scores = spectral_participation(pop)
    moves = [(r, i) for r in range(len(pop)) for i in range(len(scores))]
    return sorted(moves, key=lambda q: -scores[q[1]])  # stable ties preserve (role,coordinate)


def find_population_witness(state):
    for r, a in enumerate(state.population):
        if verify_assignment(state.nvars, state.clauses, a): return r, a[:]
    return None


def flip_pair_population(pop, role, i, j):
    """Return a copy with two distinct coordinates flipped in one role."""
    if i == j:
        raise ValueError("coordinated resonance requires two distinct coordinates")
    changed = [row[:] for row in pop]
    changed[role][i] = not changed[role][i]
    changed[role][j] = not changed[role][j]
    return changed


def coordinated_resonance_step(pop, clauses):
    """Try deterministic two-coordinate collective transitions.

    Pair ranking uses the product of the current exact spectral participation
    scores. Stable sorting preserves canonical (role, i, j) order on ties.
    A transition is accepted only after full exact Lagrangian recomputation
    proves strict decrease. This is a bounded 2-coordinate neighborhood,
    not a completeness procedure and never an UNSAT test.
    """
    k, n = len(pop), len(pop[0]) if pop else 0
    before = information_lagrangian(pop, clauses)
    scores = spectral_participation(pop)
    pairs = [(r, i, j) for r in range(k) for i in range(n)
             for j in range(i + 1, n)]
    pairs.sort(key=lambda q: -(scores[q[1]] * scores[q[2]]))
    for role, i, j in pairs:
        candidate = flip_pair_population(pop, role, i, j)
        after = information_lagrangian(candidate, clauses)
        if after < before:
            return {
                "status": "MOVED",
                "population": candidate,
                "role": role,
                "coordinates": (i, j),
                "spectral_pair_score": scores[i] * scores[j],
                "lagrangian_before": before,
                "lagrangian_after": after,
                "delta": after - before,
            }
    return {"status": "STATIONARY", "lagrangian": before}


def step_once(state):
    state.check_invariants()
    before = information_lagrangian(state.population, state.clauses)
    scores = spectral_participation(state.population)
    for role, coordinate in candidate_order(state.population):
        delta = lagrangian_delta_for_flip(state.population, state.clauses, role, coordinate)
        if delta < 0:
            state.population[role][coordinate] = not state.population[role][coordinate]
            state.step_index += 1
            after = information_lagrangian(state.population, state.clauses)
            if after >= before or after-before != delta:
                raise AssertionError("incremental delta disagrees with exact Lagrangian recomputation")
            witness = find_population_witness(state)
            return {"status":"MOVED", "role":role, "coordinate":coordinate,
                    "spectral_score":scores[coordinate], "lagrangian_before":before,
                    "lagrangian_after":after, "verified_witness":witness is not None,
                    "witness_role":witness[0] if witness else None,
                    "witness":witness[1] if witness else None}
    # Single-coordinate resonance found no descent. Attempt the separately
    # formalized coordinated two-coordinate transition before declaring a
    # fixed point. The pair layer is experimental and does not imply global
    # reachability.
    pair = coordinated_resonance_step(state.population, state.clauses)
    if pair["status"] == "MOVED":
        state.population = pair["population"]
        state.step_index += 1
        after = information_lagrangian(state.population, state.clauses)
        if after >= before or after - before != pair["delta"]:
            raise AssertionError("coordinated transition failed exact Lagrangian check")
        witness = find_population_witness(state)
        return {"status":"RESONANCE_MOVED", "role":pair["role"],
                "coordinates":pair["coordinates"],
                "spectral_pair_score":pair["spectral_pair_score"],
                "lagrangian_before":before, "lagrangian_after":after,
                "verified_witness":witness is not None,
                "witness_role":witness[0] if witness else None,
                "witness":witness[1] if witness else None}
    return {"status":"STATIONARY", "lagrangian":before, "verified_witness":False}


def run_state(state, max_steps=1000, checkpoint=None):
    witness = find_population_witness(state)
    if witness:
        return {"status":"SAT","verified":True,"method":"population_member",
                "role":witness[0],"assignment":witness[1],"steps":state.step_index}
    for _ in range(max_steps):
        event = step_once(state)
        if checkpoint: save_checkpoint(state, checkpoint)
        if event["status"] == "STATIONARY":
            return {"status":"UNKNOWN","verified":False,
                    "reason":"M311 fixed point without a verified satisfying population member",
                    "steps":state.step_index,"lagrangian":event["lagrangian"]}
        if event["verified_witness"]:
            return {"status":"SAT","verified":True,"method":"M311_population_transition",
                    "role":event["witness_role"],"assignment":event["witness"],
                    "steps":state.step_index}
    return {"status":"UNKNOWN","verified":False,"reason":"step_budget_exhausted",
            "steps":state.step_index,"lagrangian":information_lagrangian(state.population,state.clauses)}


def save_checkpoint(state, path):
    data = {"schema":"ashlynn-m311-runtime-checkpoint-v1","formula_sha256":state.digest,
            "nvars":state.nvars,"clauses":[list(c) for c in state.clauses],
            "population":[[int(x) for x in a] for a in state.population],
            "metadata":state.metadata,"frequency_state":state.frequency_state,
            "plucker_state":state.plucker_state,"step_index":state.step_index}
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(json.dumps(data, indent=2, sort_keys=True), encoding="utf-8")
    tmp.replace(path)


def load_checkpoint(path, expected_digest=None):
    data = json.loads(path.read_text(encoding="utf-8"))
    if data.get("schema") != "ashlynn-m311-runtime-checkpoint-v1": raise ValueError("unsupported checkpoint schema")
    clauses = tuple(tuple(int(x) for x in c) for c in data["clauses"])
    state = M311RuntimeState(int(data["nvars"]), clauses,
        [[bool(x) for x in a] for a in data["population"]], list(data["metadata"]),
        dict(data["frequency_state"]), {k:int(v) for k,v in data["plucker_state"].items()},
        int(data["step_index"]))
    if data.get("formula_sha256") != state.digest: raise ValueError("checkpoint formula hash mismatch")
    if expected_digest and expected_digest != state.digest: raise ValueError("checkpoint belongs to another formula")
    state.check_invariants()
    return state


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--instance", type=Path)
    ap.add_argument("--seed", type=int, default=311)
    ap.add_argument("--max-steps", type=int, default=1000)
    ap.add_argument("--checkpoint", type=Path)
    ap.add_argument("--resume", type=Path)
    ap.add_argument("--report", type=Path)
    args = ap.parse_args(argv)
    if args.max_steps < 0: ap.error("--max-steps must be nonnegative")
    if args.resume:
        state = load_checkpoint(args.resume)
        if args.instance:
            n, clauses = parse_dimacs(args.instance)
            if formula_digest(n, clauses) != state.digest: ap.error("checkpoint belongs to a different instance")
    else:
        if not args.instance: ap.error("--instance is required unless --resume is supplied")
        n, clauses = parse_dimacs(args.instance)
        state = initial_state(n, clauses, args.seed)
    result = run_state(state, args.max_steps, args.checkpoint)
    if args.checkpoint: save_checkpoint(state, args.checkpoint)
    report = {"engine":"Ashlynn NSIS / M-311 exact coupled-population core",
        "formula_sha256":state.digest,"variables":state.nvars,"clauses":len(state.clauses),
        "population_roles":state.k,"steps":result.get("steps",state.step_index),
        "result":result,"joint_iho_plucker_admissible":state.joint_admissible(),
        "scope_warning":"This is the Boolean coupled core only. IHO/SEB and Pluecker are static admissibility checks, not causal ranking inputs; PHG/Grassmannian evolution, Newton Rotor, and dynamic Channel 37 transitions are not implemented here. UNKNOWN is not UNSAT."}
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(json.dumps(report, indent=2), encoding="utf-8")
    if result["status"] == "SAT":
        vals = [str(i+1 if b else -(i+1)) for i,b in enumerate(result["assignment"])]
        print("s SATISFIABLE")
        print("v " + (" ".join(vals) + " " if vals else "") + "0")
    else:
        print("s UNKNOWN")
        print("c " + result.get("reason","no verified witness found"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
