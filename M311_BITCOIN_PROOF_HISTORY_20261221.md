# Ashlynn NSIS / M-311 — Bitcoin proof history
## 2026-12-21 UTC audit

This record preserves the exact state of the five-stage Bitcoin proof effort. It distinguishes authored Lean source, CI execution, kernel verification, and unproved obligations.

## Scope: five proof stages

| Stage | Required result | Current artifact/evidence | Status |
|---|---|---|---|
| 1. Compact target | Exact Bitcoin compact `nBits` decoding, negative/overflow/zero rejection, expansion, and network `powLimit` check | `M311_Bitcoin_Compact_Target.lean`; exact mainnet difficulty-one component, expansion, validity, and 256-bit-bound theorems authored | **Authored; kernel result pending** |
| 2. SHA-256 | Exact SHA-256 compression, message schedule, padding, and digest semantics in Lean | No complete Lean implementation in this branch | **Open** |
| 3. SHA-256d/genesis | Double-hash the exact 80-byte genesis header and match the published digest with Bitcoin byte order | Existing block certificate serializes an 80-byte header, but current frequency/Boolean modules abstract the hash; no Lean SHA-256d proof | **Open** |
| 4. M-311 coupling | Feed the independently computed digest and exact target comparison into the actual M-311 state transition | Current engine module has a controller-admissibility theorem and a consensus-hit structure; it does not yet prove the actual transition produces a valid hit | **Open** |
| 5. Reachability/termination | Prove a valid consensus hit is reachable from specified initial states and establish a sound termination bound, without assuming the conclusion | Existing `ReachedConsensusHit` requires reachability as a field; no unconditional reachability theorem is present | **Open** |

## Repository actions

- Repository: `pequalsnp7-ship-it/Ashlynn-`
- Working branch: `btc-sha256d-kernel-repair-20261221`
- No changes were made to repository visibility or access settings.
- No changes were made to `main`.

### Commit 1 — compact-target source

- Commit: `7bdce12fc8469c5db974c87240cf567d6debeadf`
- Added `M311_Bitcoin_Compact_Target.lean`.
- Registered the module in `lakefile.lean` and aggregate `M311.lean`.
- Added a direct compact-target command to `.github/workflows/lean-kernel.yml`.
- The module encodes the compact size, word, mantissa, sign and overflow checks; exact target expansion; a network `powLimit` predicate; and mainnet difficulty-one arithmetic theorems.

### CI attempt — direct kernel workflow

- Run ID: `50927929147` (workflow run number 4)
- Tested commit: `7bdce12fc8469c5db974c87240cf567d6debeadf`
- Outcome: **failed before theorem compilation**.
- Exact failure: `No lake-manifest.json found. Run lake update to generate manifest`.
- Interpretation: this is a CI setup/configuration failure, not a Lean theorem counterexample and not a kernel rejection of Stage 1.
- Lean installation itself succeeded; project configuration stopped before build and all direct theorem checks were skipped.

### CI repair

- Commit: `13d25b93bae54dfc75ee9cd4c69e91335871ed05`
- Updated `.github/workflows/lean-kernel.yml` to install the pinned Lean 4.19.0 toolchain and run `lake update` before invoking `leanprover/lean-action`.
- This is a workflow repair only. It is not mathematical proof evidence until a subsequent run completes successfully.

### Parallel extended verification

- Run ID: `50927929021` (workflow run number 790)
- Tested commit: `7bdce12fc8469c5db974c87240cf567d6debeadf`
- Last observed state: Lean installation and `lake update` completed; Mathlib cache retrieval was in progress. The final build/kernel result was not available at the time of this record.
- Python multivector regression tests and Bitcoin SHA256d/compact-target known-answer tests completed successfully in this run. These Python tests are supporting regression evidence, not a Lean kernel proof.

## Proof integrity rules

1. No SHA-256 or SHA-256d claim until Lean contains the actual algorithm, not a stub or uninterpreted hash.
2. No Bitcoin proof-of-work claim until byte order, compact-target rules, serialization, and exact integer comparison match consensus.
3. No M-311 reachability claim if the theorem assumes the desired reachability implication or stores it as a field.
4. No termination or polynomial-cost claim from a generic rank contract unless the actual M-311 transition is proved to decrease that rank and the bit-cost bound is instantiated.
5. No `sorry`, placeholder hash, unproved axiom, `native_decide` shortcut, or conditional bridge may be presented as a completed proof.
6. Keep mathematical status separate from CI/infrastructure status.
7. Preserve the owner's previously designated completed M-311 workstreams; this Bitcoin-specific five-stage audit does not reopen them.

## Next action

Wait for the repaired workflow and extended verification to complete. If Stage 1 passes, proceed to the actual Lean SHA-256 compression and padding implementation, with known-answer vectors used as regression checks and the genesis header as the end-to-end SHA-256d target.
