# Competition-Space Projection onto the M-311 Manifold and Boolean State

## Intended research principle
Ashlynn should repeatedly investigate whether a problem's candidate/competition space can be represented or projected onto an M-311 manifold while retaining an explicit, faithful Boolean-state interpretation. Treat this as a representation and structure-discovery program—not as a proven universal reduction or guaranteed complexity collapse.

## Pipeline
1. **Canonical Boolean state:** define the original instance, variable/clause semantics, constraints, and a reproducible Boolean state representation. Preserve the source instance and encoding metadata.
2. **Competition-space definition:** specify exactly what the candidate space contains, its dimension/cardinality, admissible states, and any equivalence relation. Do not silently omit candidates.
3. **M-311 mapping/projection:** propose a map from the defined space to the configured M-311 state/manifold, including coordinate conventions, precision, domain, and handling of out-of-manifold states.
4. **Structure/resonance analysis:** investigate alignment, invariants, eigenspaces, Plücker/Grassmann constraints, PHG/IHO/SEB and project dynamics where mathematically justified. Keep project telemetry and empirical alignment distinct from theorem claims.
5. **Boolean preservation:** establish whether the mapping preserves satisfiability and the meaning of each Boolean assignment. Specify forward and reverse decoding, or a sound certificate relation if a bijection is not intended.
6. **Dynamics and candidate evolution:** evaluate population transitions, mutation/recombination, dithering, resampling, diversity and retention only under explicit transition rules. Prevent target leakage and preserve reproducibility.
7. **Independent verification:** every proposed SAT assignment is checked against the original Boolean formula. UNSAT claims require a sound certificate or proof—not failure to find a satisfying state.
8. **Complexity accounting:** include mapping cost, bit precision, state representation, transition count, decoding, memory, and verifier/proof size. A compact manifold representation does not itself prove polynomial-time solvability.
9. **Formalization:** state and prove mapping invariants and preservation lemmas in Lean; audit axioms and assumptions; require kernel checking before labeling results PROVED.

## Required claims ledger
For each instance/family, store:
- Boolean input and canonical hash
- competition-space definition and size
- manifold/map version and parameters
- projected states and coverage metrics
- mapping/decoding preservation status
- independently verified SAT witness or formal UNSAT proof
- runtime, memory, bit complexity and precision
- reproducible seed/configuration and artifacts
- evidence label: PROVED_KERNEL_CHECKED, VERIFIED_COMPUTATION, EXPERIMENTAL, CONJECTURAL, OPEN, or REFUTED

## M-311 configuration compatibility
Use the project's canonical P* = 2^311 − 45 and configured chain Boolean Factor → PHG → Gr(2,4) → IHO → SEB → Newton Rotor where applicable. Keep H_topo/SEB 0.8935 as the exact rational 1787/2000 and a validator/metric, not a Boolean predicate. Preserve the project's stated Plücker band, Channel 37, hysteresis, cycle and coordinate definitions in versioned configuration; do not reinterpret transition coordinates or structural coordinates as snap thresholds. Eigenvalues/eigenvectors/eigenspaces must participate in any claimed ranking mechanism rather than being telemetry-only, but their role must be mathematically specified and tested.

## No overclaim
This is an engineering/research directive. It does not establish that every competition space admits a useful M-311 projection, that the projection preserves all Boolean semantics, or that 3-SAT has a polynomial-time solution. Those remain explicit proof obligations.
