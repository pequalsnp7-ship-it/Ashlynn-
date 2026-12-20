# Run 673 — Polynomial-Time Closure Audit

**Branch:** `research/run673-polynomial-proof-audit`  
**Base commit:** `e630c724b81bf5460f8a2553a6110eb1138cfd10`  
**Run:** GitHub Actions workflow run `50518408595`  
**Toolchain:** Lean 4.19.0  
**Purpose:** Record the exact remaining mathematical obligations without changing the Run 673 source baseline or upgrading conditional statements into theorems.

## Executive result

**Polynomial-time SAT/3-SAT is not proved by Run 673.** The existing source proves witness-checking correctness and an exhaustive finite decision specification, but the exhaustive population contains exactly (2^n) assignments. The symbolic population avoids materializing those assignments but makes the decision question equivalent to asking whether the satisfying subset is empty.

The current SEB transition contract also admits an admissible stationary self-loop. Therefore the current contract does not imply strict progress, termination, satisfying-assignment reachability, or a polynomial generation bound. The generic progress-rank theorem only applies after strict descent and polynomial initial-rank/step-cost bounds have been proved for the actual transition.

This is a source-level audit, not a P=NP proof and not a claim that no stronger M-311 transition can exist.

## Verified Run 673 identity

- Repository: `pequalsnp7-ship-it/Ashlynn-`
- Commit: `e630c724b81bf5460f8a2553a6110eb1138cfd10`
- GitHub Actions run ID: `50518408595`
- Artifact ID: `17321344387`
- Artifact SHA-256: `a4772c598902c21993d0010a82153bf8d1a702dd68a3441572ae4bd4d548af16`
- Lean toolchain: `leanprover/lean4:v4.19.0`
- Recorded workflow job: success; `lake build`, `lake build M311`, and `lake env lean M311.lean` completed successfully.

The artifact was downloaded and its SHA-256 recomputed in this audit; it matches the recorded digest. The artifact contains the verification record and source-hash manifest, not the full source archive. The source tree was therefore read from the exact repository commit.

## What the current source proves

| Module | Established result | Limitation |
|---|---|---|
| `M311_SAT_Witness_Verifier.lean` | A supplied assignment is accepted iff it satisfies the CNF; soundness and completeness of witness checking. | Does not find a witness. |
| `M311_SAT_Exhaustive_Decision.lean` | Exhaustive decision is correct for SAT and UNSAT. | Assignment space has (2^n) elements. |
| `M311_SAT_Population_Bridge.lean` | Filtering the universal assignment population by the verifier is exact. | Initial population cardinality is (2^n). |
| `M311_SAT_Symbolic_Population.lean` | An intensional predicate represents exactly the satisfying assignments. | Deciding non-emptiness is still the SAT problem; this is not an executable polynomial solver. |
| `M311_SEB_NonProgress_Witness.lean` | The present SEB relation admits an admissible stationary self-loop. | Refutes any derivation of strict progress from the current contract alone. |
| `M311_Progress_Rank_Contract.lean` | A genuinely strictly descending natural rank is well-founded; a descending chain is bounded by its initial rank. | Does not prove the actual transition strictly decreases such a rank, nor bound initial rank or per-step bit cost polynomially. |

## Required theorem chain for a polynomial decision result

A complete deterministic polynomial-time result needs all of the following, with no unproved premise hidden in a structure field or theorem hypothesis:

1. **Exact input representation.** A polynomial-time encoder from arbitrary 3-CNF inputs to M-311 states, with a proved decoding relation and input-size/bit-growth bound.
2. **Concrete transition refinement.** One exact population transition matching the executable implementation, including selection, mutation, recombination, diversity repair, resampling/pruning, and the intended SEB / Information-Lagrangian / Newton Rotor / Channel 37 / IHO coupling. No missing equations may be supplied by assumption.
3. **Independent acceptance.** Every SAT output must be decoded and checked against the original CNF by the independent verifier.
4. **Uniform SAT reachability.** For every satisfiable input, the concrete transition must produce a verified witness within a proved (p(n)) bound. A positive mutation rate, finite experiments, or a non-increasing violation count is insufficient.
5. **Complete UNSAT decision.** For every unsatisfiable input, the algorithm must terminate with a sound, complete certificate or other verified NO condition within a polynomial bound. A supplied-certificate checker is not a certificate generator.
6. **Polynomial bit complexity.** Bound population size, generations, integer/rational bit growth, spectral calculations and precision, sorting, encoding/decoding, verification, memory, and certificate construction/checking by one polynomial in the encoded input length.
7. **Kernel and implementation bridge.** Replay the theorem roots under the pinned toolchain, audit dependencies/axioms, and prove that the executable transition refines the formal transition.

The current Run 673 modules do not supply items 1–6 as a complete chain.

## Non-progress obstruction already formalized

`M311_SEB_NonProgress_Witness.lean` constructs `stationaryAdmissibleState` and proves:

- the state is admissible;
- the state transitions to itself under the current `SEBTransition` relation;
- its cycle does not strictly increase.

Consequently, no theorem of strict descent can follow from the current SEB relation and admissibility premises alone. A revised transition may exclude this state, but the exclusion must be derived from the actual equations and proved—not added as an unconditional progress axiom.

## Population proof boundary

The exact useful invariant for an elite-preserving population is non-increase of the best violation score. It does not imply strict decrease. Any stronger proof must identify a concrete formula-dependent transition rule that excludes zero-innovation plateaus and prove a uniform bound on its escape behavior. Random mutation, diversity injection, or eigenvalue tie-breaking by themselves do not establish that bound.

The (0.8935=1787/2000) threshold is not a SAT predicate and cannot be used as a witness or UNSAT test.

## Next implementation sequence

1. Recover and reconcile the authoritative bidirectional SAT↔M-311 codec proof and the user-reported population/SEB tuning-to-solution proof, preserving their original source and theorem names. They are not present in the retrieved Run 673 source tree.
2. Specify the full concrete population transition from its actual source equations; prove executable/formal refinement and the Boolean/geometry representation bridge.
3. Prove a non-stalling reachability theorem for that transition. If it cannot be proved, report the exact narrower fragment supported rather than claiming unrestricted SAT.
4. Prove a complete polynomial UNSAT path, not merely a sound checker for supplied certificates.
5. Derive one uniform polynomial bit-cost theorem for the complete algorithm.
6. Run fresh pinned Lean CI and theorem-root axiom audits after each proof-bearing change.

## Status

- Run 673 source identity: **retrieved**.
- Recorded kernel workflow: **success**, verified against the downloaded artifact digest.
- Witness verifier correctness: **present in source; included in recorded aggregate build**.
- Exhaustive SAT/UNSAT correctness: **present in source; exponential reference route**.
- Current SEB strict progress: **refuted for the current relation by a formal self-loop witness**.
- Actual population universal reachability: **not proved by this source set**.
- Polynomial UNSAT completeness: **not proved**.
- Uniform polynomial bit complexity: **not proved**.
- P = NP: **not proved**.

No baseline source files were overwritten. This branch contains an audit delta only; it does not silently change Run 673's theorem statements or proof status.
