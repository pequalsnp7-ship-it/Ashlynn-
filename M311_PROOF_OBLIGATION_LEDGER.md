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
| Plücker scaling preserves Klein relation | same | Theorem authored; no successful kernel build yet | Pending |\n| Exact protein sequence/coordinate input state | M311_Protein_State.lean | Module authored and wired into aggregate; CI result pending | Authored; unverified |\n| Sequence projection preserves residue order and length | same | `rfl`/list-length theorem authored; CI result pending | Authored; unverified |

## Protein-folding proof boundary\n\nThe new `M311_Protein_State.lean` module defines a finite residue alphabet (`Fin 20`), ordered residues with exact integer coordinates, exact squared-distance restraints, and an encoded input state. Its current theorems establish only that the encoding preserves the supplied sequence and residue list. It does not derive a native conformation, prove that supplied coordinates are physically realizable, define a validated molecular energy, establish thermodynamic stability, or demonstrate prediction accuracy. Those remain open.\n\nThe 100 Lanes are an optional work-allocation method only; they are not parameters, premises, or axioms of any theorem. The intended proof sequence is: (1) encode sequence and measured/geometric constraints; (2) define the valid molecular state space and physical assumptions; (3) establish a mathematically valid coordinate-to-Plücker bridge; (4) prove the Klein-quadric and transition invariants; (5) formalize IHO/SEB/Newton-Rotor coupling and population invariants; (6) prove soundness/completeness or explicitly bounded guarantees; (7) compare predictions against held-out experimental structures and independent folding baselines.\n\n## Source-dependent obligations (cannot honestly be closed by guessing)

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

## Latest verification run — fixed baseline

- **Latest verified baseline:** GitHub Actions run **#578**
- **Run ID:** 50487111315
- **Commit:** `bfea2f54cbd2f817dca0c400e17e7053ba44fb4a`
- **Workflow:** M-311 Lean 4 Kernel Verification
- **Result:** completed successfully
- **Lean toolchain:** 4.19.0
- **Passed steps:** Python exact multivector regression tests (4), Lean toolchain setup, `lake update`, `lake exe cache get`, `lake build`, `lake build M311`, and `lake env lean M311.lean`.
- **Interpretation:** the modules imported by `M311.lean` at this commit built, elaborated, and were kernel-checked by Lean.
- **Scope limitation:** this run does **not** prove a polynomial-time SAT/UNSAT algorithm, a polynomial worst-case bit bound, or the claimed universal M-311 population/SEB reachability theorem. The SAT exhaustive and population bridge modules are reference constructions over the full assignment space; the strict-decrease obligation is not discharged by the current progress-rank contract, and the recovered SEB relation permits a stationary self-loop.
- **Historical run #573:** cancelled; it is not the latest verified baseline and does not supersede #578.
- **Baseline policy:** use commit `bfea2f54cbd2f817dca0c400e17e7053ba44fb4a` as the fixed comparison point for subsequent proof work. Do not silently move the baseline or upgrade an obligation without new source and successful kernel evidence.

Do not upgrade any status without new evidence.
\n\n## Protein module work branch\n\n- Branch: `protein-folding-m311-100-lanes`\n- Initial module: `M311_Protein_State.lean`\n- Registered in `lakefile.lean` and imported by `M311.lean`.\n- Status: source authored; no successful CI/kernel result recorded yet.\n