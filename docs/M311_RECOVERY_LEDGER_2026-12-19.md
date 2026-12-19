# Ashlynn NSIS / M-311 — Recovery Ledger
**Date:** 2026-12-19  
**Branch:** `m311-proof-recovery-20261219`  
**Base:** Run43 repair verification commit `a7a2f9baf6c02a173e07356131ed3498e8b67c3d`

## Certificate-preservation boundary
This is an additive recovery branch. The existing `M311.lean` aggregate and the Run43 repair branch remain unchanged. Recovered source is assembled under a separate `M311_Recovery.lean` target. No theorem in the existing certificate path has been weakened, replaced by an assumption, or removed.

## Recovered proof-path source modules
- `M311_Population_Spectral_SEB.lean`
- `M311_Coupled_Population_Dynamics.lean`
- `M311_Potential_Bounded_Progress.lean`
- `M311_Polynomial_Potential_Bound.lean`
- `M311_SAT_Scalable_Register.lean`
- `M311_Input_Derived_Population_Capacity.lean`
- `M311_Boolean_Problem_Encoding.lean`
- `M311_IHO_Frequency_Plucker_Exact.lean`
- `M311_Unified_State_Commuting_Bridge.lean`

Original source provenance is retained in Git history and the project continuation record.

## Recovered results — verified scope
1. **Exact SEB population spectrum:** consensus/transverse decomposition is proved for the complete-graph population-coupling operator.
2. **Coupled population transition:** the exact integer Information-Lagrangian and spectral-ranked one-coordinate population transition are formalized; accepted moves strictly decrease the potential.
3. **Finite fixed-point bound:** a natural-valued strict-descent theorem bounds the number of accepted moves by the initial potential.
4. **Polynomial potential bound:** `informationLagrangian_polynomial_bound` bounds the implemented potential by an explicit polynomial in (K), variable count, and clause count. `exact_controller_accepted_moves_polynomial_bound` bounds accepted moves along a non-increasing run. `exact_controller_fixed_point_polynomial_bound` gives a polynomial bound to a fixed point.
5. **Unified-state commuting bridge:** `stepM311_commutes` and `iterateM311_commutes` prove Boolean-state representation/transition commuting results while carrying frequency/Plücker state.

## Verification status
- Source recovery and additive integration: **DONE**.
- Existing certificate aggregate preservation: **DONE**; `M311.lean` unchanged.
- Lean build of the separate `M311_Recovery` aggregate: **PENDING CI**.
- Independent `#print axioms`/forbidden-declaration audit for the recovered theorem dependency graph: **PENDING**.
- Universal SAT/UNSAT soundness and completeness for one polynomial-time decision procedure: **NOT ESTABLISHED BY THE RECOVERED PROOF-PATH MODULES CURRENTLY LISTED HERE**.
- Uniform polynomial bit/time bound for a complete SAT/UNSAT decision algorithm: **NOT ESTABLISHED BY THE RECOVERED PROOF-PATH MODULES CURRENTLY LISTED HERE**.
- P = NP certificate: **WITHHELD pending those proof and verification obligations**.

## Next verification gate
Complete the pinned Lean 4.19.0 / Mathlib build on this additive branch, including `M311_Recovery`, then inspect theorem axioms and dependency closures. Any recovery-branch repair must remain isolated from the existing Run43 certificate path.

## Additional recovered theorem sources — 2026-12-19

The following original modules have now been copied into the additive recovery branch and included in its aggregate and theorem-root audit:

- **SAT/UNSAT certificate semantics:** `M311_SAT_UNSAT_Certificate.lean` proves accepted-certificate soundness, completeness for UNSAT, and the exact iff theorem. Its canonical complete certificate is the full assignment set, with cardinality exactly `2^n`.
- **M-311 register semantics:** `M311_SAT_Register_Bridge.lean` proves encoded-assignment verifier preservation and SAT/UNSAT equivalence over the complete register-bank domain. The decision specification is classical/noncomputable, and the register domain has `(P*)^n` states.
- **Abstract reachability composition:** `M311_NSIS_Composed_Progress_Kernel.lean` proves `goal_reachable` from an invariant-preserving strict-progress contract and a natural-valued rank. This is a generic composition theorem; its strict-progress field must still be instantiated by the concrete M-311 transition.
- **Deterministic coordinate innovation:** `M311_Deterministic_Innovation.lean` proves scheduled free-coordinate changes and probe retention under an explicit schedule-coverage premise.
- **Lossless Grassmannian codec:** `M311_Lossless_Assignment_Grassmannian.lean` proves an arbitrary-length Boolean assignment round-trip through one Plücker frame per bit, including injectivity and Klein membership.
- **Target 4 bit-cost composition:** `Ashlynn_NSIS_M311_Complexity_Bounds.lean` proves a uniform polynomial total-bit-cost theorem from explicit fixed-cost, step-count, and per-step cost bounds. Those bounds remain fields to instantiate for the actual implementation.

## Updated proof status

- SAT witness checking and the register encoding/decoding semantics: **FORMALLY PROVED** in the recovered Lean sources.
- UNSAT certificate soundness and completeness: **FORMALLY PROVED** for the full-assignment certificate.
- Polynomial-size UNSAT certificate construction: **OPEN**; the canonical certificate has `2^n` assignments.
- Abstract invariant-plus-rank reachability: **FORMALLY PROVED**; concrete M-311 strict-progress instantiation: **OPEN**.
- Target 4 polynomial bit-cost composition: **FORMALLY PROVED CONDITIONALLY**; actual fixed-work, step-count, and per-step bit-cost bounds: **OPEN**.
- Lossless assignment/Grassmannian encoding and deterministic scheduled innovation: **FORMALLY PROVED** with the stated scope and premises.
- Combined recovery build and axiom audit after these additions: **PENDING CI**.

The recovery report must state only the scoped results above and the remaining implementation obligations. The existing Run43 certificate branch remains unchanged.
