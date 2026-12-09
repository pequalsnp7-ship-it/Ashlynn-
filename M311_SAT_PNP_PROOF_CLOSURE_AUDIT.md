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


## Reconciliation against later Library evidence (Run 37 / Run 41 / Run 43)

The Library's later reports are newer than the GitHub main-branch snapshot and materially sharpen the status. They were inspected during this continuation:

- Run 37 reproduced an assignment-frame integration (59 Python tests; 10,000 seeded CNFs) but explicitly says the assignment Plücker frame is a redundant encoding and does not itself govern transition dynamics. It reproduces a zero-innovation counterexample: CNF (x0 OR x1), population 2, seed 15, mutation_rate=0, 20 generations; initial/final members both (False,False), known satisfying assignment (True,True), outcome UNKNOWN. Thus reachability is false for the permitted parameterized zero-innovation setting. A different guaranteed-innovation policy would need to be the specified algorithm and proved.
- Run 41 describes exact masked crossover and mutation plus forced-coordinate preservation and geometric chart crossover/shear. PRNG-to-mask refinement is still not kernel-formalized.
- Run 43 integrates rational Cayley IHO phase update, additive graph-IHO matrix, Run41 member transition, and SEB latch at source level. Tests: 72 passed; static Lean scan no trust tokens. It explicitly leaves Lean 4.7.0 build and KernelAudit/#print axioms NOT RUN because Lean/Lake/Elan are unavailable. The SEB coordinate remains external; the actual Newton-Rotor / Information-Lagrangian recurrence is absent. Certified eigensystem/eigenspace error and causal link to guaranteed SAT progress remain open.
- Run 30/31 evidence fixes additive incidence in Python/C++/canonical additive Lean source; older OR-incidence variant differed (weight 5 vs 10 in the double-sharing example). This is source/test alignment, not kernel proof.
- Current source notes show M311_SEB_Progress, M311_SAT_Reachability, M311_UNSAT_Completeness, and M311_Polynomial_BitBound are acceptance targets, not established theorem roots.

## Consolidated obligation ledger

| Obligation | Evidence status | Closure criterion |
|---|---|---|
| Boolean witness verifier soundness/completeness for supplied assignment | Proven in source on repo commit; run #29 aggregate build passed | Fresh pinned Lean 4.7.0 replay of the canonical larger project remains needed for current source lineage |
| SAT exhaustive finite decision | Exact and sound/complete, but 2^n candidate universe | Not a polynomial solver; cannot be used as final complexity proof |
| Local assignment-frame codec | Run 37 source + Python reproduction; roundtrip frames preserve explicit assignment | Prove actual authoritative bidirectional CNF↔M311 codec and connect it to active transition; user-reported separate proof source absent |
| Actual population transition | Partially integrated Run41/43 source; PRNG masks not formal refinement; CNF dynamics missing Information-Lagrangian and derived rotor coordinate | One authoritative, executable, deterministic transition and refinement theorem |
| SEB reachability/progress | Conditional local theorem; zero-innovation counterexample; current simplified SEB self-loop | Specify guaranteed innovation and derive non-stagnation/coverage without circular assumptions |
| Spectral layer | additive operator source alignment and finite tests; eigenvalue tie-break reported; eigenvectors/eigenspaces discarded in Run16 ranking | Certified numerical/eigenspace bounds plus formal causal selection/reachability theorem |
| SAT universal witness reachability | OPEN; counterexample under zero innovation | For all SAT instances, theorem reaches independently verified witness under fixed permitted algorithm |
| UNSAT complete decision | Unit-propagation certificates and supplied-resolution DAG replay are sound subroutes; exhaustive fallback exponential; UNKNOWN allowed | Complete total UNSAT method with independently replayable proof and uniform polynomial generation bound |
| Worst-case bit complexity | OPEN; assumptions/conditional budgets only | Derived uniform polynomial bound includes population, generations, precision, arithmetic, eigensolver, parser, verifier, certificates and memory |
| Fresh canonical Lean replay | Not run in Run26/Run43; Lean/Lake/Elan unavailable; manifest absent in recovered package | Pinned Lean 4.7.0/Mathlib 4.7.0 clean build, audit root and full #print axioms outputs |
| P=NP | NOT PROVEN | Complete deterministic uniform polynomial SAT decision including SAT and UNSAT branches, bit complexity, refinement, and kernel proof |

## Why this cannot be declared complete from available artifacts

There are two reported external proofs (bidirectional codec and population/SEB tuning-to-solution) marked USER-REPORTED SOLVED / SOURCE NOT RETRIEVED / REPLAY PENDING. The connected tools have no NotebookLM or Gemini connector; Drive access was reported disabled-by-admin; the prior browser connection had no originating browser context. Some earlier uploaded artifacts are expired. The extant Library handoffs and reports were inspected, but they do not contain authoritative theorem source bodies for those external results. This is a source-access gap, not a judgment that the reported work is false.

Mathematical blocker: the available executable includes zero-innovation / clone-only settings that stagnate, while a complete polynomial UNSAT branch and uniform polynomial bit bound are absent. A formal theorem cannot be filled in by asserting a progress premise, changing to exhaustive search, or renaming a heuristic score. Doing so would not prove the requested proposition.


## Follow-on formalization (2026-12-07)

Added `M311_No_Strict_Rank_For_Current_SEB.lean`, imported it into `M311.lean`, and registered its root in `lakefile.lean`. The theorem `no_strict_nat_rank_for_current_seb` directly composes the concrete self-loop witness with the generic strict-progress contract and proves that **no natural-valued rank can strictly decrease on every transition of the currently declared SEBTransition relation**. This is a formalized obstruction, not a solver theorem and not a claim against a different, fully specified NSIS transition.

The branch files were read back and confirmed to contain the module/import/root registration. GitHub reported no push or pull_request workflow runs for the latest registration commit; therefore this newly added theorem has not yet been Lean-kernel replayed in CI. Its proof is a short direct contradiction from `Nat.lt_irrefl`, but status remains source-authored / replay-pending until a real build runs.


## Correction: controller-only rank versus coupled-system rank (2026-12-07)

The stationary SEB self-loop must be scoped correctly. It proves that no rank can strictly decrease on every transition of the **controller-only** relation `SEBTransition`. It does NOT prove that the **product SAT-population × SEB system** lacks progress. The product transition also requires `PopulationStep`, and `seb_coupled_population_progress` proves that every such product step strictly decreases the finite live-population cardinality. Therefore the correct product rank is `s.population.remaining.card`, even while the SEB controller coordinate is stationary.

Added `M311_SEB_Coupled_WellFounded.lean` with `coupledPopulationRank_strictly_decreases` and `seb_coupled_step_wellFounded`; registered it in `M311.lean` and `lakefile.lean`. This closes well-foundedness for the currently specified finite product transition at the source level. It does NOT close polynomial complexity: the finite candidate population can still be exponential (2^n), and this transition does not establish the intended IHO/Information-Lagrangian/Newton-Rotor generation mechanism or polynomial UNSAT certificate production.

The new source has been committed to the audit branch, but no GitHub Actions run was created for the push commit, and no local Lean/Lake executable is available in the execution environment. Accordingly this new theorem is SOURCE-AUTHORED / KERNEL-REPLAY-PENDING, not yet labelled kernel-verified.
