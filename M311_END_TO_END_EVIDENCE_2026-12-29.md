# Ashlynn NSIS / M-311 — end-to-end evidence ledger

**Recorded:** 2026-12-29  
**Repository:** `pequalsnp7-ship-it/Ashlynn-`  
**Branch:** `feat/ashlynn1-mainnet-mode-controller-20261229`  
**Verified source commit:** `41bf4e0b5897f3cbe54177d6fc7134d1fad76c13`

This ledger separates completed software/kernel checks from mathematical and physical obligations that remain open. A green build is not represented as a proof of P=NP or evidence of live mining.

## Verified on the source commit

### Software and regression tests

- GitHub Actions software self-test **#23**, run ID `52581912274`: **SUCCESS**.
- Python compilation of mining entry points, ASIC utilities, and coordinator: passed.
- SHA-256 and Bitcoin genesis SHA256d self-test: passed.
- Six typed Boolean header chunks, exact 80-byte round trip, 640-coordinate representation: passed.
- Ocean endpoint and payout-address validation self-test: passed.
- Darwinian 1,000-lane coordinator compile/self-test: passed.
- Ashlynn1 exclusive-mode controller tests: passed.
- Bitcoin header serialization/SHA256d regression tests: passed.
- Merkle autonomy and exact multivector regression tests: passed.

### Lean / kernel verification

GitHub Actions **M-311 Lean 4 Kernel Verification #1880**, run ID `52581912090`, source commit `41bf4e0b5897f3cbe54177d6fc7134d1fad76c13`: **SUCCESS**.

- Lean 4.19.0 Mathlib project: dependency resolution, cache retrieval, full `lake build`, `lake build M311`, and `lake env lean M311.lean` all passed.
- 6,666 build targets completed; imported M-311 aggregate modules elaborated and kernel-checked.
- Independent source-level audit ran successfully.
- Exported theorem-root axiom audit ran successfully; it did not get skipped.
- Separate Bitcoin SHA-256d proof job used Lean 4.33.1; pinned SHA-256 dependency build and `lake env lean AshlynnBitcoinKernel.lean` passed.
- Bitcoin kernel file contains no `sorry`, `axiom`, `native_decide`, `bv_decide`, or `unsafe` match in its dedicated forbidden-construct scan.

### Axiom audit interpretation

The audited exported roots report only Lean's standard logical/kernel dependencies in the output:
- `propext`
- `Quot.sound`
- `Classical.choice` on selected existence/finite-decision theorems

No project-authored axiom is listed in the audited roots. This is not a claim that every theorem in every future module has been audited; the exact exported root list is in `M311_Axiom_Audit.lean`.

## Mathematical scope: proved versus still open

### Kernel-checked semantic results

- SAT witness checker soundness/completeness and semantic correspondence.
- Finite verified-population membership and nonempty-population iff SAT.
- Exact finite assignment-space cardinality (2^n).
- Symbolic population membership equivalence to the verifier predicate.
- Abstract natural-valued rank well-foundedness and the implication that a genuinely strictly decreasing rank excludes self-loops.
- Current SEB relation's admissible stationary self-loop witness.
- Plücker/Klein relations and spectral population ranking contracts included in the aggregate build.
- Bitcoin SHA-256d refinement over the exact 80-byte header serialization, little-endian digest integer comparison, and compact-target admissibility predicates in the dedicated Lean 4.33.1 bridge.

### Explicitly NOT proved by the current source

1. **Polynomial-time SAT/UNSAT:** `populationDecision` is based on the finite universal assignment population, whose cardinality is exactly (2^n). The symbolic population is a predicate/specification; its nonemptiness is SAT itself, not an executable polynomial-time decision algorithm.
2. **M-311 complete efficient reachability:** no theorem proves that the actual Boolean-to-PHG-to-Gr(2,4)-to-IHO-to-SEB-to-Newton-Rotor transition process reaches a satisfying state for every satisfiable CNF.
3. **Strict progress of the actual transition system:** the abstract rank contract is conditional. The current SEB relation explicitly admits a stationary self-loop, so it cannot establish universal termination or progress as written.
4. **Polynomial worst-case bit complexity:** no uniform polynomial upper bound for all inputs is established.
5. **Polynomial UNSAT certificate:** the current exact UNSAT route relies on exhaustive assignment coverage; no polynomial-size, independently checkable UNSAT certificate for arbitrary CNF is proved.
6. **P versus NP:** no proof that P=NP or P≠NP is present.
7. **Protein-folding or physical resonance claims:** abstract geometry/controller structures do not prove a physical folding result or a physical resonance law.

The open obligations are mathematical gaps, not CI failures. A successful Lean build proves only the propositions actually formalized.

## Bitcoin / ASIC operational boundary

- The Lean SHA-256d/PoW refinement is a software/kernel result; it does not prove a shortcut to SHA-256d or an ASIC hashrate advantage.
- The Python Solo entry point is a reference CPU implementation, not competitive mining hardware.
- The Bitaxe Gamma bridge supports read-only AxeOS inspection by explicit device IP. Its pool-write path is opt-in via `--apply`.
- The Ashlynn1 mode controller remains a preflight/safety boundary. The recovered Gamma bridge is not yet wired into the controller's live-worker state machine.
- No physical device was reached in CI. No live ASIC hashrate, accepted share, submitted block, block discovery, or payout is claimed.
- No pool settings, ASIC frequency, voltage, firmware, or local network configuration were changed by these verification runs.

## Next proof/build work, in dependency order

1. Recover and formalize the exact M-311 state and transition semantics, including the source-backed Newton Rotor recurrence and the Boolean-to-manifold encoder/decoder.
2. Replace the stationary/self-loop-permitting SEB relation with a justified transition rule; prove a global strict-progress or well-founded ranking theorem for every legal transition.
3. Prove complete SAT reachability without constructing or enumerating all (2^n) assignments.
4. Derive a uniform worst-case polynomial bit-cost bound from the actual implementation, including population representation, mutation/recombination/resampling, spectral ranking, and verifier costs.
5. Produce a polynomially bounded UNSAT certificate with a kernel-checked independent verifier.
6. Extend the Bitcoin Lean bridge to transaction/coinbase/witness/Merkle/block-construction refinement if a full block-certificate theorem is required.
7. Wire the read-only ASIC telemetry bridge into Ashlynn1's worker state machine, then gate any start/write operation on verified live prerequisites and explicit authorization.

## Run references

- Software self-test #23: https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/52581912274
- Lean verification #1880: https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/52581912090
- Bitcoin kernel source: `proof-agent/bitcoin-kernel/AshlynnBitcoinKernel.lean`
- Exported theorem-root audit: `M311_Axiom_Audit.lean`
- Source audit: `proof-agent/source_audit.py`
