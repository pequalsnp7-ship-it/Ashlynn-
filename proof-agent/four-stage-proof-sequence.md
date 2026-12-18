# Four-stage M-311 proof sequence — dependency ledger

This ledger separates what is proved from what still requires a concrete transition theorem.

## Stage 1 — Exact phase progression

Module: `M311_ExactHarmonicPhase.lean`

- `phaseIter_exact`: exact closed form over `ℚ`.
- `phaseIter_add`: exact composition over `ℚ`.
- No floating-point arithmetic or accumulated rounding error occurs in this definition.

Status: source committed; Lean kernel result pending.

## Stage 2 — Mode-lock / invariant preservation

Module: `M311_ModeLockBridge.lean`

- `trajectory_eq_phaseIter_of_locked`: a fixed per-step increment implies the exact phase trajectory.
- `unified_frequency_zero_locked`: the concrete transition in `M311_Unified_State_Commuting_Bridge.lean` currently carries `frequencyPlucker` unchanged, so its controller-frequency increment is exactly zero.
- `unified_frequency_long_horizon_exact`: the corresponding all-horizon constant-frequency result.

Important boundary: the current unified transition does not apply a nonzero calibrated oscillator increment. This is not silently assumed.

Status: source committed; Lean kernel result pending.

## Stage 3 — Spectral equivalence

Existing source: `M311_Population_Spectral_SEB.lean`

The current exact spectral results establish the complete-graph consensus eigenvalue, zero-eigenvalue transverse modes, and exact population-coordinate decomposition.

Not yet proved: equivalence between a live Run-41 eigenvalue/eigenspace and a nonzero scalar phase increment such as `calibratedStepOmega`. The existing calibration product alone does not establish that identification.

Status: exact population-spectrum lemmas exist; spectral-to-phase bridge remains open.

## Stage 4 — Long-horizon prediction

Module: `M311_ModeLockBridge.lean`

- `mode_locked_long_horizon_prediction` proves exact N-step prediction from an explicit per-step lock hypothesis.
- `unified_frequency_long_horizon_exact` proves the unconditional constant-frequency special case for the current unified transition.

Not yet proved: a nonzero N-step prediction for the actual Run-41 transition. That requires Stage 2 to prove its nonzero increment and Stage 3 to justify the spectral-to-phase identification.

Status: conditional theorem and current-transition special case are in source; nonzero Run-41 prediction remains open.

## Verification policy

The Run-43 agent workflow must compile the aggregate `M311` target and audit theorem dependencies. No stage is marked kernel-verified until the corresponding workflow log reports success. This ledger does not claim a P=NP result or a polynomial-time SAT algorithm.
