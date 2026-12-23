#!/usr/bin/env python3
"""Reproducible M-311 population-phase benchmark; exhaustive fallback is disabled."""
import argparse, json, random, statistics, time
from pathlib import Path
import app

def make_planted_3sat(n, clause_ratio=4.2, seed=311):
    if n < 3: raise ValueError("n must be at least 3 for 3-distinct-variable clauses")
    rng = random.Random(seed)
    planted = [bool(rng.getrandbits(1)) for _ in range(n)]
    clauses = []
    for _ in range(round(clause_ratio * n)):
        ids = rng.sample(range(1, n + 1), 3)
        clause = [v if rng.getrandbits(1) else -v for v in ids]
        if not any(planted[abs(x)-1] == (x > 0) for x in clause):
            clause[0] = abs(clause[0]) if planted[abs(clause[0])-1] else -abs(clause[0])
        clauses.append(clause)
    return {"variables": n, "clauses": clauses}, planted

def benchmark(sizes, trials, population, ratio, seed):
    rows = []
    for n in sizes:
        for trial in range(trials):
            formula, planted = make_planted_3sat(n, ratio, seed + n*1009 + trial)
            app.stop.clear()
            started = time.perf_counter()
            app.run(formula, popn=population, seed=seed + trial, allow_exhaustive=False)
            wall = time.perf_counter() - started
            state = dict(app.S)
            proof = state.get("proof") or {}
            witness = proof.get("assignment")
            independently_verified = bool(witness is not None and app.verify(formula["clauses"], [bool(x) for x in witness]))
            rows.append({
                "variables": n, "clauses": len(formula["clauses"]), "trial": trial,
                "result": state["result"], "generations": state["generation"],
                "population_evaluations": state["population_evaluations"],
                "population_seconds": round(state["population_seconds"], 6),
                "wall_seconds": round(wall, 6), "best_satisfied_clauses": state["best_score"],
                "sat_witness_independently_verified": independently_verified,
                "planted_witness_valid": app.verify(formula["clauses"], planted),
                "fallback_used": state["fallback_used"],
                "method": "M-311 population phase only; exhaustive fallback disabled"
            })
    return rows

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--sizes", default="20,40,80,120")
    p.add_argument("--trials", type=int, default=3)
    p.add_argument("--population", type=int, default=128)
    p.add_argument("--clause-ratio", type=float, default=4.2)
    p.add_argument("--seed", type=int, default=311)
    p.add_argument("--output", default="m311_sat_benchmark.json")
    a = p.parse_args()
    sizes = [int(x) for x in a.sizes.split(",")]
    rows = benchmark(sizes, a.trials, a.population, a.clause_ratio, a.seed)
    summary = []
    for n in sizes:
        group = [r for r in rows if r["variables"] == n]
        times = [r["population_seconds"] for r in group]
        summary.append({"variables": n, "trials": len(group),
                        "sat_verified": sum(r["sat_witness_independently_verified"] for r in group),
                        "unknown": sum(r["result"] == "UNKNOWN" for r in group),
                        "mean_population_seconds": round(statistics.mean(times), 6),
                        "max_population_seconds": max(times)})
    result = {"benchmark": "Ashlynn NSIS / M-311", "seed": a.seed,
              "population": a.population, "generations_limit": 100,
              "clause_ratio": a.clause_ratio,
              "warning": "Empirical SAT witness-discovery measurements only; UNKNOWN is not UNSAT and this is not a polynomial-time proof.",
              "summary": summary, "runs": rows}
    Path(a.output).write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))

if __name__ == "__main__": main()
