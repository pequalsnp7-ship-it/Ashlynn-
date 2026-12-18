# Run 43 Unified Autonomous Proof Team

**One team. One orchestrator. One shared proof ledger.**
Baseline: Run 43 frequency / IHO / SEB / Pluecker integration report (2026-12-07).
Branch: `run43-agent-team-phase-recurrence-20261217`.

## Operating model

This is one coordinated team, not eight disconnected projects. The **Run-43
Chief Orchestrator** owns the source baseline, shared task queue, dependencies,
proof status, and integration decision. The specialist lanes below are work
roles inside that one team; their results must return to the same ledger.

The repository currently contains a deterministic Python research scheduler,
not an autonomous LLM coding runtime. It can execute configured tests and
Lean builds, persist results, and resume unchanged checks. It cannot
independently invent or author mathematical proofs. No claim is made that
independent LLM agents are running.

## Unified team roles

| Role in the single team | Responsibility | Acceptance condition |
|---|---|---|
| Chief Orchestrator | Owns Run-43 baseline, dependencies, checkpoints, and final integration. | No duplicate loops; no unapproved baseline or toolchain changes. |
| Source & Transition | Recover and formalize the exact integrated transition and every policy input. | Actual `integratedMemberStep` is the theorem subject. |
| Harmonic & Phase | Derive exact q,p recurrence from `ihoCayleyStep`. | Exact recurrence proved; constant phase increment only if derived. |
| Pluecker & Invariants | Carry Pluecker validity and forced-bit preservation along the trajectory. | Inductive theorem over the concrete transition. |
| Spectral & SEB | Derive selected-eigenspace bridge and Channel-37 coordinate recurrence. | Source-backed bridge; no assumed graph-eigenvalue/frequency identity. |
| Red-Team | Test stationary, zero-innovation, aliasing, and counterexample cases. | Counterexamples reported; no weakened theorem disguised as closure. |
| Kernel & Integration | Build pinned Lean targets, audit theorem roots, integrate proved results. | Fresh successful build and `--trust=0` audit. |

## Shared dependency graph

1. **Freeze source semantics.** Record the exact Run-43 state, transition,
   argument policy, imports, and toolchain.
2. **Concrete trajectory.** Define iteration of the real integrated transition
   with explicit per-step policy inputs.
3. **Independent recurrences.** Prove the oscillator Cayley recurrence, member
   transition, Pluecker invariant, forced-bit invariant, and SEB latch update.
4. **Close missing laws.** Derive—not assume—the Channel-37 coordinate law and
   selected spectral-to-oscillator bridge.
5. **Adversarial review.** Test degenerate and aliasing cases against the
   concrete definitions.
6. **Integrate.** Compose only kernel-checked theorems with their exact
   dependencies and axiom reports.

## Recovered Run-43 facts

- The integrated state contains an oscillator state, SEB latch, and combined
  Boolean/geometric member.
- Its step applies rational Cayley evolution to the oscillator, an SEB update
  to an explicit Channel-37 coordinate, and `combinedStep` to the member.
- The IHO graph operator is constructed from live Pluecker charts and has
  source-level symmetry and nonnegative-entry results.
- The Channel-37 coordinate is an input; the recovered source does not derive
  it from a Newton-Rotor / Information-Lagrangian recurrence.
- The source does not prove that graph-operator eigenvalues determine the
  scalar oscillator frequency.
- Therefore an exact finite-step Cayley recurrence is a valid target, but a
  constant phase increment and geometry-to-frequency law remain unproved.

## Explicit proof boundaries

- The Channel-37 coordinate must not be treated as internally generated until
  its recurrence is derived from the source model.
- Symmetry and nonnegative entries do not imply positive semidefiniteness or
  an eigenvalue-to-frequency identity.
- A finite-horizon recurrence is not universal SAT reachability.
- The known single-bit population controller has a stationary local-trap
  witness; a stronger coordinated scheduler needs its own progress theorem.
- No polynomial worst-case SAT/UNSAT bound or P=NP result is claimed.

## Checkpoint and completion rules

Every task must record: source commit, exact inputs, theorem roots, Lean
toolchain, command, exit status, output, and timestamp. A reused result is
valid only when its source fingerprint is unchanged. Any source edit invalidates
dependent checks. A task is **PROVED** only after a fresh Lean kernel check;
**EMPIRICAL** means tests only; **BLOCKED** means missing source/tooling;
**OPEN** means the mathematical obligation remains.

The unified team stops rather than loops when blocked. It must report the exact
missing definition or failed obligation and resume from that checkpoint.
