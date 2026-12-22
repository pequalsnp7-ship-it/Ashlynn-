# Global M-311 resonance invariant — corrected proof record

Status: **mathematical design under development; no universal escape theorem or kernel certificate yet**.

## Verified foundations already present in the repository

- The exact population objective is defined in `M311_Coupled_Population_Dynamics.lean`.
- `M311_Polynomial_Potential_Bound.lean` proves the exact bound
  `informationDiversity X ≤ K*K*n`. Therefore the diversity truncation in the Lagrangian is equal to the untruncated diversity term.
- The same file bounds the natural-valued Information-Lagrangian by an explicit polynomial in population size, variable count, and clause count, and bounds the number of strict decreases.
- `M311_Population_Spectral_SEB.lean` proves exact consensus/transverse decomposition for the complete-graph population coupling.
- `M311_Global_Reachability_Obstruction.lean` proves that the current one-coordinate, strict-descent controller can remain at positive energy on a satisfiable input.
- `M311_Bounded_Pair_Resonance.lean` proves bounded pairwise descent and pair-stationarity, but does not prove universal escape.

These are distinct results. A polynomial bound on arrival at a stationary state is not a polynomial-time SAT decision theorem.

## The necessary change in the transition law

The current exact controller ranks one-coordinate perturbations by a population spectral score, then admits only a perturbation that strictly decreases the current Information-Lagrangian. The spectral score changes ordering, but it does not change the one-coordinate move domain. The known positive-energy trap therefore remains a decisive obstruction.

The universal mechanism cannot be obtained by merely adding larger fixed-size flip families. It must be a state-wide resonance law whose state evolution is derived from the coupled population field itself. The transition law must not require an enumerated flip mask or a target assignment as input. The independent Boolean verifier remains the final correctness check.

## Exact global response representation

Flatten the Boolean population into (N=K n) coordinates. For a fixed current state (X), define the response function on a Boolean perturbation vector (y) by
[
F_X(y)=\mathcal L(X\oplus y).
]

For a 3-CNF instance, each clause-violation indicator is a product of at most three affine Boolean literal factors, so its multilinear degree is at most three. The SEB agreement term is degree at most two because
[
[x_i=x_j]=1-x_i-x_j+2x_ix_j.
]
The inter-member disagreement term is also degree at most two. The already-proved diversity bound makes the existing truncation exact. Thus the implemented objective, viewed as a Boolean function of the flattened state, has degree at most three.

Its unique multilinear expansion is
[
F_X(y)=\sum_{T\subseteq[N],\ |T|\le3} c_T(X)\prod_{i\in T}y_i,
]
where the coefficients are exact finite differences
[
c_T(X)=\sum_{U\subseteq T}(-1)^{|T|-|U|}F_X(1_U).
]

There are (1+N+\binom N2+\binom N3=O(N^3)) coefficients. This gives a polynomial-size exact description of the global response field.

## Crucial limitation — no false inference

A polynomial-size representation does not imply that a lower-response direction can be selected in polynomial time. Minimizing a general cubic Boolean polynomial is itself a difficult global optimization problem. Computing or storing all coefficients is not the missing universal theorem.

Therefore the remaining proof must derive a special structure of the M-311 response field—arising from the SEB, Information-Lagrangian, PHG/IHO and spectral population dynamics—that forces a non-enumerative alignment direction whenever a satisfying state exists, or supplies a sound UNSAT certificate otherwise. That structural lemma is currently **open**.

## Lean proof sequence

1. Reuse the already-proved diversity cap and polynomial potential bound; do not duplicate them.
2. Define a finite Boolean polynomial representation and prove the degree-three expansion by induction on the number of coordinates / Boolean finite-difference identities.
3. Prove the exact Lagrangian agrees with that representation, term by term.
4. Prove the proposed M-311 resonance law is a state function and does not receive a target assignment or SAT answer.
5. Prove the resonance law's global alignment/escape lemma for every satisfiable 3-CNF, or construct a sound UNSAT certificate when no satisfying state exists.
6. Prove a polynomial bit-operation bound for the actual resonance update, not merely for the number of potential decreases.
7. Prove Boolean soundness/completeness and verify all certificates in Lean's kernel.

## Regression provenance

The prior draft's 21-clause, four-variable example was removed because its exact clause list could not be authenticated from the repository snapshot. The reported initial/target states and potential measurements are retained only as unverified notes; they are not a Lean regression theorem. No replacement formula is fabricated.

## Status

- Exact diversity cap: **proved in existing Lean source; kernel-run status for this branch not newly established**.
- Polynomial potential / strict-decrease bound: **proved in existing Lean source; kernel-run status for this branch not newly established**.
- Exact population spectral decomposition: **proved in existing Lean source; kernel-run status for this branch not newly established**.
- Universal global resonance alignment: **open**.
- Polynomial bit-cost of a universal alignment law: **open**.
- Universal SAT/UNSAT decision theorem: **not established**.
