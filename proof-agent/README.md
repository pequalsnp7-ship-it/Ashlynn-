# Ashlynn NSIS Proof Agent
Python stdlib backend and React dashboard. Python 3.10+.
Run: python app.py ; open http://localhost:8787
CNF JSON: {"variables":3,"clauses":[[1,2],[-1,3],[-2,-3]]}. Signed integer literals, 1-based.
Endpoints GET /api/status,/api/tasks,/api/logs,/api/proofs,/api/health,/api/autonomous/status; POST /api/start,/api/stop,/api/resume,/api/checkpoint,/api/autonomous/start,/api/autonomous/stop.
SAT witnesses are independently checked. A bounded population run that finds no witness returns UNKNOWN; it does not infer UNSAT or fall back to exhaustive enumeration. Heuristic population is not a formal polynomial-time guarantee. Dashboard loads React/Babel from CDN.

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


## Merkle-rooted autonomous campaign engine

The branch `feat/m311-merkle-autonomy-20261229` adds `merkle_autonomy.py`
and `autonomous_campaign.py`. The dashboard's **Run campaign** action now
dispatches the Lean targets, source-level scan, SAT proof obligations, and
Bitcoin proof obligations through a 100-lane scheduler. Lake builds are
serialized because they share the same build directory; non-build work can run
concurrently.

The engine records work events and result artifacts in a SHA-256 Merkle ledger
(`proof-agent/m311-campaign-ledger.json`). Its Boolean population uses
selection, recombination, mutation, dithering, and diversity retention. The
deep-node pruner only removes exact duplicate partial states or a partial
assignment that explicitly falsifies a CNF clause; low fitness is never a
pruning certificate.

The advertised 77-trillion figure is a logical-capacity label, not 77 trillion
running processes. The 100 lanes are real schedulable workers, subject to the
host's CPU and memory. A found SAT assignment is independently checked.
Failure to find one within the configured generation budget is **UNKNOWN**,
never UNSAT; no exhaustive fallback is used by this engine.

The current campaign is an orchestration and verification engine, not a
completed polynomial-time SAT proof or complete Bitcoin consensus proof.
Polynomial worst-case complexity, efficient universal reachability, a
polynomial UNSAT certificate, SHA-256d/header/target correctness, and the full
Bitcoin block-validation bridge remain explicit open obligations. The Lean
workflow now runs a source scan even if compilation fails and runs an explicit
exported-theorem `#print axioms` audit when the Lean build succeeds.


### Exact-rational spectral population ranking

SAT input may include an optional `m311_spectral` profile alongside `variables`
and `clauses`:

```json
{
  "variables": 8,
  "clauses": [[1, 2], [-1, 3]],
  "m311_spectral": {
    "eigenvalue": [2, 3],
    "eigenspace_dimension": 2,
    "eigenvector": [[1, 1], [0, 1], [0, 1], [0, 1]]
  }
}
```

All rationals are exact `[numerator, positive_denominator]` pairs; floating-point
spectral inputs are rejected. The first eight Boolean features are projected to
two four-vectors and then to six decomposable Plücker coordinates. This is a
ranking feature projection only: it does not change CNF semantics or the
independent SAT witness checker. The exact score is
`|eigenvalue| × eigenspace_dimension × (1 + eigenvector L1 mass) × (1 + Plücker L1 mass)`.
Clause fitness is the primary population rank; this spectral score is the
secondary selection coordinate and is preserved by elite retention. The Lean
contract is `M311_Spectral_Population_Ranking.lean`.

Important boundary: the repository currently has no recovered spectral
operator or source-backed Boolean-to-manifold encoder. This adapter consumes
an explicitly supplied spectral profile and a documented eight-bit ranking
projection; it does not pretend those missing historical definitions have
been recovered. A campaign without `m311_spectral` records spectral ranking
as inactive rather than fabricating spectral values.
