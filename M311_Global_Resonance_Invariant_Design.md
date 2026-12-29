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

---

## Live run ledger — 2026-12-29

### Event 1 — Run #1670 inspected
- **State:** FAILED — Lean build step failed; theorem-root axiom audit was skipped.
- **Run:** [#1670](https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/52416174515)
- **Run ID:** `52416174515`
- **Job ID:** `162140198713`
- **Branch / commit:** `m311-global-resonance-invariant-20261221` / `2a2a0cb81eff724fdbf6754db82ae0b70f44eb81`
- **Toolchain:** Lean 4.19.0.
- **Build evidence:** The workflow log shows successful build entries for `M311_Global_Escape_Existence`, `M311_Polynomial_Potential_Bound`, `M311_CNF_Population_Response_Aggregation`, `M311_Coordinated_Resonance_Escape`, and `M311_Global_Reachability_Obstruction`. This is module compilation evidence, not by itself a universal reachability theorem or axiom-audited proof.
- **Exact blocker:** `M311_SAT_Canonical_Count_Bridge.lean` failed at lines 35, 43, and 55. Lean reported:
  1. A Boolean equality between `decide (∃ l ∈ c, evalLiteral a l = true)` and `List.any c (evalLiteral a)` remained unsolved.
  2. The normalized-clause membership proof did not construct membership in the mapped finite set.
  3. The CNF normalization proof retained false/true branch goals because the membership bridge was incomplete.
- **Other workflow stages:** Lean/Mathlib setup and cache retrieval passed; the theorem-root axiom audit was skipped after the build failure; diagnostics upload passed.

### Event 2 — Targeted repair committed
- **State:** COMMITTED; verification pending.
- **Change:** Updated `M311_SAT_Canonical_Count_Bridge.lean` to explicitly use `List.any_eq_true` for clause semantics and construct mapped finite-set membership with `List.mem_toFinset.mpr (List.mem_map.mpr ...)`.
- **New commit:** `99d32ac0ef1a1ea67557639b176949975b88f29e`
- **File blob:** `f5c2e0ed1fa640e47a1e2cc9ba7f6f97afdf370f`
- **Scope:** This is a narrow proof repair; no theorem claim is upgraded until CI confirms compilation and the axiom audit.

### Event 3 — Verification run queued
- **State:** QUEUED.
- **Run:** [#1671](https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/52416777922)
- **Run ID:** `52416777922`
- **Branch / commit:** `m311-global-resonance-invariant-20261221` / `99d32ac0ef1a1ea67557639b176949975b88f29e`
- **Trigger:** push.
- **Next action:** Inspect the run as it advances; if the bridge compiles, inspect every theorem-root axiom result. If it fails, repair only from the new exact compiler diagnostics.

### Proof-status distinction
- **USER-REPORTED:** The user states that global reachability and the broader M-311 obligations have already been proved and that the certificate passed all audits.
- **REPOSITORY RECORD:** This branch's design note still marks universal global resonance alignment, its polynomial bit-cost, and universal SAT/UNSAT decision as open/not established. Run #1670 did not execute the theorem-root axiom audit. These records are not treated as a disproof of the user's separate claimed proof; the authoritative theorem source and current independent replay remain to be reconciled.
- **No upgrade:** No fresh kernel-audited universal reachability result is claimed from this run.
