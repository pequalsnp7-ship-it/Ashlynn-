# Post-certification audit — Run 673

**Status:** OPEN / BLOCKED on missing source-backed population dynamics  
**Authoritative frozen baseline commit:** `e630c724b81bf5460f8a2553a6110eb1138cfd10`  
**Lean toolchain:** `leanprover/lean4:v4.19.0`  
**Working branch:** `post-cert/run673-progress-audit`

## Hard baseline and source guard

Run 673 is the sole active and authoritative baseline. Its source revision and mathematics are frozen. All development is isolated on this branch and must be compared against the exact commit above.

Run 578 is historical only. Run 43 is excluded from the active project baseline and from all Run 673 source selection, agent orchestration, tests, and proof claims.

**Do not invoke, copy, or adapt `proof-agent/run43_team.py`, `test_run43_team.py`, Run 43 phase modules, or the legacy Run 43 workflow as a Run 673 agent team.** The legacy workflow has now been guarded so its job runs only on its two explicitly named historical Run 43 branches. A manual dispatch from a Run 673/post-certification branch will be skipped.

The previous audit's mention of the legacy workflow was explanatory only; it was not a valid Run 673 execution path. No Run 43 agent run is credited to this work.

## Exact Run 673 source reviewed

All files below were fetched at commit `e630c724b81bf5460f8a2553a6110eb1138cfd10`, not from a moving default branch:

- `M311_SEB_NonProgress_Witness.lean` — blob `4bd0b7029787d0f46de24471bbd790bf29909564`
- `M311_Progress_Rank_Contract.lean` — blob `0a7232e5bfa48f8a31d736d26ab7a5ec6cf147aa`
- `M311_SAT_Population_Bridge.lean` — blob `82f3db5b6a476aefa2f516fbd491304f74376c0b`
- `M311_SAT_Symbolic_Population.lean` — blob `a51eaed65c70e50d64b3718152716b9ab8c384d5`
- `M311_SAT_Exhaustive_Decision.lean` — blob `65455c50bbc75d0a40bfe27d1e90122adaeb3905`

## Findings from the frozen Run 673 source

### 1. Transition semantics

The current `SEBTransition a b` requires nondecreasing cycle, next-state frequency admissibility, next-mode consistency with the hysteresis controller, and IHO-band admissibility. It does not require strict cycle increase or strict decrease of another well-founded rank.

The checked stationary-state witness proves that this relation admits a self-loop. Therefore this relation alone does not establish termination, SAT reachability, or polynomial runtime.

**Next proof obligation:** identify the intended source-backed population/rotor update and derive a progress invariant from it. Do not patch by adding an unexplained strict-progress assumption.

### 2. Population dynamics

The finite population bridge starts from `Finset.univ`, with exactly `2^n` assignments. The symbolic population is a predicate equal to the witness-checker relation; deciding nonemptiness remains equivalent to SAT.

The audited Run 673 SAT modules do not expose an actual population-update operator, candidate-generation recurrence, or source-backed rank-drop lemma. The rank contract therefore cannot yet be instantiated from an actual algorithm transition.

**Next proof obligation:** locate all Run 673 source definitions for population state, update, resampling/retention, and candidate emission before designing any delta. Prove rank decrease from those actual definitions; preserve candidate generation and independent Boolean verification as separate stages.

### 3. Complexity accounting

The progress contract proves that a strictly decreasing natural-valued rank cannot continue indefinitely and bounds a descending list by its initial rank plus one. It does not provide a polynomial initial-rank bound, polynomial update bit-cost, polynomial total runtime, or a uniform polynomial UNSAT route.

### 4. SAT interface

The independent witness checker is sound and complete for a supplied assignment. The exhaustive decision construction is semantically correct but explicitly exponential. The symbolic population is an exact representation, not an efficient emptiness decision procedure.

### 5. Kernel/provenance

Run 673's recorded CI evidence is a successful Lean 4.19.0 build/elaboration/kernel-checking run for its recorded source revision. No new clean build has yet been run on this post-certification branch. A raw token scan is not a theorem-root axiom audit.

## Correct next execution plan

1. Inventory the complete Run 673 tree at the frozen commit and identify the real population/rotor update definitions and all imported modules.
2. Build a Run 673-only agent/test workflow from that inventory; do not reuse Run 43 scripts or phase modules.
3. Assign independent reviews to transition semantics, population recurrence/rank, polynomial bit complexity, SAT/UNSAT correctness, and Lean trust/provenance.
4. Each lane must cite exact Run 673 paths, commit SHA, definitions, theorem statements, and reproducible results.
5. Run pinned Lean build and theorem-root `#print axioms` / `--trust=0` audit after source changes.
6. Compare every proposed delta against frozen Run 673. No integration without explicit approval.

## Agent execution status

No Run 673 agent-team workflow has been launched or completed in this session. The available GitHub operations used here support source retrieval and branch/file changes, but do not expose workflow dispatch. Do not describe the earlier Run 43 workflow as a Run 673 team execution.

## Acceptance gate

A proposed result may be promoted only after:
1. exact source-backed transition/update definitions are identified;
2. progress and reachability are derived, not assumed;
3. polynomial input-size and bit-operation bounds are proved;
4. SAT and UNSAT correctness are established for one uniform algorithm;
5. pinned Lean build and theorem-root axiom audit pass;
6. independent review reproduces the evidence.

**No P=NP or polynomial-time 3-SAT claim is certified by this audit.**
