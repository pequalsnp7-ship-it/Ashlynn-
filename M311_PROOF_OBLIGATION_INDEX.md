# M-311 complete proof-obligation index

This index distinguishes existing Lean proof terms from open obligations needed for the stronger M-311 claims. The companion audit covers all theorem declarations in the current imported source set. Passing it certifies axiom dependencies only, not the open obligations below.

## A. Existing formal results covered by the audit

| Area | Existing result | Scope boundary |
|---|---|---|
| Boolean SAT semantics | Literal, clause, CNF evaluation; witness checker soundness/completeness | Verifies a supplied assignment; does not find one |
| SAT decision reference | Exhaustive SAT/UNSAT equivalence | Enumerates a space of size 2^n |
| Finite population bridge | Survivor equivalence and exact cardinality | Initial population is 2^n |
| Symbolic population | Exact predicate/nonemptiness equivalence | Deciding nonemptiness is SAT itself |
| Progress mathematics | Well-foundedness of strict natural rank; descending-chain bound | Does not prove actual M-311 transitions strictly descend |
| SEB contract | Exact controller constants, monotonicity and admissibility | Current relation has a stationary self-loop |
| SEB obstruction | Admissible self-loop and impossibility of strict natural rank for current relation | Applies to current relation, not a redesigned formula-conditioned transition |
| Minkowski layer | Metric expression and preservation contract | No source-backed Egan equation or integrated SAT transition |
| Plücker layer | Integer Klein relation and scaling examples | No SAT-to-Gr(2,4) encoder/decoder or application bridge |
| NSIS bridge | Minkowski-stage preservation and lifted SEB invariants | Spectral data is carried, not used to select SAT population members |
| Bitcoin controller | Independent target predicate and controller contract | Does not prove SHA-256d implementation or mining advantage |

## B. Open mathematical obligations for polynomial SAT

These remain OPEN. They must become concrete definitions and proved theorems, not axioms, opaque assumptions, or sorry placeholders.

1. Input model and size: exact 3-CNF encoding and bit length L, including variable indices, clauses, empty clauses, duplicates, and malformed inputs.
2. Boolean encoding: total M-311 Boolean-state encoder/decoder; prove round-trip correctness and preservation of CNF semantics.
3. PHG / Grassmannian bridge: define the map from Boolean factors into PHG and Gr(2,4); prove Klein relation and decoding correctness.
4. IHO operator: specify operator, domain, coefficients, boundary conditions, exact arithmetic; prove algebraic properties.
5. SEB coupling: define formula-conditioned transitions and how clause violations constrain legal states. Current controller-only relation is insufficient.
6. Information-Lagrangian: define the functional on encoded states and prove its change under every legal transition; assume no decrease.
7. Newton Rotor: formalize exact rotor state and transition, including channel, crossing, multiplier, hysteresis, and snap semantics; prove determinism and boundaries.
8. Population operators: formalize mutation, recombination, dithering, resampling, elite retention, diversity, pruning, and selection as state transformations.
9. Spectral participation: define the operator and prove eigenspace/eigenvalue scores actually affect selection, not merely telemetry.
10. Global invariant: prove it for every reachable state from the encoded initial state through every legal transition.
11. Progress or complete alternative: prove well-founded progress for the actual formula-conditioned transition, or another complete termination argument. The present SEB self-loop refutes strict descent for the present relation.
12. Universal SAT coverage: prove every satisfiable input reaches an assignment accepted by the independent verifier, without hidden witness leakage.
13. UNSAT route: prove every unsatisfiable input terminates with a sound, independently checkable UNSAT certificate. Timeout is UNKNOWN, never UNSAT.
14. No exponential fallback: prove the implementation neither enumerates all 2^n assignments nor hides equivalent exponential work.
15. Representation bit width: bound every state field, candidate, Plücker coordinate, rational/fixed-point value, spectral certificate, and intermediate arithmetic in L; prove overflow/rounding preserves semantics.
16. Per-step bit cost: define exact operation accounting for the executable transition and prove a uniform worst-case bound.
17. Iteration bound: prove a uniform transition bound for every input, not merely termination of individual runs.
18. Total polynomial complexity: combine iteration count, per-step cost, verifier cost, and certificate checking into a uniform polynomial in L.
19. Independent checker refinement: prove executable implementation refines the mathematical transition and final SAT/UNSAT verifier.
20. Axiom and trust audit: audit every public theorem and extraction boundary; reject sorryAx, custom axioms, untrusted evaluation dependencies, and unreviewed assumptions.

A completed universal decision proof together with a uniform polynomial bit-operation bound for 3-SAT would imply 3-SAT is in P and hence P = NP. This index does not claim that result has been established.

## C. Separate Bitcoin consensus obligations

- Exact 80-byte header serialization and endianness.
- Lean SHA-256 compression and SHA-256d correspondence.
- Compact target decoding and exact target comparison.
- Merkle-root and witness-commitment correctness.
- Coinbase and transaction serialization correctness.
- Candidate block validity under an independent consensus verifier.

## D. Status rules

- PROVED IN SOURCE: a theorem declaration with a proof term exists in current source.
- AXIOM-AUDITED: strict audit passed for the exact commit and theorem list.
- OPEN: no proof term currently discharges the obligation.
- BLOCKED BY SOURCE: original project equations/specifications are missing.
- COUNTEREXAMPLE: a formal witness refutes the current contract's claimed property.

Do not promote status based on theorem names, specification structures, unrelated green builds, or successful file uploads.
