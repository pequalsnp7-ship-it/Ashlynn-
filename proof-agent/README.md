# Ashlynn NSIS Proof Agent
Python stdlib backend and React dashboard. Python 3.10+.
Run: python app.py ; open http://localhost:8787
CNF JSON: {"variables":3,"clauses":[[1,2],[-1,3],[-2,-3]]}. Signed integer literals, 1-based.
Endpoints GET /api/status,/api/tasks,/api/logs,/api/proofs,/api/health; POST /api/start,/api/stop,/api/resume,/api/checkpoint.
SAT certificates are independently checked. UNSAT is emitted only after exhaustive 2^n assignment coverage (complete, exponential). Stop/incomplete => UNKNOWN. Heuristic population is gradient-free but not a formal polynomial-time guarantee. Dashboard loads React/Babel from CDN.

## Lean 4 proof dashboard

From the repository root, run:

```bash
python3 proof-agent/app.py
```

Then open `http://127.0.0.1:8787` on the same device.

Use **Start** to launch the Lean verification campaign, **Stop** to pause it, and the plus/minus buttons to change the worker-lane count from 1 to 100. The worker lanes process the registered Lean 4 targets. Lake builds are serialized against the shared project build directory so concurrent workers do not corrupt the same build state.

The dashboard reports each target as queued, working, verified by Lean 4, or needing attention. It also lists the outstanding mathematical milestones in plain English. A checked module is not the same thing as a completed P=NP proof: the polynomial progress bound, complete efficient reachability, and polynomial UNSAT decision remain separate theorem-level goals.

The worker service uses the repository's Lean toolchain (see `lean-toolchain`) and requires Python 3.10+ plus Lean/Lake installed.


## Project authorship and credit

**Ashlynn NSIS / M-311 — Dylan Lawrence and Ailene Holmes.** Please retain this attribution in references to the project and its proof workbench. See the repository's [AUTHORS.md](../AUTHORS.md) and [CITATION.cff](../CITATION.cff). Existing third-party software and dependencies retain their own notices and licenses.

## Reproducible SAT benchmark (population phase only)

From `proof-agent/` run:

```bash
python3 benchmark_sat.py --sizes 20,40,80,120 --trials 3 --population 128
```

The benchmark generates planted satisfiable 3-CNF instances, measures the existing population phase, and independently rechecks every returned witness against the original clauses. It disables exhaustive fallback. A run without a verified witness is reported as UNKNOWN, never UNSAT. Output is written to `m311_sat_benchmark.json`.

This is an empirical witness-discovery benchmark, not a polynomial-time decision proof. It reports input dimensions, evaluations, generations, wall time, population-phase time, verified SAT count, and UNKNOWN count. It does not turn an UNKNOWN result into an UNSAT claim.
