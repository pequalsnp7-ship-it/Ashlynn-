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
