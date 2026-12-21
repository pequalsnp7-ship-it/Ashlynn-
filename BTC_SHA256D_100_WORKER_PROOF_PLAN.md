# BTC SHA-256d — 100 logical proof-worker assignment plan

Branch: `btc-sha256d-kernel-repair-20261221`
Priority: Lean SHA-256d and genesis-header kernel theorem.

## Execution truth and scale

This file defines 100 logical proof-worker assignments (W001–W100). It is an assignment plan, not evidence that 100 independent AI agents, machines, or Lean compiler processes have already run. The current repository worker pool can expose up to 100 lanes, but its shared Lake build is serialized by a one-compiler semaphore. Record actual execution IDs and logs before marking any worker complete.

“77 trillion logical” is retained as the requested abstract coordination/state-scale target. It is not a claim that 77 trillion physical states were enumerated, that 77 trillion Lean checks occurred, or that a proof follows from that number. The proof method is compositional: exact definitions, lemmas, independently checkable vectors, and kernel-checked composition; no exhaustive 77-trillion-state enumeration.

## Worker assignments

Each worker must return: (1) exact source path and theorem/definition names, (2) source SHA-256, (3) Lean toolchain and Mathlib revision, (4) compile command and complete stdout/stderr, (5) explicit assumptions/axioms, (6) counterexample or test vectors, and (7) status `QUEUED`, `ATTEMPTED`, `FAILED`, `KERNEL_CHECKED`, or `BLOCKED`. A Python test alone never earns `KERNEL_CHECKED`.

### T01 — SHA-256 constants and word arithmetic

Define UInt32 modular addition, rotations, shifts, choice, majority, and prove bit-vector/Nat correspondence.

- **W001** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W002** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W003** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W004** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W005** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W006** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W007** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W008** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W009** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W010** — SHA-256 constants and word arithmetic: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

### T02 — Message schedule

Formalize W[0..63], recurrence, bounds, and schedule test vectors.

- **W011** — Message schedule: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W012** — Message schedule: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W013** — Message schedule: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W014** — Message schedule: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W015** — Message schedule: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W016** — Message schedule: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W017** — Message schedule: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W018** — Message schedule: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W019** — Message schedule: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W020** — Message schedule: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

### T03 — Compression round

Formalize all 64 rounds, state update, and round-level invariants.

- **W021** — Compression round: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W022** — Compression round: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W023** — Compression round: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W024** — Compression round: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W025** — Compression round: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W026** — Compression round: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W027** — Compression round: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W028** — Compression round: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W029** — Compression round: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W030** — Compression round: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

### T04 — SHA-256 padding

Formalize message bit length, 0x80 padding, 512-bit block layout, and multi-block handling.

- **W031** — SHA-256 padding: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W032** — SHA-256 padding: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W033** — SHA-256 padding: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W034** — SHA-256 padding: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W035** — SHA-256 padding: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W036** — SHA-256 padding: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W037** — SHA-256 padding: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W038** — SHA-256 padding: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W039** — SHA-256 padding: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W040** — SHA-256 padding: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

### T05 — SHA-256 digest output

Prove compression chaining and big-endian digest-byte serialization.

- **W041** — SHA-256 digest output: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W042** — SHA-256 digest output: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W043** — SHA-256 digest output: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W044** — SHA-256 digest output: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W045** — SHA-256 digest output: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W046** — SHA-256 digest output: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W047** — SHA-256 digest output: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W048** — SHA-256 digest output: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W049** — SHA-256 digest output: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W050** — SHA-256 digest output: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

### T06 — SHA-256d composition

Prove double-hash composition, byte interface, and exact digest representation.

- **W051** — SHA-256d composition: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W052** — SHA-256d composition: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W053** — SHA-256d composition: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W054** — SHA-256d composition: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W055** — SHA-256d composition: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W056** — SHA-256d composition: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W057** — SHA-256d composition: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W058** — SHA-256d composition: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W059** — SHA-256d composition: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W060** — SHA-256d composition: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

### T07 — Genesis header vector

Formalize the exact 80-byte genesis header and prove the known double-SHA256 digest.

- **W061** — Genesis header vector: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W062** — Genesis header vector: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W063** — Genesis header vector: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W064** — Genesis header vector: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W065** — Genesis header vector: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W066** — Genesis header vector: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W067** — Genesis header vector: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W068** — Genesis header vector: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W069** — Genesis header vector: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W070** — Genesis header vector: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

### T08 — Bitcoin byte order and target

Prove digest little-endian integer interpretation and compact nBits sign/overflow/zero rules.

- **W071** — Bitcoin byte order and target: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W072** — Bitcoin byte order and target: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W073** — Bitcoin byte order and target: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W074** — Bitcoin byte order and target: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W075** — Bitcoin byte order and target: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W076** — Bitcoin byte order and target: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W077** — Bitcoin byte order and target: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W078** — Bitcoin byte order and target: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W079** — Bitcoin byte order and target: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W080** — Bitcoin byte order and target: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

### T09 — Python ↔ Lean correspondence

Build cross-implementation vectors and a proof-facing serialized interface; tests are evidence, not proof.

- **W081** — Python ↔ Lean correspondence: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W082** — Python ↔ Lean correspondence: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W083** — Python ↔ Lean correspondence: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W084** — Python ↔ Lean correspondence: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W085** — Python ↔ Lean correspondence: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W086** — Python ↔ Lean correspondence: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W087** — Python ↔ Lean correspondence: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W088** — Python ↔ Lean correspondence: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W089** — Python ↔ Lean correspondence: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W090** — Python ↔ Lean correspondence: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

### T10 — M-311 transition and verifier

Specify real population transition, no-target-leakage invariant, nonce extraction, independent PoW check, and reachability obligations.

- **W091** — M-311 transition and verifier: independent sublemma/edge-case review 1/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W092** — M-311 transition and verifier: independent sublemma/edge-case review 2/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W093** — M-311 transition and verifier: independent sublemma/edge-case review 3/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W094** — M-311 transition and verifier: independent sublemma/edge-case review 4/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W095** — M-311 transition and verifier: independent sublemma/edge-case review 5/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W096** — M-311 transition and verifier: independent sublemma/edge-case review 6/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W097** — M-311 transition and verifier: independent sublemma/edge-case review 7/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W098** — M-311 transition and verifier: independent sublemma/edge-case review 8/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W099** — M-311 transition and verifier: independent sublemma/edge-case review 9/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.
- **W100** — M-311 transition and verifier: independent sublemma/edge-case review 10/10. Produce a disjoint lemma or adversarial check; do not duplicate another worker's theorem. Status: QUEUED.

## Composition gates

1. All word-level and schedule lemmas compose into one Lean SHA-256 implementation.
2. Padding, block chaining, and digest serialization compose into SHA-256.
3. SHA-256d is defined by two applications of that verified SHA-256 implementation.
4. The exact genesis header is serialized to 80 bytes; Lean proves the digest equality and the Bitcoin little-endian integer interpretation.
5. Compact-target decoding is formalized and checked against consensus edge cases.
6. Python ↔ Lean vectors establish implementation agreement; only the Lean definitions and theorems establish the formal claim.
7. The actual M-311 population transition must be formalized separately and connected to the encoded nonce without assuming a winning nonce or leaking the target.
8. Final acceptance requires an exact-commit Lean 4.19 kernel replay, clean proof audit, retained logs, and artifact hashes.

## Stop conditions

Do not claim SHA-256d complete if hashing is still a parameter/oracle, if genesis is only a Python test, if endianness is implicit, or if any theorem uses `sorry`, `admit`, or an unapproved axiom. Do not claim Bitcoin proof-of-work completion until the M-311 transition and independent verifier are also connected and checked.