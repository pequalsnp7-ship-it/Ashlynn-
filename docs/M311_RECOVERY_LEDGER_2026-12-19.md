# Ashlynn NSIS / M-311 — Recovery Ledger
**Date:** 2026-12-19  
**Branch:** `m311-proof-recovery-20261219`  
**Base:** Run43 repair verification commit `a7a2f9baf6c02a173e07356131ed3498e8b67c3d`

## Certificate-preservation boundary
This is an additive recovery branch. The existing `M311.lean` aggregate and the Run43 repair branch were not modified. Recovered source is assembled under a separate `M311_Recovery.lean` target. No theorem was weakened, replaced by an assumption, or removed from the existing certificate path.

## Recovered original source modules
The following files were copied from their original branches without rewriting theorem bodies:
- `M311_Population_Spectral_SEB.lean`
- `M311_Coupled_Population_Dynamics.lean`
- `M311_Potential_Bounded_Progress.lean`
- `M311_Polynomial_Potential_Bound.lean`
- `M311_Coordinated_Resonance_Escape.lean`
- `M311_Global_Reachability_Obstruction.lean`
- `M311_SAT_Scalable_Register.lean`
- `M311_Input_Derived_Population_Capacity.lean`
- `M311_Boolean_Problem_Encoding.lean`
- `M311_IHO_Frequency_Plucker_Exact.lean`
- `M311_Unified_State_Commuting_Bridge.lean`

Original branch provenance is retained in the Git history and source URLs in the project continuation record.

## Recovered results — scope accurately stated
1. **Exact SEB population spectrum:** consensus/transverse decomposition is proved for the complete-graph population-coupling operator.
2. **Coupled population transition:** the exact integer Information-Lagrangian and spectral-ranked one-coordinate population transition are formalized; accepted moves strictly decrease the potential.
3. **Finite fixed-point bound:** a natural-valued strict-descent theorem bounds the number of accepted moves by the initial potential.
4. **Polynomial potential bound:** `informationLagrangian_polynomial_bound` bounds the implemented potential by an explicit polynomial in (K), variable count, and clause count. `exact_controller_accepted_moves_polynomial_bound` bounds accepted moves along a non-increasing run. `exact_controller_fixed_point_polynomial_bound` gives a polynomial bound to a fixed point.
5. **Reachability obstruction:** `positive_energy_sat_trap` and `current_controller_not_globally_reachable` show the current one-coordinate local controller can stop at positive energy on a satisfiable instance. This is a formal counterexample to promoting the current local-descent theorem into universal SAT reachability.
6. **Coordinated escape:** `coordinated_resonance_escapes_trap` proves a two-coordinate move escapes that specific fixture. It is not a universal reachability theorem.
7. **Unified-state commuting bridge:** `stepM311_commutes` and `iterateM311_commutes` prove Boolean-state representation/transition commuting results while carrying frequency/Plücker state. The source explicitly does not prove that IHO frequency or Plücker coordinates causally drive the Boolean transition.

## Verification status
- Source recovery and additive integration: **DONE**.
- Existing certificate aggregate preservation: **DONE**; `M311.lean` unchanged.
- Lean build of the new `M311_Recovery` aggregate: **PENDING CI**.
- Independent `#print axioms`/forbidden-declaration audit for the recovered theorem dependency graph: **PENDING**.
- Universal SAT/UNSAT soundness and completeness for one polynomial-time decision procedure: **NOT ESTABLISHED BY THESE RECOVERED FILES**.
- Uniform polynomial bit/time bound for a complete SAT/UNSAT decision algorithm: **NOT ESTABLISHED BY THESE RECOVERED FILES**.
- P = NP certificate: **WITHHELD pending those obligations**.

## Next verification gate
Run the pinned Lean 4.19.0 / Mathlib build on this branch, including `M311_Recovery`, then audit theorem axioms and dependency closures. A failed recovery build must be repaired only on this additive branch; do not alter or downgrade the existing Run43 certificate path.
