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

## Latest verification run

- Workflow run: 47168294322
- Commit: 68040516ebbdf6fd6b45dbe8945c51f70990f44b
- Workflow: M-311 Lean 4 Kernel Verification
- At last inspection: job in progress during Lean toolchain installation; no final build result yet.

Do not upgrade any status without new evidence.

## Target 4 — uniform runtime and bit complexity (2026-12-07)

- Added `Ashlynn_NSIS_M311_Complexity_Bounds.lean` and registered it in `lakefile.lean` and the aggregate `M311.lean`.
- The module defines an explicit per-step cost ledger for population selection, SEB, IHO, Plücker, spectral/eigenspace work, mutation/recombination, diversity/resampling/pruning, and Newton Rotor.
- Fixed costs separately include input parsing, Boolean codec, and final candidate decoding; repeated independent-verifier calls are included in per-step costs.
- It proves the conditional arithmetic composition theorem: if fixed work is bounded by (c_0(V+1)^3b(V)), step count by (c_1(V+1)^2), and each step by (c_2(V+1)b(V)), where (b(V)=lfloor\log_2(V+1)\rfloor+1), then total bit cost is bounded by ((c_0+c_1c_2)(V+1)^3b(V)).
- **Status: CONDITIONAL CONTRACT AUTHORED; KERNEL REPLAY PENDING; ACTUAL M-311 BOUNDS OPEN.** The three uniform inequalities have not yet been derived from the concrete transition implementation. The theorem does not establish a polynomial-time SAT algorithm or P=NP.
- The precision-depth term is explicit and input-dependent. This module does not claim that fixed 53-bit binary64 mantissas suffice for arbitrary input sizes.
