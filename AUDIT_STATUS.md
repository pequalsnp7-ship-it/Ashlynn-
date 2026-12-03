# Ashlynn NSIS / M-311 — Evidence-Gated Recovery Ledger

**Audit date:** 2026-12-03  
**Repository:** pequalsnp7-ship-it/Ashlynn-  
**Default branch:** main  
**Pinned Lean:** leanprover/lean4:v4.19.0  
**Mathlib:** v4.19.0

## Live repository inventory

The live main branch contains the Lean core, Entry 11 controller/bridge, Plücker/Klein algebra, SAT witness verifier, finite and symbolic population specifications, exhaustive SAT baseline, progress-rank contract, SEB non-progress witness, Lake configuration, and GitHub Actions kernel workflow. It also contains two SPIDER_FOUNDRY Python scripts and research/obligation documents. This supersedes the earlier inaccurate statement that the repository contained only README.md.

## Verified main-branch baseline

- Commit: d9d20c5799ccfb2ebe9012533466eff8f25967e0
- GitHub Actions run: 47176149312, run 29
- Workflow: M-311 Lean 4 Kernel Verification
- Result: SUCCESS
- Completed steps: checkout, install pinned Lean 4.19.0, resolve Mathlib v4.19.0 and generate manifest, retrieve Mathlib cache, build imported M-311 modules with Lake.
- Scope: successful Lake build/kernel elaboration of registered modules at that commit. This run did not execute the newly added theorem-root axiom audit module because that module was added later on a separate branch.

## Ground rules

- Preserve the Ashlynn NSIS/M-311 architecture and its population-based tuning/alignment framing. This framing is not itself evidence of a physical resonance mechanism or complexity-theoretic result.
- No target leakage: hidden target, answer, hash, or target-derived information must not enter candidate generation or ranking.
- Independent verification remains authoritative; candidate scores, spectral bounds, heuristics, and empirical success are not proofs.
- Never mark an obligation PROVED without a reproducible Lean kernel check or independently checkable mathematical proof.
- Never claim profitability, mainnet block submission, SAT completeness in polynomial time, P=NP, or protein-folding resolution without evidence and exact scope.
- No exponential fallback may be represented as polynomial-time success.

## Evidence-backed status

| Workstream | Status | Evidence available | Remaining closure |
|---|---|---|---|
| Lean toolchain and aggregate build | BASELINE PASS | Run 47176149312 on commit d9d20c5; Lean 4.19.0 + Mathlib v4.19.0; Lake build success | Re-run after each change; theorem-root axiom report |
| SAT witness checker | FORMALIZED | M311_SAT_Witness_Verifier.lean; checker soundness/completeness theorem declarations included in successful aggregate build | Confirm exact axiom report and external parser/byte boundary |
| Exhaustive SAT decision | FORMALIZED, EXPONENTIAL | M311_SAT_Exhaustive_Decision.lean; exact finite assignment count 2^n | Not a polynomial algorithm |
| Finite population bridge | FORMALIZED, EXPONENTIAL | M311_SAT_Population_Bridge.lean; all assignments retained and verifier filters | Does not establish efficient population generation |
| Symbolic population | FORMALIZED SPECIFICATION | M311_SAT_Symbolic_Population.lean; membership iff verifier acceptance | Emptiness decision is still SAT; not an executable solver |
| SEB controller | FORMALIZED CONTROLLER CONTRACT | Exact 588.8 crossing, 0.05 hysteresis, 32/33.5 multipliers, IHO reference 1787/2000 | Actual Newton Rotor trajectory and CNF-coupled dynamics |
| SEB progress | COUNTEREXAMPLE FORMALIZED | M311_SEB_NonProgress_Witness.lean proves admissible stationary self-loop | A stronger concrete transition must exclude this behavior |
| Progress rank | ABSTRACT CONTRACT | M311_Progress_Rank_Contract.lean | Concrete formula-derived rank and transition proof missing |
| Polynomial progress certificate | HARDENING PATCH PENDING CI | PR #1 changes fields to carry polynomial-bound witnesses and actual initial-state/step-cost bounds | Must pass CI; still no concrete certificate instance |
| Plücker/Klein algebra | FORMALIZED ALGEBRA | Six explicit integer coordinates and Klein relation; scaling preservation theorem | Actual assignment encoder/decoder and application refinement |
| Minkowski/Egan | PARTIAL | Minkowski quadratic form and isometry contract | Original Egan Value equation and project-specific semantics |
| IHO spectral layer | NOT IN CURRENT LEAN ROOTS | Historical Python/C++ evidence only | Exact operator, certified spectrum/eigenspaces, causal selection |
| Information-Lagrangian | SOURCE NOT RECOVERED | No exact CNF-side formula in live repo | Recover authoritative equation/state/update; do not invent |
| SAT reachability from M-311 dynamics | OPEN | No integrated formula-coupled transition theorem | Prove concrete transition progress and uniform bound |
| Polynomial UNSAT completeness | OPEN | No complete polynomial certificate generator | Supply sound, complete, polynomially bounded certificate route |
| Uniform polynomial bit complexity | OPEN | No concrete transition implementation/cost proof | Bound all arithmetic, precision, population, and certificate costs |
| P versus NP | NOT ESTABLISHED | No polynomial SAT/UNSAT theorem | Requires the open complexity-theoretic proof obligations |

## Current autonomous hardening branch

Pull request: https://github.com/pequalsnp7-ship-it/Ashlynn-/pull/1

The branch makes the polynomial progress certificate evidence-bearing and adds a theorem-root axiom audit source. CI for this branch must be checked before merging. The last successful main-branch build does not certify branch-only changes.

## Recovery and closure sequence

1. Recover the authoritative bidirectional SAT↔M-311 codec and population/SEB reachability proof source; preserve original definitions and dependencies.
2. Freeze one executable/formal transition joining assignment, Plücker state, IHO operator, spectral/eigenspace selection, Information-Lagrangian, SEB, and Newton Rotor.
3. Prove the executable implementation refines the formal transition.
4. Prove a formula-uniform Boolean progress theorem and polynomial iteration/bit-cost bounds, or identify a counterexample and repair the transition.
5. Prove SAT witness soundness and reachability separately from UNSAT certificate soundness and completeness.
6. Run the full pinned Lean build and theorem-root axiom audit on the exact commit.
7. Archive command logs, test outputs, commit hashes, and independent replay evidence.

## Completion criterion

PASS means the source is present, commands are reproducible, output is archived, and an independent verification path supports the claim. Missing source, tools, or evidence are blockers—not passes and not proof of failure.
