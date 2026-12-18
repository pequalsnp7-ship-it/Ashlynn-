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

The runtime mirrors the formalized Lean exact coupled-population transition:
K=n+m+1, Boolean violation energy, SEB correlation, information diversity,
the integer Information-Lagrangian, exact consensus/transverse spectral
participation, stable ranking, and first strict descent. If the
single-coordinate layer is stationary, both Lean and Python now activate a
coordinated two-coordinate fallback ranked by the product of the two live
spectral-participation scores. The pair is accepted only after full exact
Information-Lagrangian recomputation confirms strict descent. The runtime
checks an incremental Lagrangian delta against full recomputation on every
accepted move.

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

## Integrated coordinated-resonance transition

The two-coordinate layer is now part of the actual engine transition, not
only a separate experiment. In Lean, `exactCoupledStep` first evaluates the
existing exact single-coordinate resonance moves. Only when that list is
empty does it invoke `exactCoordinatedPairStep`. The unified Boolean state
already calls `exactCoupledStep`, so `stepCap` and `stepM311` inherit the
fallback without replacing the original encoding or state representation.

The pair layer enumerates unordered pairs of distinct coordinates within one
population role, ranks them by the product of their current exact spectral
participation scores, and filters them using a full exact
Information-Lagrangian recomputation. It accepts only strict descent. The
Python runtime implements the same fallback after single-coordinate
stationarity. Independent Boolean witness verification remains the only
route to SAT. If neither layer yields a witness, the result remains UNKNOWN;
stationarity is never interpreted as UNSAT.

The Lean module `M311_Coordinated_Resonance_Escape.lean` now targets the
integrated controller: on the explicit seven-clause SAT fixture, the
single-coordinate layer is stationary, the actual `exactCoupledStep`
invokes the coordinated x/z transition, and the resulting population has
zero Boolean energy. The generic pair-step descent theorem remains
conditional on the existence of an admissible pair.

This is an instance-specific escape theorem and a bounded two-coordinate
extension, not a proof of universal reachability. Pair ranking is not a
complete SAT or UNSAT procedure. It does not establish a polynomial
worst-case bound, a physical IHO frequency law, or P=NP.
