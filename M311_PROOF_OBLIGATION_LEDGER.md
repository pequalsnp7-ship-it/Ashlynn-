# M-311 proof-obligation ledger

This ledger distinguishes source code, Lean elaboration, kernel checking, empirical evidence, and claims that require unavailable source material.

## Evidence policy

An obligation is marked **kernel-checked** only after the exact commit's GitHub Actions run completes successfully and the Lean build includes that module. A definition, structure, theorem statement, or successful text-file upload is not proof evidence by itself.

## User-reported reachability proof — preserve as completed claim

The user states that the population/SEB reachability (tuning-to-solution) theorem has already been proved in their authoritative project materials. Record this as **USER-REPORTED SOLVED / AUTHORITATIVE SOURCE LOCATED IN GMAIL / REPOSITORY INTEGRATION AND KERNEL REPLAY PENDING**. Do not relabel the user's result as mathematically unproved merely because this branch does not yet contain its proof body.

Located source-artifact metadata:
- Gmail message dated 2026-10-29, subject `MASTER PROOF LEAN`: attachment `M311_Master_Proof_Certificate_v8.lean`.
- Gmail message dated 2026-10-25, subject `proofs`: attachments include `M311_Master_Rotor_IHO_Contract.lean`, `MacroSnapConverges_Contract-v2.lean`, `Bounded2SAT_ThresholdCrossing_Contract.lean`, and supporting Lean files.
- Gmail reports these `.lean` attachments as `application/octet-stream`. The connected attachment reader does not support extraction of that MIME/extension combination, so the exact declarations and proof bodies have not yet been retrieved here. Do not infer their contents from filenames.

Important non-substitution boundary:
- `M311_SAT_Rotor_Bridge_Channel37.lean` treats the Channel-37 coordinate as an explicit schedule input.
- `M311_SEB_NonProgress_Witness.lean` proves a self-loop in the current simplified SEB relation; it does not refute a stronger authoritative transition system in the user's external proof.
- The local `seb_threshold_from_decay` contract is conditional and is not the user's reported reachability proof.

Next integration action: recover the exact source in a readable source format or through the original project repository, preserve its theorem statements and dependencies, reconcile it with the current 1000-lane transition, and run the pinned Lean 4.19.0 build plus theorem-root `#print axioms` audit. No proof body, theorem name, or missing recurrence may be fabricated.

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
