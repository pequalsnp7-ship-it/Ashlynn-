# M-311 coordinated-resonance research ledger

## Objective

Test whether coordinated population perturbations can escape positive-energy
fixed points of the current single-coordinate Information-Lagrangian
controller without weakening independent Boolean verification.

## Preserved requirements

- Boolean CNF remains the authoritative input.
- Candidate transitions never receive a satisfying assignment or target label.
- The Information-Lagrangian is recomputed exactly before acceptance.
- Every accepted transition must strictly lower the exact integer potential.
- SAT is emitted only after the independent Boolean witness checker accepts.
- A fixed point or exhausted budget is UNKNOWN, never UNSAT.
- No exhaustive fallback is introduced.
- IHO/frequency, Plücker, PHG/Grassmannian, SEB, and Newton Rotor semantics
  must not be silently replaced with invented equations.

## Confirmed counterexample

The seven-clause 3-CNF in
`M311_Coordinated_Resonance_Escape.lean` has a satisfying assignment but a
one-member population at (x=false, y=true, z=true) with Boolean energy 1.
Lean proves every one-coordinate flip fails to decrease the exact
Information-Lagrangian and the existing controller is stationary.

## Coordinated transition hypothesis

For a population X, form every distinct-coordinate pair (role, i, j). Rank
pairs by the product of the exact current spectral-participation scores.
Preserve canonical ordering for equal scores. Retain only pairs whose
simultaneous flip strictly lowers the exact Information-Lagrangian. Apply
the first retained pair; otherwise report pair-stationary.

The Python runtime implements this bounded two-coordinate fallback and
recomputes the full potential after the move. Lean formalizes the pair
neighborhood, spectral-product ranking, strict-descent filter, and
deterministic pair transition. The known x/z trap is the first proved
instance.

## Current evidence

- Lean: instance-specific proof that the pair-ranked controller reaches
  zero Boolean energy on the known trap and strictly decreases the exact
  integer potential; single-flip obstruction is retained.
- Python: regression test checks the same formula, verifies the chosen pair
  is (x,z), recomputes the exact potential, and independently checks the
  resulting assignment.
- CI: Python proof-agent tests and M-311 runtime conformance have passed.
  The current Lean kernel/audit run is pending.
- No benchmark speed or energy claim has been made.

## Open obligations — do not mark complete prematurely

1. Verify the Lean pair-ranked controller against the pinned Lean/Mathlib
   toolchain and strict theorem-axiom allowlist.
2. Construct a held-out family of SAT local traps; measure how often
   two-coordinate transitions escape without using a solver's target answer.
3. Test whether pair-only transitions can themselves become trapped.
4. If needed, investigate larger coordinated blocks with a finite,
   input-derived bound and explicit bit-complexity accounting.
5. Specify a candidate causal coupling law from IHO/SEB/Plücker spectral
   state to pair ranking. Treat it as a research hypothesis until the user
   specification or a proof justifies it.
6. Prove any claimed invariant, progress measure, termination bound, and
   SAT/UNSAT soundness/completeness separately.
7. Only after correctness gates pass, run the preregistered energy benchmark
   against pinned Kissat/CaDiCaL builds on identical hardware and workloads.

## No-New-Requirements boundary

This branch adds a testable two-coordinate escape layer. It does not change
P* = 2^311 - 45, the Boolean encoding contract, the exact 0.8935 = 1787/2000
calibration, Channel 37 constants, the Plücker relation, or the existing
independent verifier. It does not assert a new universal M-311 law.
