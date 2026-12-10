# M-311 proof acceleration plan: parallel proof work, not candidate simulation

## Objective
Accelerate the formal proof and falsification workload. The 1,000 physical-worker limit is a deployment ceiling, not a claim that 1,000 workers are currently running. The 77-trillion logical slots are deterministic task identifiers, not OS processes.

## Work decomposition

| Workstream | Parallel tasks | Required exit evidence |
|---|---|---|
| A. Boolean/CNF foundation | CNF semantics, literal encoding, assignment round trips, SAT and UNSAT contracts | Encoder/decoder theorems; soundness and completeness against the same CNF |
| B. Plücker bridge | Boolean-to-coordinate maps, Klein relation, injectivity/losslessness limits, clause geometry | Explicit map; proved round trips where claimed; no implication from Klein alone to SAT |
| C. IHO/frequency | Fixed-point arithmetic, frequency units, IHO band, Channel 37 transitions | Exact rational/integer equivalence, boundary and hysteresis regression theorems |
| D. SEB dynamics | Transition semantics, invariants, stationary states, progress counterexamples | A concrete transition; no hidden progress premise; prove or refute global progress |
| E. Spectral/eigenvalue layer | Define operator, spectrum, eigenspaces, spectral constraints, stability | Actual operator and proved relationship to Boolean state and transition |
| F. Population dynamics | Mutation/recombination/resampling/diversity/selection and target-blindness | Fully specified transition; soundness, completeness, diversity and termination obligations |
| G. Rank/complexity | Well-founded rank, initial bound, per-step decrease, bit-cost | Explicit polynomial in input length; no circular or oracle premises |
| H. SHA-256d | Word arithmetic, padding, schedule, compression, endian conversion | FIPS vectors, Bitcoin header vectors, refinement theorem or independent reference comparison |
| I. Bitcoin consensus | Header serialization, compact target decoding, uint256 comparison, block validity | Exact wire/refinement tests against independent Bitcoin Core vectors |
| J. Lean audit | Build every module, inspect all axioms, sorry, unsafe/native trust boundaries | Successful pinned-toolchain build and archived full axiom output |
| K. Adversarial review | Counterexamples, malformed CNFs, boundary cases, target leakage, aliasing | Reproducible red-team report; every failure becomes a regression test |
| L. Independent replication | Rebuild from clean checkout, rerun vectors and benchmarks | Reproducible commands, logs, commit SHA, machine/toolchain details |

## Dependency order
1. Freeze Boolean state, CNF semantics, and header bit order.
2. Prove encoding/decoding contracts. Plücker coordinates are a projection unless injectivity is actually proved; never infer arbitrary SAT information from six coordinates.
3. Prove IHO/frequency integer encoding and exact SEB boundary behavior.
4. Define the actual coupled population transition, including how spectral/IHO/SEB values affect ranking. A carried-along invariant is not a causal coupling proof.
5. Prove independent Boolean verification and SAT/UNSAT completeness.
6. Prove a concrete global progress theorem or retain a counterexample. The existing stationary SEB witness is a mandatory negative control.
7. Establish a rank bound and per-transition bit complexity in the original input length.
8. Verify SHA-256d and full Bitcoin consensus refinement separately.
9. Integrate all modules, run the pinned Lean kernel build, inspect every axiom dependency, then independently reproduce.

## Parallel execution protocol
- Assign stable IDs A-001 through L-xxx; each task names its exact input commit and interface.
- Split proof obligations by theorem/module boundaries to avoid concurrent edits to the same file.
- Run independent branches/worktrees and merge only after review.
- Every worker reports: theorem proved / counterexample found / blocked; source commit; dependencies; assumptions; test command and output.
- Deduplicate by theorem statement and normalized source hash.
- Red-team workers receive the claim but not the proposed proof strategy when practical.
- A proof counts only after clean integration and kernel checking. Search logs, benchmark scores, native execution, or a claimed agent count are not proof certificates.

## Resource honesty
This repository currently defines logical task/candidate spaces and a CI workflow. It does not by itself provision 1,000 concurrent Lean workers. To use the maximum physical scale, an external runner fleet or user-connected compute must be configured. Until then, parallel tool calls and GitHub CI are the only demonstrated execution resources in this session.

## Current known blockers
- The unified Boolean/Plücker/IHO/SEB module has not yet been shown to pass a full pinned Lean build.
- The six-coordinate Boolean projection is not lossless for arbitrary assignment lengths.
- The existing Plücker-coupled population carries its Plücker payload unchanged; that is invariant transport, not a proved geometry-driven selection mechanism.
- The SEB relation has a stationary self-loop witness. The integer tick's cycle increment is progress of a controller counter, not proof that SAT candidates approach a solution.
- The spectral operator and its coupling to candidate ranking need a concrete definition and theorems.
- Polynomial SAT decision, UNSAT completeness for the proposed dynamics, and mining advantage remain unproved.
- SHA-256d implementation/KAT modules need a successful build and independent refinement review; one genesis vector is not a full consensus proof.

## Promotion rule
No claim of complete, polynomial, mining advantage, P=NP, or block solved is promoted without the relevant formal theorem, kernel build, independent test evidence, and explicit scope.
