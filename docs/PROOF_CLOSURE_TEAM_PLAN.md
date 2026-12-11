# Ashlynn NSIS — Proof Closure Team Plan

**Branch:** proof-team/closure-plan  
**Base:** afda6fb201d8c9bd3a2264ea48a65da5e176da1f  
**Tracking issue:** [#21](https://github.com/pequalsnp7-ship-it/Ashlynn-/issues/21)

This organizes rigorous effort toward the claimed SAT/M-311 result. It does **not** assert P=NP or that a polynomial-time solver has already been proved.

## Operating principles
- Preserve Ashlynn NSIS / M-311 and harmonic-resonance framing as the research model.
- Freeze definitions and assumptions; no silent requirement changes.
- Separate user-reported, empirical, formalized, and kernel-checked results.
- Mark **PROVED** only after clean pinned Lean build and kernel checking.
- Keep counterexamples and failed attempts as evidence.
- These are specialist review lanes, not a claim that eight autonomous agents are independently running.

## Specialist lanes
1. **Formalization:** exact CNF representation, input bit-size, uniformity, computational model, theorem statement.
2. **Encoding/decoding:** total SAT↔M-311 maps, both directions, satisfiability preservation, polynomial bit-cost; audit target leakage/oracles.
3. **Reachability/completeness:** prove every SAT input reaches a satisfying state or produce minimized counterexample; distinguish experiments from universal proof.
4. **Soundness/certificates:** independently verify assignments against original CNF; UNSAT requires valid proof certificate/checker, not failure to find a witness.
5. **Polynomial bit complexity:** explicit bounds on transitions, state, precision, spectral computations, memory, arithmetic growth, encode/decode and certificate checking.
6. **Lean kernel/axiom audit:** pinned clean build; theorem-root dependencies; inspect `#print axioms`; audit `sorry`, `admit`, `axiom`, unsafe/native shortcuts and imported assumptions.
7. **Adversarial review:** small exhaustive instances, edge cases, exponential trajectories, hidden nonuniform advice, precision blowups, unjustified spectral-to-Boolean implications.
8. **Integration/evidence ledger:** dependency DAG, explicit hypotheses, commit hashes, reproducible logs; integrate only independently supported lemmas.

## Mandatory acceptance gates
1. Precise theorem and model reviewed.
2. Encoding/decoding total, correct, polynomial in input bit length.
3. SAT witness soundness and completeness proved.
4. UNSAT soundness—not timeout/non-discovery.
5. Uniform deterministic polynomial upper bound for full algorithm in bit operations.
6. Exact or rigorously bounded arithmetic/spectral semantics.
7. Clean pinned Lean build.
8. Central theorem-root axiom audit; no admitted gaps.
9. Independent adversarial review.
10. Final claim no stronger than verified theorem.

## Status vocabulary
- **OPEN** — not discharged.
- **USER-REPORTED** — earlier report, canonical source/replay not recovered.
- **EMPIRICAL** — finite testing only.
- **FORMALIZED** — Lean statements exist; build not confirmed.
- **KERNEL-CHECKED** — clean pinned build checked by Lean kernel.
- **REJECTED/COUNTEREXAMPLE** — falsified in stated form.

## Initial known status
- Frequency/IHO/SEB module contains exact rational calibration lemmas.
- Commit afda6fb… has a GitHub Actions Lean verification run pending; do not claim success until completion.
- Bidirectional SAT↔M-311 codec and population/SEB reachability were previously user-reported; recover authoritative source and replay before promoting to KERNEL-CHECKED.
- Universal SAT soundness/completeness, uniform polynomial bit complexity, and P=NP consequence remain **OPEN** unless evidence establishes them.

## Execution sequence
1. Recover canonical codec, reachability, theorem-root files.
2. Clean Lean build and preserve full logs.
3. Audit axiom dependencies of central theorem roots.
4. Map dependency graph and outstanding obligations.
5. Adversarially test reachability and polynomial bit-bound arguments.
6. Integrate top-level theorem only after obligations close.
