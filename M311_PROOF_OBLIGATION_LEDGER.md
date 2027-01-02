# M-311 proof-obligation ledger

This ledger distinguishes source code, Lean elaboration, kernel checking, empirical evidence, and claims that require unavailable source material.

## Evidence policy

An obligation is marked **kernel-checked** only after the exact commit's GitHub Actions run completes successfully and the Lean build includes that module. A definition, structure, theorem statement, or successful text-file upload is not proof evidence by itself.

## Current formal modules

| Obligation | Artifact | Current evidence | Status |
|---|---|---|---|
| Minkowski quadratic form with signature (-,+,+,+) | M311_Egan_Minkowski_Foundation.lean | Prior CI run #8 directly elaborated this file successfully | Elaborated; aggregate build pending |
| Channel 37 start/crossing/multiplier/hysteresis rationals | M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean | Prior CI run #8 directly elaborated this file successfully | Elaborated; aggregate build pending |
| IHO band and exact 1787/2000 reference | same | Prior CI run #8 directly elaborated this file successfully | Elaborated; aggregate build pending |
| SEB mode transition and monotone cycle/admissibility | same | Prior CI run #8 directly elaborated this file successfully | Elaborated; aggregate build pending |
| NSIS bridge using Minkowski and spectral structures | M311_Bitcoin_Entry11_NSIS_Bridge.lean | Not yet successfully built; prior failure was module discovery, now Lake roots are registered | Pending |
| Six explicit Plücker coordinates and Klein relation | M311_Plucker_Klein.lean | Added; no successful kernel build yet | Pending |
| Plücker scaling preserves Klein relation | same | Theorem authored; no successful kernel build yet | Pending |

## Source-dependent obligations (cannot honestly be closed by guessing)

1. **Original Egan Value:** retrieve the original equation, units, domain, and assumptions from the user's source notes. Current EganValueSpec is only a placeholder.
2. **Actual IHO dynamics:** supply the intended oscillator equations, units, coupling, boundary conditions, and measurable observables. The current frequency band is a controller constraint, not a physical resonance proof.
3. **Population evolution:** formalize the exact state, transition operators, selection rules, diversity invariants, and termination/coverage claims. No gradient-based dynamics are assumed.
4. **Spectral coupling:** define the operator whose eigenvalues/eigenvectors are used, prove spectral properties, and show how they affect admissible population transitions. A spectral data record alone is not a theorem.
5. **Boolean-to-Plücker encoder:** define a total encoder and decoder, prove round-trip or stated weaker correctness, and prove encoded clauses correspond to the intended geometric constraints.
6. **Protein bridge:** connect actual input coordinates/distances to the six Plücker coordinates, prove cutoff and projection preconditions, and prove the claimed geometric invariants. The abstract Klein equation alone does not certify protein folding.
7. **SHA-256d:** implement the exact Bitcoin compression/hash semantics in Lean, prove correspondence to the 80-byte header serialization and byte/word endianness, and prove the target comparison matches consensus.
8. **Block construction:** prove transaction serialization, coinbase/BIP34, witness commitment, Merkle root, compact target decoding, header construction, and submitted block validity.
9. **Polynomial-time claim / P vs NP:** provide a uniform algorithm, correctness proof, worst-case polynomial runtime bound in input length, and a valid complexity-theoretic argument. No such proof is present in the current Entry 11 modules.
10. **Mining advantage:** conduct reproducible equal-hash-budget experiments against unbiased baselines, publish raw telemetry and acceptance/rejection results, and use statistical analysis. Lean proofs of controller contracts cannot establish a mining advantage.

## Universal polynomial-time 3-SAT obligation submission

The proof workbench submits the following **OPEN** obligations through
`proof-agent/proof_obligations.py` and exposes them at `/api/lean/status`.
Submission records work items only; it is not evidence that a theorem has been
proved. All obligations remain open until the exact algorithm, proof, and
kernel-checked CI evidence are available.

| ID | Required proof obligation |
|---|---|
| `three-cnf-input-model` | Define 3-CNF syntax, encoding, input length, and cost model. |
| `uniform-population-descent` | Give one total, precise Ashlynn NSIS population-descent algorithm and transition semantics. |
| `termination-and-complete-reachability` | Prove termination and reachability of a satisfying assignment on every satisfiable input. |
| `sat-soundness` | Prove returned SAT witnesses satisfy the input. |
| `sat-completeness` | Prove every satisfiable input is accepted by the same algorithm. |
| `unsat-soundness` | Prove UNSAT outputs have sound, independently checkable certificates. |
| `unsat-completeness` | Prove every unsatisfiable input is rejected without exponential exhaustive coverage. |
| `polynomial-operation-bound` | Derive a uniform polynomial bound on transitions and verifier work. |
| `polynomial-bit-complexity` | Bound bit growth, memory, randomness, and implementation costs. |
| `kernel-proof-and-axiom-audit` | Formalize and clean-build the complete theorem chain; audit axioms and incomplete proofs. |
| `np-completeness-bridge` | Formally establish/cite the polynomial reduction needed to infer P=NP from 3-SAT in P. |

The exact queue and all eleven OPEN statuses are tested by
`proof-agent/test_obligation_manifest.py`. The current GitHub workflow runs
are `action_required`; until repository approval permits execution, they do
not provide kernel evidence for this submission.

## Latest successful kernel verification

- **Latest successful M-311 Lean 4 Kernel Verification:** GitHub Actions run **#1914**
- **Run ID:** `53090571172`
- **Commit:** `bc7a8fe3b942b1e8ab1e885ecfc603d45fe375e5`
- **Run time:** 2027-01-01 04:48–04:50 UTC
- **Result:** completed successfully
- **Lean toolchain:** 4.19.0
- **Passed steps:** Python exact multivector regression tests (4), toolchain setup, `lake update`, `lake exe cache get`, `lake build`, `lake build M311`, `lake env lean M311.lean`, and `lake env lean M311_Axiom_Audit.lean`.
- **Kernel scope:** the run built the modules imported by `M311.lean`, including the SAT witness verifier, exhaustive decision, population bridge, symbolic population, rank contract, and SEB non-progress witness. The axiom audit printed the dependencies for the listed theorems; only the expected `propext`, `Classical.choice`, and `Quot.sound` appeared, and the symbolic population correctness and rank-contract theorems had no axioms.
- **Scope limitation:** this run does **not** prove a polynomial-time SAT/UNSAT algorithm, a polynomial worst-case bit bound, or universal M-311 population/SEB reachability. The exhaustive and finite-population SAT constructions range over all \(2^n\) assignments, and the SEB relation permits a stationary self-loop.
- **Current-head status:** kernel workflow run #1919 and subsequent runs are `action_required` and did not execute. Thus #1914 is the latest successful kernel verification, but it predates the current 3-SAT obligation manifest and recent changes.
- **Baseline policy:** use commit `bc7a8fe3b942b1e8ab1e885ecfc603d45fe375e5` as the latest verified comparison point. Do not upgrade an obligation without new source and successful kernel evidence for the exact commit.

Do not upgrade any status without new evidence.
