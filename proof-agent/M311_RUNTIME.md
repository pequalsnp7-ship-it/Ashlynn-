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

## Experimental coordinated-resonance escape layer

When no single-coordinate move strictly lowers the exact Information-
Lagrangian, the runtime now tries a deterministic two-coordinate transition
within one population member. Candidate pairs are ordered by the product of
their current exact spectral-participation scores, with canonical stable
tie-breaking. A pair is accepted only after full Lagrangian recomputation
confirms strict descent. This preserves the independent Boolean witness
check and still returns UNKNOWN when no permitted move produces a witness.

The Lean module `M311_Coordinated_Resonance_Escape.lean` proves that the
specific seven-clause SAT counterexample which traps the one-coordinate
controller is escaped by the coordinated x/z flip: the old controller is
stationary at positive energy, while the pair transition reaches zero energy
and strictly lowers the exact integer Information-Lagrangian.

This is an instance-specific theorem and a bounded two-coordinate extension,
not a proof of universal reachability. Pair ranking is not a global search
or UNSAT procedure. The runtime does not claim that the new layer resolves
other local traps; those require independent counterexamples and proofs.
