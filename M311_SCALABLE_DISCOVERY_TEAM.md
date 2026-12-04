# Scalable NSIS/M-311 discovery team (logical-agent architecture)

## Mission
Explore a candidate deterministic polynomial-time SAT decision/certificate mechanism derived from NSIS/M-311. No track may report a breakthrough without theorem, construction, complexity analysis, executable evidence, and independent verification.

## 10-billion logical work-unit hierarchy (not a claim of 10B running processes)
- 10 coordinating domains × 100 subdomains × 1,000,000 logical workers = 10,000,000,000 addressable task slots.
- A logical worker is a deterministic task shard / hypothesis / proof obligation / adversarial instance—not a continuously running AI.
- Physical execution is bounded by available compute. Scheduler batches shards, deduplicates hypotheses, checkpoints, and applies resource budgets.

## Ten domains (1B logical slots each)
1. SAT structural invariants and reductions.
2. SEB / Information-Lagrangian dynamics and fixed-point elimination.
3. Spectral operator and eigenvalue certificates.
4. Grassmannian / Plücker / Klein encodings and decoding.
5. Population-based candidate dynamics, diversity, and escape guarantees.
6. Rank functions, well-foundedness, and polynomial iteration bounds.
7. Lean formalization, kernel checks, and axiom/sorry audits.
8. Adversarial counterexamples and complexity lower-bound stress tests.
9. Implementation refinement, reproducibility, benchmarks, bit-cost accounting.
10. Independent replication, red-team falsification, and publication readiness.

## Worker protocol
Each task shard receives a versioned problem statement, inputs/seeds, allowed assumptions, and output schema. It returns:
- conjecture or counterexample;
- precise theorem statement;
- construction/algorithm or explicit obstruction;
- runtime and bit-complexity accounting in input length;
- Lean module/proof term when applicable;
- reproducible tests and provenance.

No task is accepted solely on benchmark performance, a claimed resonance, or a verifier that assumes the answer. Keep SAT and UNSAT completeness separate. Polynomial verifier/certificate size is not enough unless certificate generation or decision is also polynomial and completeness is proved.

## Orchestration
- Map: split theorem obligations and instance families into immutable shards.
- Execute: bounded parallel workers, not one process per logical slot.
- Reduce: normalize and hash outputs; cluster equivalent claims.
- Verify: independent proof checker plus adversarial red team.
- Promote: only fully reproducible, sound, complete, polynomial-bit-cost claims.
- Stop: terminate shards that duplicate prior work or violate budgets; preserve unresolved obligations.

## Immediate known blocker
The encoded SEB relation admits a stationary self-loop. Generic strict-rank reachability is kernel-checked but conditional. The concrete system lacks a demonstrated global rank, polynomial initial bound, and polynomial transition bit cost. The symbolic population's emptiness remains equivalent to SAT.

## Deliverables
A verified SAT bridge theorem, explicit encoding/decoding, polynomial bit complexity, no hidden oracle/target leakage, kernel-checked proof with axiom audit, and independent reproduction. Until then, no P=NP claim.
