# M-311 proof-obligation ledger

This ledger separates source artifacts, Lean elaboration, kernel checking, empirical evidence, and source-dependent obligations. No theorem is promoted beyond the exact claim proved by its Lean statement.

## Evidence policy

An obligation is marked **kernel-checked** only when a successful CI run on the exact commit builds the relevant module. A definition, theorem statement, static scan, test, or uploaded file is not proof evidence by itself. CI results apply only to the commit and workflow that produced them.

## Latest verified kernel run

- **Workflow:** M-311 Lean 4 Kernel Verification
- **Run number / run ID:** #1297 / 51762220080
- **Result:** completed successfully, 2026-12-25
- **Branch:** `research/mathematical-frontier-bridges`
- **Commit:** `822ad1e5131e2e8bb45aa9cbcda8b2e559d99e56`
- **Toolchain:** Lean 4.19.0
- **Successful steps:** four Python multivector regression tests; Lean toolchain installation; Mathlib dependency resolution; Mathlib cache retrieval; `lake build`; `lake build M311`; direct elaboration of `M311.lean`; execution of `M311_Axiom_Audit.lean`.
- **Modules confirmed built in the run:** `M311_Egan_Minkowski_Foundation`, `M311_Bitcoin_Entry11_Frequency_IHO_SEB`, `M311_Bitcoin_Entry11_NSIS_Bridge`, `M311_Plucker_Klein`, `M311_SAT_Witness_Verifier`, `M311_SAT_Exhaustive_Decision`, `M311_SAT_Population_Bridge`, `M311_SAT_Symbolic_Population`, `M311_SEB_NonProgress_Witness`, `M311_Progress_Rank_Contract`, aggregate `M311`, and the exported theorem axiom audit.
- **Axiom audit output:** witness-checker, exhaustive/population decisions, and SEB counterexample theorems use Lean's reported standard axioms `propext`, `Classical.choice`, and `Quot.sound`; symbolic-population specification and rank lemmas reported no axioms.
- **Reproduction link:** https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/51762220080

This is a real successful kernel build of the listed modules on this branch. It is not a proof of a polynomial-time SAT/UNSAT algorithm, P = NP, global M-311 reachability, Bitcoin SHA-256d correctness, or a mining advantage. The default `main` branch was at a different commit when this run was observed; do not describe this branch's CI result as a main-branch merge.

## Kernel-checked claims and their exact scope

| Obligation / artifact | Verified claim | Boundary |
|---|---|---|
| Boolean semantics / `M311_SAT_Witness_Verifier.lean` | The supplied assignment is accepted iff it satisfies the CNF semantics. | Verifies a supplied witness; does not find one. |
| Exhaustive SAT / `M311_SAT_Exhaustive_Decision.lean` | Finite exhaustive decision is correct for SAT and UNSAT; assignment space has size (2^n). | Explicitly exponential reference procedure, not the M-311 solver. |
| Finite population / `M311_SAT_Population_Bridge.lean` | Filtering all assignments by the verifier is semantically equivalent to SAT; cardinality is (2^n). | Exhaustive population; no efficient initialization or runtime bound. |
| Symbolic population / `M311_SAT_Symbolic_Population.lean` | Predicate representation preserves exactly the satisfying assignments. | Emptiness is SAT itself; this representation is not a decision algorithm or polynomial solver. |
| Rank contract / `M311_Progress_Rank_Contract.lean` | A strictly decreasing natural-valued rank is well-founded and excludes self-loops; descending-chain arithmetic is proved. | Does not prove the actual M-311 transition system strictly decreases or has a polynomial initial rank/step cost. |
| SEB obstruction / `M311_SEB_NonProgress_Witness.lean` | The current SEB relation admits an admissible stationary self-loop; no natural-valued rank can strictly decrease on every transition in that relation. | This blocks a termination/reachability inference from the current relation. It does not refute a stronger, source-backed transition system. |
| Frequency/IHO/SEB / `M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean` | Exact rational controller constants, band constraints, threshold and admissibility lemmas compile. | Controller contract only; no physical resonance or SHA-256d probability effect established. |
| Minkowski / `M311_Egan_Minkowski_Foundation.lean` | Rational Minkowski quadratic form and isometry-preservation contract compile. | Project-specific Egan Value equation remains unavailable and is not invented. |
| NSIS bridge / `M311_Bitcoin_Entry11_NSIS_Bridge.lean` | Minkowski-stage preservation and lifted controller invariants compile. | Spectral state is data; no proven spectral coupling to population transitions. |
| Plücker/Klein / `M311_Plucker_Klein.lean` | Six integer coordinates, Klein relation, scaling preservation, and sample points compile. | No Boolean-to-Plücker encoder/decoder or protein-input bridge is established. |

## Open obligations — not closed by run #1297

1. **Original Egan Value:** retrieve the original equation, units, domain, and assumptions from source notes; then formalize and prove the intended properties.
2. **Actual IHO dynamics:** obtain oscillator equations, units, coupling, boundary conditions, and observables; prove the claimed dynamical behavior rather than treating a frequency band as a resonance proof.
3. **Population evolution:** formalize the actual encoded state and transition operators, selection/recombination/mutation/dithering/resampling rules, diversity and elite-retention invariants, and a complete correctness argument.
4. **Global SAT reachability:** resolve the stationary-state obstruction with a source-backed stronger transition law or a proved global invariant; prove SAT witness reachability and UNSAT certification without assuming a satisfying witness or falling back to exhaustive assignment enumeration.
5. **Spectral coupling:** define the actual operator and its domain; prove spectral properties and show how eigen/eigenspace participation changes admissible population transitions and contributes to a valid progress/correctness theorem.
6. **Boolean-to-Plücker bridge:** define total encoding and decoding, prove round-trip or a precisely stated weaker correctness theorem, and prove that encoded clauses correspond to the intended geometric constraints.
7. **Protein bridge:** connect real input coordinates/distances to Plücker coordinates; prove projection/cutoff preconditions and the application-specific invariants.
8. **SHA-256d and Bitcoin header:** implement exact SHA-256 compression and double-hash semantics in Lean; prove 80-byte header serialization, byte/word endianness, compact-target decoding, and consensus target comparison.
9. **Bitcoin block construction:** prove transaction serialization, coinbase/BIP34, witness commitment, Merkle root, header construction, and block validity before any claim about a valid submitted block.
10. **Polynomial-time / P versus NP:** provide a uniform algorithm for arbitrary input length, soundness and completeness for SAT and UNSAT, a worst-case polynomial bit-complexity bound, and a valid complexity-theoretic argument. No such theorem is present in the verified modules above.
11. **Mining advantage:** run reproducible equal-hash-budget experiments against unbiased baselines, publish raw telemetry and acceptance/rejection outcomes, and report statistical analysis. Controller contracts alone do not establish a mining advantage.
12. **Integration and release:** once the source-dependent obligations are supplied and proved, rerun the full pinned Lean build and theorem-root axiom audit on the intended release branch/commit; keep the CI run, commit, artifact, and claim scope linked.

## Work discipline

- Begin each SAT/CNF task with exact Boolean encoding and preserve Boolean semantics; only then formalize the M-311 state and its geometric trajectory.
- M-311 is not to be replaced by brute force, a generic optimizer, gradient descent, or an exponential fallback.
- Any 100-lane/agent organization is optional proof-work methodology only; it is not a theorem assumption or mathematical premise.
- Keep SAT witness verification independent of candidate generation. Do not assume a satisfying witness when proving UNSAT.
- Distinguish `kernel-checked`, `source-backed but pending`, `attempted`, `blocked`, and `unverified`. Never infer proof completion from CI success outside the exact modules and claims listed above.
- Historical run references remain historical. Run #1297 is the latest verified run recorded by this ledger; update it only with newer exact-commit evidence.
