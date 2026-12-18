# Ashlynn NSIS Evidence-to-Proof Workbench

## Purpose
This site is a research and formalization workbench, not merely a SAT solver. It ingests user-uploaded artifacts and explicitly authorized search results, extracts claims, equations, definitions, proof fragments, counterexamples, assumptions and citations, deduplicates them, maps them into a dependency graph, proposes solution candidates, and submits minimized formal statements to Lean for kernel checking.

## Evidence pipeline
1. **Intake**: uploaded files, project/library files, user-authorized repositories and web search. Preserve original bytes, origin URI/path, timestamp, SHA-256, license/access metadata, parser version and extraction spans.
2. **Extract**: text/code/math/Lean declarations, theorem names, hypotheses, results, experimental claims and counterexamples. Never convert an empirical report into a theorem.
3. **Normalize**: canonicalize notation and CNF/Boolean/linear-algebra representations while retaining the original excerpt and provenance. Record conflicting claims rather than silently resolving them.
4. **Evidence graph**: nodes = source, claim, definition, lemma, conjecture, counterexample, assumption, theorem, obligation, Lean artifact and run. Edges = supports, contradicts, depends-on, formalizes, derived-from, tested-by.
5. **Synthesis**: population of candidate formalizations and proof plans, multi-vector/Clifford representation where mathematically defined, Q-learning policy over permitted proof tactics/transformations, novelty/diversity preservation, counterexample and adversarial checks.
6. **Minimization**: delta-debug hypotheses and proof terms/lemmas only while preserving theorem equivalence and kernel acceptance. Keep original and minimized versions with equivalence certificate and diff.
7. **Lean kernel gate**: compile in pinned Lean + Mathlib environment; reject sorry/admit, unsound axioms, unapproved external axioms, and untrusted results. Persist stdout/stderr, exact command, toolchain, imports, hashes and theorem declaration.
8. **Review**: display proven theorem, conditional lemma, empirical observation, conjecture, failed approach and open obligation as separate classes.

## Q-learning
State features include obligation type, tactic history, proof-state shape, kernel outcome, resource budget and dependency graph. Actions are bounded transformations (simp/rewrite, exact/assumption, constructor/cases, arithmetic normalization, linear algebra lemma application, candidate decomposition, counterexample generation, proof-term minimization). Reward is positive for kernel-accepted progress and verified obligation closure; small reward for reducing proof-state/term size while preserving acceptance; negative for timeout, repeat loops, invalid term, assumption leakage, or unsupported inference. Use an explicit finite action registry, replay buffer, exploration schedule, versioned Q-table and deterministic seed. Q-learning ranks proof actions; it is not itself a proof and must never certify theorem truth.

## Multivectors
Represent domain-appropriate objects as typed multivectors in a declared Clifford algebra (signature, basis, grade, metric and exact coefficient ring). Store scalar/vector/bivector/… grade projections, wedge and geometric products, involutions, basis convention and exact rational/integer coefficients. Include conversion codecs with Lean round-trip theorems. Do not label ordinary vectors or arbitrary features “multivectors” absent a defined algebra. Numerical eigen/spectral estimates are heuristics unless accompanied by exact rational interval/certificate and Lean proof.

## Integrity / non-goals
No target leakage; no hidden answer, target hash, or target-derived shortcut. Search and ingestion can enrich the evidence corpus but do not alter project theorem statement, accepted architecture or direction. Any such change requires explicit user approval. No claim of P=NP, polynomial SAT, universal reachability or proof closure until the precise theorem is compiled and checked by the pinned kernel.

## Clifford basis ordering

Multivector blades use bit masks with basis vectors ordered by increasing index. In the geometric product, the sign is the parity of swaps needed to move each basis vector from the left blade past lower-index basis vectors in the right blade. Metric contractions are then applied on overlapping basis indices. The exact-rational regression tests check positive basis squares and `e1*e2 = -e2*e1` under this convention.
