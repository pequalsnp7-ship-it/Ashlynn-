# M-311 exact runtime reference

Run from the repository root:

~~~sh
python3 proof-agent/m311_runtime.py --instance benchmarks/instances/problem.cnf \
  --max-steps 1000 --checkpoint run-state.json --report run-report.json
~~~

Resume the same instance and state:

~~~sh
python3 proof-agent/m311_runtime.py --resume run-state.json \
  --max-steps 1000 --checkpoint run-state.json --report resumed-report.json
~~~

The runtime mirrors the currently formalized Lean exact coupled-population
transition: K=n+m+1, Boolean violation energy, SEB correlation, information
diversity, the integer Information-Lagrangian, exact consensus/transverse
spectral participation, stable ranking, and first strict descent. It checks
an incremental Lagrangian delta against full recomputation on every move.

SAT is emitted only with a population member independently checked against
every DIMACS clause. A fixed point or exhausted step budget is UNKNOWN. There
is no exhaustive fallback and no UNSAT output.

The runtime also carries exact IHO/SEB calibration metadata and a Pluecker
point generated from two basis vectors, checking the Klein relation and
frequency admissibility. It does not execute dynamic Channel 37 frequency
transitions, PHG/Grassmannian evolution, or a Newton Rotor update. The current
Lean unified-state bridge carries the frequency/Pluecker values unchanged and
does not define a causal frequency/Pluecker-to-Boolean update law. This runtime
does not invent one or claim that the full intended resonance pipeline is
complete.

This is a faithful executable reference for the present Boolean coupled
core, not a polynomial-time SAT algorithm, not a universal reachability
proof, and not evidence for P=NP.
