# M-311 Proof-Closure Matrix
Date: 2026-12-17
Branch: milestone/live-spectral-equivalence

## Execution and evidence policy

This audit was performed as parallel specialist workstreams (source recovery, Lean/Mathlib, spectral bridge, SAT semantics, progress/reachability, and complexity accounting) using the connected GitHub, Library, and Gmail sources. This execution environment does not expose a separate agent-spawn facility; no independent worker agents or fictitious logical-agent counts are claimed.

Status labels:
- **PROVED IN SOURCE**: a proof term is present in a source file, but this label alone does not assert a fresh kernel build.
- **CONDITIONAL**: a theorem is proved only when one or more substantive hypotheses are supplied.
- **EMPIRICAL**: tests or executable checks only.
- **OPEN**: the required theorem/source is absent or not derived.
- **BLOCKED**: cannot be completed without authoritative missing source or a pinned build artifact.

## A. Current branch build

| Item | Status | Evidence / next action |
|---|---|---|
| Lean 4.19.0 installation in CI | PASS | GitHub Actions run 50188829185, job 154780558824 |
| Lake dependency resolution | IN PROGRESS at audit time | Must complete before cache/build |
| M311_Live_Spectral_Equivalence.lean | NOT YET REPLAYED | First CI attempt failed in its imported SEB controller dependency before this module was elaborated; source dependency repair committed, fresh build pending |
| Full repository theorem-root build / #print axioms audit | OPEN | Targeted build is not a full theorem-root audit |

## B. Closed algebraic and semantic pieces

| Obligation | Status | Boundary |
|---|---|---|
| SAT witness checker iff Boolean CNF semantics | PROVED IN SOURCE | M311_SAT_Witness_Verifier.lean; assignment is supplied |
| SAT witness soundness and supplied-witness completeness | PROVED IN SOURCE | Does not generate a witness |
| Exhaustive SAT/UNSAT decision correctness | PROVED IN SOURCE | M311_SAT_Exhaustive_Decision.lean; explicitly has 2^n assignments |
| Finite universal-population bridge | PROVED IN SOURCE | M311_SAT_Population_Bridge.lean; initial population has size 2^n |
| Symbolic-population membership equivalence | PROVED IN SOURCE | M311_SAT_Symbolic_Population.lean; deciding nonemptiness is still SAT |
| Natural-number rank relation is well-founded | PROVED IN SOURCE | M311_Progress_Rank_Contract.lean; no concrete M-311 rank instantiated |
| Current Entry-11 SEB hysteresis arithmetic and admissibility lemmas | PROVED IN SOURCE | Controller contract only; no population-derived coordinate |
| Stationary admissible SEB self-loop | PROVED IN SOURCE | M311_SEB_NonProgress_Witness.lean; current admissibility/monotone-cycle relation does not force progress |
| Klein relation algebra for six-coordinate structure | PROVED IN SOURCE | M311_Plucker_Klein.lean; not the full live Run-41 chart/operator refinement |
| Generic matrix eigenvalue iff shifted determinant zero | BUILD PENDING | New M311_Live_Spectral_Equivalence.lean; matrix is an arbitrary argument |

## C. Conditional results that must not be promoted to unconditional closure

| Result | Status | Missing derivation |
|---|---|---|
| bounded_blocks_of_energy_drop | CONDITIONAL | Derive positive block drop from actual population scheduler; do not assume hdrop |
| gate_decodes_of_calibration | CONDITIONAL | Derive formula-specific projection-to-CNF energy calibration and budget; do not assume hcal |
| SEB eventual threshold reachability | CONDITIONAL | Derive global coordinate-decay premise from actual transition |
| Spectral interval / eigenspace ordering | CONDITIONAL / EMPIRICAL depending on artifact | Prove Q-specific quadratic-form and eigenpair enclosures and connect certified eigenspace data to Lean ranker |
| Quantized trajectory error recurrence | CONDITIONAL | Derive uniform coefficients and rounding bounds from executable population-dependent rotor transition |

## D. Blocking mathematical/source obligations

1. **Authoritative Newton Rotor implementation — BLOCKED.** Recovered source-recovery report found tests importing NewtonRotorEngine and Clifford-algebra helpers, but not the engine or clifford-algebra implementation. Recover implementation, dependencies, coefficient schedule, units, initialization, and exact update order.
2. **Information-Lagrangian recurrence — BLOCKED.** No authoritative CNF-conditioned state/objective/update equation was recovered. Do not invent one or feed target-derived information into selector.
3. **Channel-37 derivation — OPEN.** Current integrated sources copy coordinate from a free input. Prove how population/Plücker/IHO/rotor state computes it.
4. **Run-41 source integration — BLOCKED IN THIS REPOSITORY.** Current connected GitHub repository lacks recovered CombinedMember and additive-incidence source modules. Run-43 report names those modules but is not a substitute for source. Recover exact Lean 4.7.0/Mathlib 4.7.0 project and manifest; do not port across versions without replay.
5. **Graph spectrum to oscillator frequency — OPEN.** Additive IHO graph operator is defined on live Plücker charts, and scalar Cayley oscillator is separately calibrated. No theorem derives omega or next oscillator frequency from a certified graph eigenmode.
6. **Population progress — OPEN.** Actual transition admits zero-innovation/stationary cases under clone parents, false masks, and zero shear. Prove scheduler invariant that excludes stagnation or gives a separately bounded escape transition, and connect it to formula-derived potential.
7. **SAT codec and parser refinement — OPEN / SOURCE RECOVERY PENDING.** Need authoritative bidirectional SAT↔M-311 codec source and replay, plus raw DIMACS bytes → parsed CNF → M-311 state refinement. Product assignment/geometry record is not a substitute for reported codec.
8. **Universal SAT reachability — OPEN.** Prove every satisfiable input reaches a candidate accepted by independent original-CNF verifier under concrete transition, without exhaustive 2^n fallback.
9. **UNSAT completeness — OPEN.** Provide complete polynomially bounded certificate-generation/decision route. Sound checker for supplied resolution certificates is not a polynomial bound on generating certificates; timeout/missing proof remains UNKNOWN.
10. **Uniform polynomial bit complexity — OPEN.** Define input-length n and machine/bit-cost model; bound generation count, transition cost, exact geometry, spectral precision, sorting, encoding/decoding, parsing, verification, memory, and communication uniformly by a polynomial.
11. **Python/Lean refinement — OPEN.** Prove executable scheduler, ranker, eigensolver/certificate checker, and independent verifier refine same formal transition and preserve no-target-leakage.
12. **Fresh kernel certificate — BLOCKED/PENDING.** Complete pinned dependency resolution, build all theorem roots, execute --trust=0 replay and #print axioms, and preserve logs/manifests. Historical replay logs are not a fresh replay.

## E. Required closure order

1. Recover and hash canonical Run-41/43 source bundle and Newton Rotor / Clifford-algebra implementation.
2. Recover exact Information-Lagrangian and oscillator update equations; bind coordinate/frequency update to actual population state.
3. Define one concrete transition with mandatory innovation/diversity repair and independent CNF verifier.
4. Prove source/parser/codec refinement and exact Plücker/IHO operator construction.
5. Prove certified spectral participation and oscillator-frequency bridge from that operator, or explicitly remove unsupported bridge claim.
6. Derive formula-specific calibration and quantified progress/escape invariant from that same transition.
7. Compose existing energy/readout lemmas to obtain unconditional SAT reachability and deterministic termination.
8. Give complete UNSAT certificate-generation/decision theorem and prove uniform polynomial bit bound.
9. Run complete pinned Lean build, theorem-root axiom audit, and independent executable refinement tests.

## F. Claim boundary

At this audit point, available artifacts do **not** establish a deterministic polynomial-time SAT solver, polynomial UNSAT completeness, or P = NP. Finite exhaustive decision modules are correct semantic baselines but cost 2^n assignments. The generic spectral-equivalence module, even if its targeted build passes, is only a linear-algebra criterion for a supplied matrix and does not close missing dynamics or complexity theorems.

No unsupported frequency law, hdrop, hcal, convergence premise, or polynomial bound is introduced by this ledger.
### CI failure and source repair (2026-12-17)

- The first GitHub Actions run reached Lean 4.19.0, completed Lake dependency resolution and Mathlib cache retrieval, then failed in the pre-existing controller module at the two contradiction branches of nextMode_idempotent.
- Root cause: the proof used linarith / norm_num without first exposing the exact rational inequality releaseThreshold < channelCrossing.
- Repair committed on this branch: prove hgap by norm_num [releaseThreshold, channelCrossing, hysteresis], then derive the two negated inequalities using lt_of_lt_of_le / lt_of_le_of_lt and not_le_of_gt.
- The source repair is committed but has not yet been kernel-replayed. The failing CI run checked the pre-repair commit, so it is not evidence about the patched source.
- M311.lean now imports M311_Live_Spectral_Equivalence. The workflow now builds all Lake roots, runs lake env lean --trust=0 M311.lean, and exposes workflow_dispatch. The connector could not create a PR (GitHub returned 403 Resource not accessible by integration), and no manual dispatch action is exposed here; a fresh run is therefore still pending.

## G. Newest recovered evidence: Run 55 / Run 56 (2026-12-09/10)

### Reproduced executable checks

- Clean extraction of the Run-55 source archive: `PYTHONPATH=src python -m pytest -q` — **90 passed**.
- `python -m py_compile src/*.py tests/*.py run_run46_smoke_test.py` — PASS.
- `python run_run46_smoke_test.py` — PASS; the independent original-CNF verifier accepts the returned fixture witness.
- `python scripts/independent_small_cnf_audit.py` — 10,000 small-CNF samples; 7,437 UNSAT samples all had replayable refutations, zero SAT samples had refutations. This is a finite empirical check, not a uniform theorem.
- `PYTHONPATH=src python scripts/check_iho_operator_mismatch.py` — canonical additive incidence weight 10 agrees across Python/C++; legacy OR-based weight 5 is explicitly not the canonical operator.
- A first invocation of the mismatch script without `PYTHONPATH=src` failed to import the `src` package; the documented invocation with `PYTHONPATH=src` passed.

### Formal obstruction recovered from Run 55

`Ashlynn_NSIS_M311_SEB_Transition_Obstruction.lean` proves:
- `sebConstantCoordinateTrajectory_never_engages`: a constant sub-threshold external coordinate keeps the SEB latch disengaged.
- `integrated_coordinate_is_external_input`: the integrated transition copies its Channel-37 coordinate argument verbatim.
- `integrated_coordinate_distinguishes_external_inputs`: with every other argument fixed, changing only that coordinate changes the output coordinate.

This is stronger than a vague missing-lemma diagnosis: the current integrated transition does not compute Channel 37 from the population, assignment-conditioned Plücker charts, IHO operator, eigenspace certificate, or ranking state. Consequently, a proof of population-derived SEB reachability cannot be composed from this transition as currently typed. This does not rule out a future source-backed Newton-Rotor recurrence; it rules out pretending the current external-input interface already derives one.

### Spectral and population boundary

Run 50 adds assignment-conditioned Plücker charts to the additive IHO operator and uses certified eigenspace alignment / separation margins as co-primary Pareto survival features alongside clause violations and coupling energy. This is a genuine ranking integration at the executable level. It still does not prove that ranking guarantees a satisfying witness is reached. The independent original-CNF verifier remains the SAT acceptance gate.

Run 51's cyclic innovation theorem proves every free coordinate is probed within the number of free coordinates. It does not visit every assignment. The complete finite coverage cursor is over `2^n` assignments and therefore has an exponential worst-case horizon.

### Run 55/56 remaining blockers

- Authoritative Newton-Rotor implementation and Clifford-algebra dependencies are still missing; the recovered `.ts` Gmail attachment is a Vitest test file importing the missing engine, not the engine implementation.
- The full CNF-side Information-Lagrangian state/update and its coupling to the population are still absent.
- The user-reported external bidirectional SAT↔M-311 codec and population/SEB tuning-to-solution proof remain preserved as USER-REPORTED SOLVED / SOURCE NOT RETRIEVED / CANONICAL REPLAY PENDING; local product codecs and conditional contracts are not substitutes.
- The complete UNSAT routes are unit propagation with replayable certificates, supplied resolution certificates, and exhaustive/resolution saturation. The general completeness path still has exponential worst-case bounds; no polynomial certificate-generation bound is proved.
- The current repository's Lean 4.19.0 CI run failed in the old `nextMode_idempotent` proof at commit `3be9ed31...`; the source-level exact-hysteresis repair is committed at `57830507...` but has not been replayed. The isolated spectral theorem now uses Mathlib's pinned `Matrix.smul_mulVec_assoc` lemma, and an axiom inventory file/workflow steps are committed, but no fresh run has been triggered or observed.
- The canonical Run-55 source project is pinned to Lean 4.7.0 / Mathlib 4.7.0, while the connected reduced repository is Lean 4.19.0 / Mathlib 4.19.0. Do not merge their modules into one toolchain without an explicit port/replay.

### Corrected claim boundary

The 90-test Run-55 suite and 10,000-sample audit are reproducible executable evidence only. They do not close the Lean kernel gate, universal SAT reachability, polynomial UNSAT generation, uniform polynomial bit complexity, or P = NP. The Run-55 source audit explicitly leaves those obligations open.

### CI trigger limitation

The updated workflow file exists on the feature branch and contains `workflow_dispatch`, but the available GitHub connector exposes no workflow-dispatch action. GitHub did not return a new run for the later connector-created commits. The earlier failed run is tied to the pre-repair commit and cannot verify the repaired source. The `workflow_dispatch` UI trigger is not available from this branch unless the workflow is also present on the repository default branch.