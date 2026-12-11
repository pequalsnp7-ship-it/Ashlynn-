# Ashlynn NSIS Proof Agent
Python stdlib backend and React dashboard. Python 3.10+.
Run: python app.py ; open http://localhost:8787
CNF JSON: {"variables":3,"clauses":[[1,2],[-1,3],[-2,-3]]}. Signed integer literals, 1-based.
Endpoints GET /api/status,/api/tasks,/api/logs,/api/proofs,/api/health; POST /api/start,/api/stop,/api/resume,/api/checkpoint.
SAT certificates are independently checked. UNSAT is emitted only after exhaustive 2^n assignment coverage (complete, exponential). Stop/incomplete => UNKNOWN. Heuristic population is gradient-free but not a formal polynomial-time guarantee. Dashboard loads React/Babel from CDN.
