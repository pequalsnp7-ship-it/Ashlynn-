# Autonomous Proof Warehouse Agent Plan

## Components
- Source intake: explicit connector/import adapters for ChatGPT Library exports and authorized repositories, mail, cloud storage, and local folders. Each adapter reports capability and authorization; unavailable sources are visibly marked, never simulated.
- Immutable artifact vault: original bytes, SHA-256, source identity, timestamps, access/license notes, and ingestion receipt.
- Extract/normalize: text, code, Lean declarations, equations, definitions, bibliographic metadata, and page/line provenance.
- Knowledge graph: terms, formal statements, dependencies, equivalence candidates, contradictions, provenance, and version links.
- Task planner: queue proof obligations and prioritize by impact, dependency centrality, tractability, and expected verification cost; preserve user-defined NSIS/M-311 constraints.
- Specialist workers: formalization, encoding/decoding, soundness, completeness, complexity/bit bounds, Lean compilation, axiom audit, and adversarial counterexample search. Workers submit evidence and branches, not self-approved conclusions.
- Execution sandbox: pinned toolchains, dependency lockfiles, resource limits, reproducible commands, and artifact logs.
- Independent verifier: separate pass that checks statements, certificates, kernel build, axioms, and complexity claims.
- Dashboard: Start / Pause / Stop / Resume, queue, checkpoints, current task, source provenance, CI/kernel state, errors, and exact progress. Telemetry must be real and timestamped; unavailable metrics say unavailable.
- Persistence: database-backed queue, checkpoints, artifacts, run history, and deduplication. Restart-safe and idempotent.
- Review gate: human approval for merges, external publication, sensitive data movement, or operational deployment.

## Autonomous loop
Discover authorized sources -> preserve and hash -> extract and cite -> graph/link/deduplicate -> identify gaps -> formulate candidate statements -> test and formalize -> run kernel and independent review -> report status -> checkpoint -> select next task.

## Requirements
- No fabricated access to connected services; adapter-level capability tests.
- No silent deletion or overwrite of source evidence.
- Every discovery traces to source artifacts and exact revision.
- No theorem marked proved unless exact proof assistant kernel acceptance is recorded and replayable.
- Complexity claims include uniformity and bit-operation accounting, encoding size, arithmetic precision, memory, and termination.
- Treat external content and code as untrusted; sandbox and inspect.
- Defensive research only: lawful authorized evaluation, prevention, resilience, and assurance; no autonomous exploit deployment, targeting, or weaponization.
- Keep project direction and sensitive dissemination under user control.

## Milestone sequence
1. Durable intake and provenance schema.
2. Local/private artifact indexing and searchable graph.
3. Persistent task queue and checkpointing.
4. Lean CI integration with axiom report.
5. Candidate generation and adversarial workers.
6. Connector adapters as permitted by actual API access.
7. Dashboard and human approval workflow.
8. Reproducible audit/export bundle.

This plan is a design specification, not a claim that the full autonomous system is already implemented or running.