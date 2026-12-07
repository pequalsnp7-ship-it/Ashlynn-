# Kernel Closure Audit — M-311

**Audit performed:** 2026-12-07  
**Branch reviewed:** `m311-proof-closure-audit-2026-12-07`  
**Purpose:** Precisely state what the accessible Lean sources establish and what remains open. This is an evidence audit, not certification.

## Bottom line

**Framework closure is NOT achieved.** The currently available Lean modules contain useful kernel-checkable definitions and local theorems, but they do not constitute a complete, source-recovered NSIS/M-311 solver, SAT completeness result for a practical algorithm, UNSAT certificate system, termination proof, or polynomial-time proof.

The branch is not sufficient to claim P=NP, a cryptographic break/mining advantage, clinical efficacy, or hypersonic capability.

## Evidence examined

- `AUDIT_STATUS.md`
- `M311_PROOF_OBLIGATION_LEDGER.md`
- `lakefile.lean`, `lean-toolchain`, `M311.lean`
- `M311_Egan_Minkowski_Foundation.lean`
- `M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean`
- `M311_Bitcoin_Entry11_NSIS_Bridge.lean`
- `M311_Plucker_Klein.lean`
- `M311_SAT_Witness_Verifier.lean`
- `M311_SAT_Exhaustive_Decision.lean`
- `M311_SAT_Population_Bridge.lean`
- `M311_SAT_Symbolic_Population.lean`
- `M311_SEB_NonProgress_Witness.lean`
- `M311_Progress_Rank_Contract.lean`

## Theorem/evidence inventory

| Area | What the code supports | Closure status |
|---|---|---|
| SAT witness checker | Boolean CNF evaluation; checker soundness/completeness for a supplied assignment | Local semantics only; not a solver |
| Exhaustive SAT decision | Correct finite existential decision specification over all assignments | Exact but exponential reference construction; no polynomial bound |
| Finset population bridge | Survivors equal accepted assignments; nonempty iff SAT | Universe is all (2^n) assignments; not efficient |
| Symbolic population | Membership predicate is exactly verifier acceptance | Emptiness/nonemptiness still encodes SAT; not an algorithmic shortcut |
| SEB controller | Rational thresholds, mode switch/hysteresis, admissibility and monotone cycle | Transition permits stationary self-loop; no forced progress or reachability |
| Progress-rank contract | If a concrete rank strictly decreases, relation is well-founded; conditional chain bound | Abstract contract only; no rank instantiated for actual NSIS transitions |
| Plücker/Klein | Six integer coordinates, Klein predicate, scaling-preservation theorem | No Boolean/protein/input encoder or decoder correspondence |
| Minkowski | Standard quadratic form and abstract isometry contract | Project-specific Egan equation remains absent; no concrete rotor proof |
| Spectral layer | Spectral data structure exists | No operator/eigenproblem tied to population transitions or verified stability/resonance |
| Bitcoin | Controller candidate predicate separately requires hash target predicate | SHA-256d, serialization, block construction and consensus correspondence not implemented/proved here |
| Cryptographic implications | None established by these formal modules | No cryptanalytic evidence or advantage proof |
| Health/biomedical | No clinical model validation in Lean sources | Requires external datasets, validation, oversight |
| Mach-20/logistics | No validated physical or operational model in Lean sources | Requires vetted domain models and expert review |

## Important mathematical distinctions

1. `witness_checker_complete` means a satisfying assignment supplied to the checker is accepted. It does not mean the checker discovers one.
2. `exhaustiveDecision_correct` is an exact finite decision specification; the assignment space has cardinality (2^n). It is not a polynomial-time algorithm.
3. `symbolicPopulation_nonempty_iff` is a semantic equivalence. Determining nonemptiness remains the SAT decision problem.
4. SEB cycle monotonicity is weak ((a.cycle \le b.cycle)); the current contract admits a self-loop. No universal termination or SAT reachability follows.
5. `PolynomialProgressCertificate` is a structure of required premises/contracts, not a certificate instantiated for the actual algorithm. Its polynomial propositions are not proven by the generic rank lemma.
6. The Klein scaling proof establishes preservation of the stated quadratic relation under scaling, not an application-specific geometric encoding.

## Source recovery / provenance

The repository's own `AUDIT_STATUS.md` records canonical-source recovery as BLOCKED and says its observed snapshot contained only a README. The branch currently exposes formal modules and a Lake configuration, but these files are not evidence that the historical canonical Python/Lean source, original equations, complete dynamics, or provenance were recovered. Reconcile commit/tree history and archive the authoritative upstream source bundle before declaring source recovery complete.

The original Egan Value equation, actual IHO dynamics, population update/selection rules, spectral operator, Boolean-to-Plücker map, and protein/mining bridges remain explicit source-dependent obligations.

## Kernel audit still required

A clean build of the exact reviewed commit must be run and retained. Then audit theorem roots and dependencies with `#print axioms` (or an automated equivalent), scan all project files for `sorry`, `admit`, custom axioms, and unsafe declarations, and publish the output. A successful Lake build alone does not establish absence of unapproved assumptions or prove statements not included in the aggregate build.

## Closure checklist

- [ ] Authoritative canonical source bundle and commit provenance recovered
- [ ] Exact historical definitions/equations reconciled (no invented substitutions)
- [ ] Exact commit clean-build replay with logs/artifacts
- [ ] Full project `sorry`/`admit`/axiom/unsafe scan and theorem-root axiom audit
- [ ] Concrete Boolean encoding and total decoder, with proved correspondence
- [ ] Concrete SEB/population transition semantics linked to candidate states
- [ ] No-target-leakage property formalized and checked
- [ ] Reachability/coverage theorem proved for the actual dynamics (or claim narrowed)
- [ ] Termination proof for all relevant inputs, handling self-loops/stagnation
- [ ] UNSAT proof/certificate path independently checkable
- [ ] Uniform worst-case runtime and bit-complexity bound proved (if polynomial claim retained)
- [ ] Cryptographic, biomedical, and aerospace/logistics experiments run on approved benchmarks with reproducible data and independent review

## Verdict

**Kernel-backed local mathematics: partial. Full framework closure: open.**  
The honest next step is canonical-source recovery and a reproducible theorem-root audit—not relabeling existing contracts or finite exhaustive semantics as a completed M-311 proof.
