# M-311 / NSIS: Discovery Applications and Validation Plan

This document separates candidate research applications from demonstrated results. The current Entry 11 Lean work is a controller/state specification. It is not evidence of a new physical law, a polynomial-time algorithm, or a discovery.

## Reusable research pattern
1. Encode a domain instance into a typed state with explicit units and provenance.
2. Define admissible states and transitions (IHO/SEB) from domain constraints.
3. Preserve required geometric/algebraic invariants (Minkowski, Clifford, Grassmannian/Plücker where mathematically appropriate).
4. Represent spectral information explicitly (eigenvalues, eigenspaces, stability and resonance indicators).
5. Use population-based candidate allocation as an experimental controller.
6. Apply an independent domain verifier to every proposed result.
7. Compare against established baselines under equal compute/data budgets.
8. Publish negative as well as positive results, with reproducible seeds and complete telemetry.

Frequency, harmonic resonance, and tuning in are currently controller concepts. A physical resonance interpretation requires measurable observables and independent experimental support.

## Candidate discovery areas

| Area | Possible encoded problem | Independent verification / baseline |
|---|---|---|
| SAT, Max-SAT, constraint solving | Boolean clauses, constraint graph, spectral features, population transitions | Exact SAT solver/model checker; compare against CDCL, local search and established heuristics |
| Protein structure and folding | Residue geometry, distance constraints, contact maps, torsion/state variables, Plücker geometry only where valid | Structural validation, energy/physics checks, held-out structures, established folding systems |
| Materials discovery | Composition, crystal symmetry, lattice geometry, formation energy and stability constraints | DFT/validated simulation, phase stability, experimental synthesis; compare with established materials models |
| Molecular and drug design | Molecular graphs, conformational states, binding-site constraints | Chemistry validity, docking/physics, toxicity and wet-lab validation; no clinical claims from model scores |
| Robotics and motion planning | Configuration spaces, collision constraints, kinematic manifolds, spectral stability | Collision checker, dynamics simulation, hardware tests; compare with standard planners |
| Network design and communications | Graph topology, routing constraints, spectral gaps, robustness | Exact graph checks and simulation under equal traffic/load |
| Power grids and control systems | Network state, eigenmodes, stability margins, switching constraints | Power-flow/stability simulators and hardware-in-loop tests |
| Error-correcting codes and cryptographic analysis | Finite-field structure, Boolean circuits, code constraints | Formal correctness and standard cryptanalytic benchmarks; no claim of breaking deployed cryptography without evidence |
| Spacetime / geometric models | Lorentzian metric, Clifford structures, geodesic or field constraints | Derivation from accepted equations, dimensional analysis, independent numerical/experimental tests |
| Biological systems research | Constrained network models, pathway states, spectral dynamics | Reproducible datasets and independent biological assays; exploratory only |

## Recommended sequence

### Track A — Fast formal feedback
- Compile and kernel-check Entry 11 on every push.
- Add exact tests for threshold crossing and hysteresis boundary cases.
- Add property-based tests for SEB invariants.
- Resolve the original Egan Value equation from source notes before defining it.

### Track B — Mathematical benchmark
- Implement a small SAT/Max-SAT benchmark with known optimum.
- Compare population controller against equal-budget baselines.
- Blind the verifier to controller scores and candidate-generation history.
- Report runtime, memory, success rate, variance, and exact verification.

### Track C — Geometry and scientific discovery
- Complete Plücker coordinates and Klein-quadric proofs before using that geometry in protein or materials representations.
- Validate all units, coordinate conventions, and physical constraints.
- Test predictions on held-out cases before making discovery claims.

## Entry 11 proof and evidence gates
- [ ] Lake dependency resolution and reproducible toolchain
- [ ] Lean compilation of each foundation and bridge module
- [ ] Kernel-checked proofs with no sorry or unapproved axioms
- [ ] Correct Channel 37 crossing and hysteresis tests
- [ ] Egan Value source equation recovered and formalized
- [ ] Spectral state linked to actual population transition rules
- [ ] Plücker coordinates and Klein relation encoded, not merely referenced
- [ ] Independent SHA-256d implementation and byte-level test vectors
- [ ] Bitcoin full-block consensus validation
- [ ] Equal-budget experiments and independent replication

## Current caution
A Lean theorem proves exactly the proposition formalized under its assumptions. It does not by itself prove that the assumptions model the physical world, that the population controller improves performance, or that Bitcoin SHA-256d can be solved in polynomial time.