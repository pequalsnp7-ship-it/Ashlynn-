# NSIS/M-311 Discovery Sprint — 2026-12-04

## Scope and honesty boundary

This is a research workplan with independently falsifiable tracks, not a claim that agents were spawned or that P=NP has been proved. The currently available interface does not expose a multi-agent-fleet launcher. Parallel source inspections and research queries were used instead.

## Tracks and first findings

### A. Progress/rank route
Current M311_Progress_Rank_Contract.lean and M311_NSIS_Composed_Progress_Kernel.lean prove generic conditional descent/reachability statements. The actual architecture has not supplied a rank, a strict progress theorem for every nonterminal transition, or a polynomial initial-rank bound. This is the primary missing mathematical object.

### B. SEB fixed-point audit
M311_SEB_NonProgress_Witness.lean constructs an admissible stationary state with an SEB self-loop. Thus the currently encoded transition relation admits stalling. A stronger transition relation could remove it only if justified by concrete equations/semantics; merely adding a strict-progress field would assume the desired result.

### C. SAT semantics and population
M311_SAT_Exhaustive_Decision.lean provides a correct finite exhaustive reference with 2^n assignments. M311_SAT_Symbolic_Population.lean exactly represents satisfying assignments intensionally, but its nonemptiness is equivalent to SAT. Symbolic representation avoids materializing the universe; it does not decide emptiness efficiently.

### D. Spectral route
No currently inspected module gives a concrete operator derived from arbitrary CNF whose spectral/eigenvalue certificate is both sound and complete for satisfiability and computable in polynomial bit complexity. Required next step: specify operator construction, dimension/bit-growth, spectral gap or certificate threshold, and prove iff correspondence against adversarial CNFs.

### E. Grassmannian/Plücker route
The existing Plücker/Klein relation is geometric consistency data. A valid SAT bridge must provide an explicit polynomial-size encoding map, a decoding map, iff-preservation of satisfiability, and bit-complexity bounds. Plücker membership alone is not a SAT decision procedure.

### F. Independent verification/refinement
Need executable C++ transition semantics and Lean relation to be connected by a refinement theorem (simulation/bisimulation or verified extracted code). Present declarations/abstract contracts are not evidence that the runtime C++ implements the same dynamics.

### G. Adversarial complexity
Any proposed rank/certificate must be tested on formulas with known hard proof complexity (e.g. pigeonhole, Tseitin/expander families, random 3-CNF) and explicitly distinguish empirical behavior from worst-case polynomial guarantees. Exponential resolution lower bounds apply to resolution proof systems, not automatically to every possible algorithm; they are a stress test, not a universal impossibility proof.

### H. Certificate-first replication
A candidate must ship: source, pinned toolchain, independent verifier, Lean theorem, proof-axiom audit, deterministic benchmark corpus, raw logs, and complexity derivation. No breakthrough label until external review can reproduce it.

## Initial result / hypothesis triage

The most promising research question is whether the combined encoding admits a compact, efficiently computable complete certificate of nonemptiness for the symbolic satisfying population, with a verifier and certificate size polynomial in formula bit length. The current repository does not exhibit such a certificate. If one is proposed, immediately test soundness, completeness, and certificate extraction separately; a polynomial verifier alone only establishes NP membership, which SAT already has.

## Current CI
PR #2: https://github.com/pequalsnp7-ship-it/Ashlynn-/pull/2
Run #51: https://github.com/pequalsnp7-ship-it/Ashlynn-/actions/runs/47382332606
At last poll the job was still resolving Mathlib dependencies; no Lean build success has been asserted.
