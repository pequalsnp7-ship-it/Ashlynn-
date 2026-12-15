# Ashlynn NSIS / M-311 — proof-obligation ledger

**Updated:** 2026-12-10  
**Repository:** `pequalsnp7-ship-it/Ashlynn-`  
**Verified branch:** `nsis-frequency-plucker-encoding`  
**Kernel toolchain:** Lean 4.19.0; Mathlib v4.19.0

This ledger separates source presence, successful Lean elaboration/kernel checking, theorem-root axiom inspection, empirical evidence, and claims that remain open.

## 1. E1 register bridge — kernel checked

The E1 register bridge is `M311_SAT_Register_Bridge.lean`, imported by the aggregate `M311.lean`.

The bridge proves the following semantic results:

- `check_encoded_assignment`: encoding a Boolean assignment into M-311 registers preserves the independent witness-checker result.
- `registerSAT_iff_IsSAT`: SAT over the complete M-311 register-bank domain is equivalent to ordinary witness-based SAT.
- `registerUNSAT_iff_not_IsSAT`: every M-311 register bank is rejected exactly when the CNF is UNSAT.
- `registerBankDecision_correct` and `registerBankDecision_no_iff`: the finite-domain decision specification has exact SAT and UNSAT semantics.
- `register_bank_cardinality`: the complete register-bank domain has `pStar ^ n` states.
- `decode_encode_assignment` and `encodeAssignment_injective`: the Boolean assignment encoding is lossless.

**Scope:** this is an exact representation and semantic-verification bridge. `registerBankDecision` is explicitly noncomputable and uses classical proposition decision; it is not an executable polynomial-time solver. The full register-bank domain has `(2^311 - 45)^n` states. The bridge does not prove polynomial-time reachability, P=NP, or an efficient UNSAT certificate system.

## 2. Reproducible kernel evidence

### Historical E1 build

- GitHub Actions run: [#73](https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/47925909296)
- Commit: `125a12458eb1270dc2677dca827e39f2c5bf7a5d`
- Branch: `target4-uniform-bit-complexity`
- Result: successful pinned Lean 4.19.0 aggregate build.

### Full aggregate build and E1 theorem-root audit

- Audit change: [PR #20](https://github.com/pequalsnp7-ship-it/Ashlynn-/pull/20), merged.
- Merge commit: `1546ecf8a14bfd22be9275e930ac4544adfc6fad`
- Audited source commit: `7c6236fbb202d3f713e12a4dde156347fb826f10`
- Pull-request CI run: [#273](https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/48497465180) — **success**
- Push CI run: [#274](https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/48497489412) — **success**
- Both runs installed Elan and Lean 4.19.0, resolved Mathlib v4.19.0, retrieved the Mathlib cache, built the imported modules and aggregate `M311`, and ran the theorem-root audit.
- Build commands: `lake build`, `lake build M311`, and `lake env lean M311.lean`.
- Axiom audit command: `lake env lean --trust=0 M311_Axiom_Audit.lean`.
- CI rejects any occurrence of `sorryAx` in the audit output.

The archived diagnostic artifact is `m311-kernel-verification-diagnostics` (artifact ID `16379305563`; SHA-256 digest `395c01737aa4ef1205f5d3a35c91330fb93ef8d7e1eb2240f1d3c081505453b3`). It contains the full aggregate build log and the explicit theorem-root axiom audit output.

**Axiom result:** every listed theorem root passed Lean kernel elaboration. The printed dependency sets contain only the standard Lean/Mathlib axioms `propext`, `Classical.choice`, and `Quot.sound`; no audited root depends on `sorryAx`. This is a theorem-root audit, not a claim that every declaration in every dependency has been exhaustively listed in this report.

The audit roots explicitly include the E1 SAT/UNSAT equivalences, encoded-assignment checker preservation, witness soundness/completeness, register encoding round-trip/injectivity, integer SEB transition, Plücker/Klein invariants, Grassmannian assignment codec, deterministic innovation, and unified Boolean/IHO/SEB invariants.

## 3. Other formal modules included in the successful aggregate build

The successful `M311` aggregate build includes the repository's current imported modules, including:

- Minkowski/Egan foundation and Channel 37/IHO/SEB controller definitions.
- Six-coordinate Plücker/Klein construction and fixed-point frequency/IHO encoding.
- Integer SEB transition and Plücker-coupled population state.
- Boolean witness verifier, exhaustive SAT baseline, finite population bridge, symbolic population, and scalable register encoding.
- Lossless per-coordinate Grassmannian assignment codec and deterministic innovation schedule.
- Unified Boolean–Plücker–IHO–SEB state and transition.
- Explicit noninjectivity witness for the separate legacy 8-bit Boolean-to-Plücker projection.

The CI logs contain some exponentiation-threshold and linter warnings; they did not prevent the successful build.

## 4. Reachability and complexity obligations — still open

1. **SAT reachability from arbitrary encoded input:** no theorem yet proves that the concrete population transition reaches a satisfying assignment for every satisfiable CNF. The current verifier-selection step filters the existing population; witness preservation is conditional on a witness already being present.
2. **General input-size dynamics:** the unified demonstration state currently specializes to eight Boolean variables. The general-n register codec is a representation theorem, not a general-n population reachability theorem.
3. **Population coverage and progress:** deterministic innovation proves scheduled free-coordinate flips under an explicit coverage premise. The premise has not been derived into a global SAT-reaching bound for the full transition. The legacy SEB relation admits a stationary self-loop; the strengthened integer controller has strict cycle increment but that alone does not imply SAT progress.
4. **Information-Lagrangian / Newton Rotor:** the complete source-backed recurrence and a proof that its state-dependent update forces the required population progress remain to be integrated and proved.
5. **Spectral/eigenvalue coupling:** the relevant operator, eigenspaces, spectral constraints, and their effect on actual candidate ranking/transition remain to be connected in a single proved refinement.
6. **UNSAT certificates:** the semantic theorem characterizes UNSAT as rejection of the entire finite register domain. A matching polynomial-size, polynomial-checkable general UNSAT certificate construction is not established.
7. **Uniform polynomial bit complexity:** the Target 4 composition theorem is conditional on fixed-work, step-count, and per-step cost inequalities. Those inequalities have not been derived from the concrete transition implementation.
8. **P versus NP:** no complete polynomial-time SAT algorithm or proof of P=NP is established by the current verified bridge.
9. **Bitcoin consensus and mining:** exact end-to-end block construction/submission correctness and a reproducible mining advantage remain separate open obligations. The SAT register bridge does not establish a Bitcoin mining advantage.
10. **Source-dependent physical model:** the original Egan-value equation and full IHO oscillator/coupling parameters still require their authoritative source definitions before physical resonance claims can be formalized.

## 5. Evidence rule

Mark a theorem **kernel checked** only when the exact source commit is included in a successful pinned Lean build and the named theorem roots pass the axiom audit. Keep conditional results conditional. Do not infer reachability from strict cycle order, polynomial time from finite representation, or global completeness from preservation of an already-present witness.


## 6. Current composed-progress branch verification — 2026-12-15

- Branch: `nsis-composed-progress-kernel`.
- Reachability obstruction source correction: commit `2f4c6405e50e75a31b6f3c8dbf3d3df237a3dd7b` clarifies that the exhibited escape flips two coordinates, not three.
- CI run [#437](https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/49648970992) checked commit `2f4c6405e50e75a31b6f3c8dbf3d3df237a3dd7b`. The imported modules and `M311_Global_Reachability_Obstruction` compiled, but `M311_Potential_Bounded_Progress` failed at the final application of `exactCoupledStep_decreases`: the goal retained an unreduced match on `exactAdmissibleMoves`. The theorem-root axiom audit was therefore skipped. This is a proof-script reduction/type-alignment failure, not a counterexample to the generic finite-descent theorem.
- Follow-up source repair: commit `62556737a246522c9313298d0300161264529b80` changes that application to use `simpa [CoupledPopulation.exactCoupledStep, hm]`, explicitly reducing the selected transition in the cons case. This repairs the identified elaboration mismatch at source level; it is **not yet kernel-verified** pending a fresh CI run.
- The substantive mathematical boundary remains unchanged: finite descent reaches a fixed point, and the separate SAT trap proves that a positive-energy fixed point can exist for the current one-bit controller. This does not establish global SAT reachability or polynomial complexity.


### Exact IHO-frequency / Plücker encoding — successful aggregate build evidence

- Source branch: `iho-plucker-axiom-free-20261215`; source commit: `1a322104ce86679563af3a3a99fecbe04ee59efa`.
- Module: `M311_IHO_Frequency_Plucker_Exact.lean`; blob `609042e8d0d32b537e93bedafa9469ef3a83bc94`.
- Pull-request CI run [#435](https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/49646811391) completed successfully on 2026-12-15. The pinned Lean 4.19.0 aggregate build explicitly compiled `M311_IHO_Frequency_Plucker_Exact`, then completed `M311` and `lake env lean M311.lean` successfully.
- The build log printed the axiom dependencies for the three selected roots: `iho_step_omega_product_exact` uses `propext`, `Classical.choice`, `Quot.sound`; `pluckerOf_satisfies_klein` and `joint_admissible_of_generated_plucker` use `propext`, `Quot.sound`. No `sorryAx` appears in those printed dependency sets. This run did not execute the separate `M311_Axiom_Audit.lean` theorem-root audit, so do not label it a full audit.
- The source itself explicitly defines the joint invariant as a product conjunction of controller admissibility and Klein-quadric membership; it does not claim that frequency causally determines Plücker coordinates. The unit-step frequency theorem witnesses the exact rational product (426/3787), while the Plücker theorem computes six minors and proves the Klein relation by ring normalization.
