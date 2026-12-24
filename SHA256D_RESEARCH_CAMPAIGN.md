# Ashlynn NSIS — SHA-256d Research Campaign

## Objective

Investigate whether Ashlynn NSIS / M-311 yields a reproducible, independently validated improvement in analysis or computation of Bitcoin double-SHA-256 (SHA-256d).

This campaign begins with correctness, not a presumed cryptographic weakness. No encryption break, key recovery, shortcut, or mining advantage is claimed.

## Fixed target semantics

For byte string x:

    SHA256d(x) = SHA256(SHA256(x))

For Bitcoin proof of work, the serialized 80-byte header is hashed using SHA-256d. The 256-bit digest is interpreted using Bitcoin's consensus byte-order convention and compared with the target decoded from nBits. The independent consensus verifier remains authoritative.

The current Python miner uses Python hashlib for SHA-256d. The current Lean Entry11 module defines an abstract hash-to-target predicate; it does not implement or prove the SHA-256 compression function.

## Work packages

1. Reference correctness
   - Known-answer vectors for empty input, abc, and an 80-byte header.
   - Header field boundaries and Boolean encode/decode round trips.
   - Explicit byte order and compact-target test vectors.
   - Differential tests against an independent implementation.

2. Formal specification
   - Define bytes, 32-bit words, rotations, shifts, modular additions,
     message schedule, compression rounds, padding, and digest output.
   - Prove the implementation refines the SHA-256 specification.
   - Prove double-hash composition and exact 80-byte header serialization.
   - Prove digest integer interpretation and target comparison match Bitcoin consensus.
   - Audit exported theorem assumptions with #print axioms; do not use native_decide
     as a substitute for proving the hash implementation.

3. M-311 hypothesis testing
   - Encode the fixed cryptographic computation as Boolean constraints first.
   - Define precisely which M-311 state variables affect computation.
   - State each structural prediction before running tests.
   - Compare against standard SHA-256 implementations and unbiased baselines.
   - Use fixed public datasets, reproducible seeds, equal compute budgets,
     held-out test cases, and independent validation.
   - Record all trials, failures, runtime, memory, and hardware details.

4. Evidence threshold
   - Correctness requires independent differential agreement.
   - Speedup requires repeatable measurements on matched hardware and equal work,
     including setup and verification costs.
   - A cryptanalytic result requires a specified security property, a concrete
     reproducible counterexample or attack, and independent review.
   - A claim of reduced generic work requires valid complexity analysis,
     not a finite benchmark.

## Explicit non-claims

- A Lean proof of controller invariants is not a proof that SHA-256 is weaker.
- A SAT witness is not a SHA-256 preimage or a cryptographic break.
- A Bitcoin block candidate is valid only if the independent consensus check accepts it.
- No polynomial-time result or P-versus-NP result is assumed.
- The 100 Lanes are optional work organization, never theorem assumptions.

## Current starting point

The repository already contains:
- ASHLYNN_NSIS_M311_SOLO_BITCOIN.py — uses hashlib SHA-256d and provides
  80-byte header Boolean encoding/decoding.
- M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean — controller specification
  and an abstract hash-to-target predicate.
- M311_Bitcoin_Entry11_NSIS_Bridge.lean — controller/Minkowski/spectral data bridge.
- M311_PROOF_OBLIGATION_LEDGER.md — records that exact SHA-256d semantics
  and their Lean proof remain open.

This branch adds known-answer and header-encoding regression tests.
Passing these tests establishes only the tested reference behavior.
