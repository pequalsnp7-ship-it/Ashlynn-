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
