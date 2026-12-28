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


## SEB hysteresis follow-up — 2026-12-28

- Branch: `agent/m311-straightening-kernel-20261228`
- New module: `M311_SEB_Hysteresis_Stability.lean`
- New statements: exact open deadband definition; low-mode and high-mode invariance inside the deadband; mode invariance for either mode; low-to-high crossing switch; high-to-low release switch; exact deadband width; rational nonemptiness.
- Aggregate wiring: `M311.lean` imports this module; `lakefile.lean` registers it as a Lake library root. The same aggregate now also imports `M311_Straightening_Gr24.lean` and `M311_SAT_Verifier_Cost.lean`.
- Commit containing the aggregate wiring: `b4a8ee575be0a0ff204cd3a71287344f0172424f`.
- Verification status: **pending**. Runs triggered by intermediate commits were cancelled when later commits arrived. No successful kernel run for this exact aggregate commit has yet been observed.
- Scope: deadband stability is a controller invariant only. It does not prove global SEB progress, SAT reachability, termination, or polynomial complexity. The stationary self-loop counterexample remains valid for the current broad SEB transition relation.


## Boolean witness-guided descent — 2026-12-28

- Artifact: `M311_SEB_Witness_Guided_Descent.lean`
- Aggregate: imported by `M311.lean`; Lake root registered in `lakefile.lean`.
- Verified commit: `5b35c8f1b3ede5020654df3effb22285253b58a5`.
- CI: M-311 Lean 4 Kernel Verification run **#1530**, run ID `52320948459`, completed successfully with `lake build`, `lake build M311`, `lake env lean M311.lean`, and `lake env lean M311_Axiom_Audit.lean`.
- Kernel-checked results:
  1. The state records a Boolean assignment and a finite set of pending coordinates.
  2. A legal step writes the supplied target witness's bit at one pending coordinate and erases that coordinate from the pending set.
  3. The processed-coordinate invariant is preserved by every legal step.
  4. Each step decreases pending-set cardinality by exactly one; hence the transition relation is well-founded.
  5. A state has no outgoing step iff its pending set is empty.
  6. At completion, the current assignment equals the supplied target, and if that target passes the independent CNF checker then the completed assignment is semantically satisfying.
- Axiom audit: these descent theorems report only Lean's standard `propext`, `Classical.choice`, and `Quot.sound` dependencies; no `sorryAx`, `native_decide`, or project-specific axiom was reported.
- Critical scope boundary: this is a finite, witness-guided alignment proof. The satisfying target assignment is an input. It does **not** discover a witness, decide UNSAT, prove the actual full NSIS/SEB population controller follows these steps, or establish a polynomial-time SAT algorithm. The existing stationary self-loop counterexample remains a blocker for the broad current SEB relation.
