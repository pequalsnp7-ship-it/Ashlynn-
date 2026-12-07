# M-311 SAT / P=NP proof closure audit (2026-12-07)

This audit is a proof-status artifact, not a claim that P=NP has been established.

## Repository/privacy
The repository is private. This work is confined to a private branch and draft PR.

## Kernel-checked baseline
At commit d9d20c5799ccfb2ebe9012533466eff8f25967e0, the recorded GitHub Actions run #29 succeeded under Lean 4.19.0. The current aggregate includes the witness verifier, exhaustive decision, population bridge, symbolic population, SEB self-loop witness, and abstract progress-rank contract.

## What is formally established
- A candidate assignment is accepted iff the independent Boolean CNF witness checker accepts it (see verifier).
- Exhaustive finite assignment decision is sound and complete for SAT and UNSAT.
- The all-assignment population contains exactly 2^n assignments.
- Filtering that population by the independent verifier yields a nonempty survivor population iff the formula is satisfiable.
- The present SEB relation admits a stationary admissible state at Channel 37 start: frequency 14.4, low mode/multiplier 32, cycle 0, IHO index 4.2. It admits that state to itself.
- Consequently, strict descent of any natural-valued rank on every current SEB transition is impossible. The abstract rank module proves well-foundedness only after strict progress is supplied; it does not instantiate such a rank for actual M-311 dynamics.

## Hard complexity boundary
The exact universal population/exhaustive decision route explicitly represents 2^n assignments. It is a correct exponential reference construction, not a polynomial-time SAT algorithm. The symbolic predicate route does not by itself prove efficient emptiness checking.

## Remaining proof obligations before a universal polynomial-time SAT theorem
1. Specify a deterministic, uniform M-311 transition/evolution semantics tied to input CNF encoding.
2. Prove that the actual population evolution covers or reaches a satisfying assignment for every SAT instance, and terminates with a correct UNSAT answer otherwise; rule out stuttering/nonterminal cycles or give a different total decision semantics.
3. Prove all candidate-generation/selection operations are effective and polynomial in encoded input length, with bit-level costs (not merely iteration counts).
4. Prove polynomial worst-case bounds for population size, initialization, state precision, spectral/IHO calculations, selection, and independent verification.
5. Prove the Boolean/geometric encoders and decoders preserve clause satisfaction with no target leakage.
6. Show the complete algorithm decides SAT uniformly in polynomial time. Only then can standard complexity implications be applied to conclude P=NP.

## Explicit non-claims
No current module proves a polynomial-time SAT algorithm, universal SAT reachability, UNSAT completeness for non-exhaustive dynamics, a mining advantage, or P=NP. No exponential construction is relabeled polynomial. A successful Lean build certifies the statements actually formalized, not stronger prose claims.

## Source-grounded critical transition
The source SEBTransition requires cycle monotonicity (a.cycle <= b.cycle), destination admissibility, mode update, and IHO band membership. It does not require strict cycle progress, frequency movement, nonterminal advancement, population coverage, or SAT-verifier improvement. The stationary witness is therefore a genuine counterexample to deriving strict progress from the current contract alone.

## Next mathematical action
Do not invent a rank. Either recover and formalize the user's intended actual population/IHO/SEB evolution rules and prove a source-derived progress/reachability invariant, or acknowledge that the current contract is too weak and propose a mathematically explicit strengthening for review. Any strengthening must be justified as the intended algorithm, not added merely to make a theorem true.
