# Ashlynn NSIS / M-311 — Progress Ledger

Updated: 2026-12-29
Working branch: `feat/m311-merkle-autonomy-20261229`
Base: `main`
Latest spectral Lean proof adjustment: `ff929948dd2b64f0c7c075c97b546f91a3e9f0b4`; preceding Python/CNF identity test: `3796755216a299a8ad8ff03bceed6ab4d2d2fe64`.

## This increment — spectral participation in population ranking

| Item | Status | Evidence / boundary |
|---|---|---|
| Exact-rational Lean ranking contract | ADDED — NOT YET KERNEL-VERIFIED | `M311_Spectral_Population_Ranking.lean` |
| Boolean-to-Gr(2,4) feature projection | ADDED — NOT THE SAT ENCODER | Eight Boolean features form two vectors in Z⁴; their decomposable bivector satisfies the Klein relation by the existing Plücker theorem. |
| Spectral participation functional | ADDED — NEW FORMALIZED FUNCTIONAL | Exact rational score couples eigenvalue, eigenspace dimension, eigenvector L1 mass, and six Plücker coefficients. Off-Klein states score zero. |
| Population ranking integration | ADDED — NOT YET EXECUTED IN CI | Exact `Fraction` score is a secondary selection coordinate after clause fitness; it affects parent pool ordering, elite retention, and best-member selection. |
| Dashboard/campaign profile input | ADDED | Optional `m311_spectral` object; rational values are numerator/denominator pairs; floating-point values are rejected. |
| Python regression tests | ADDED — NOT YET EXECUTED ON THIS COMMIT | Checks Klein projection, exact score values, ranking influence, campaign metadata, and confirms spectral metadata does not alter the CNF identity hash. |
| Lean theorem-root audit | UPDATED — NOT YET EXECUTED ON THIS COMMIT | `M311_Axiom_Audit.lean` now prints axioms for the new ranking roots. |
| Workflow registration | ADDED | The Lean workflow builds aggregate `M311` and then runs theorem-root audit if build succeeds; source scan is always-run. |

## Exact score contract

For a recovered spectral profile (s) and Plücker coordinates (p):

`score(s,p) = |eigenvalue| × eigenspaceDimension × (1 + L1(eigenvector)) × (1 + L1(p))`

The ranking uses Boolean clause fitness first and this exact-rational score second. The SAT certificate's CNF hash is computed only from the variable count and clauses; spectral metadata is separately hashed and cannot alter CNF identity. It is a selection heuristic, not a theorem that spectral participation improves SAT-solving complexity.

## Source-recovery limits — still open

- The repository's recovered `SpectralState` contains eigenvalue, eigenvector, and eigenspace dimension, but the original PHG/IHO spectral operator and its derivation are not present in the inspected source.
- The eight-bit Plücker projection is a ranking feature only. It is not the historical Boolean-to-manifold encoder and does not replace the CNF or alter witness semantics.
- No claim is made that the historical spectral equations have been recovered or that this adapter proves polynomial-time SAT.
- Polynomial worst-case bit complexity, complete efficient UNSAT decision, and full SHA-256d/Bitcoin consensus proofs remain open.

## Verification ledger

- Previous CI run #1766 (run ID `52511667414`) passed before this spectral-ranking increment. It does **not** verify the files added or changed in this increment.
- The current spectral Lean module, new Python tests, and expanded theorem-root audit are **NOT YET VERIFIED** by a new CI run. Workflow lookups for the latest Python test commit and spectral Lean proof adjustment returned no run.
- An attempt to create/update a PR through the connected GitHub integration was rejected with HTTP 403 (resource not accessible). No merge or deployment occurred.
- Do not mark the current increment complete until the new workflow reports Python tests, Lean build, source scan, and theorem-root audit outcomes.
