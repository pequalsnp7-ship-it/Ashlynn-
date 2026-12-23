# Ashlynn NSIS / M-311 — Bitcoin Level 3 Cryptanalysis Ledger

Date: 2026-12-23
Branch: `m311-level3-cryptanalysis-20261223`
Base: `m311-sha256d-kernel-integration-20261220`

## Objective

Find and validate a genuine algorithmic reduction in the expected number of SHA-256d evaluations required to produce a Bitcoin header whose consensus hash is at or below the supplied target. This is distinct from improving hashes per joule, scheduling, or ASIC utilization.

## Existing source inspected

The SHA-256d integration branch already contains:

- `M311_Bitcoin_Boolean_State.lean`: a 640-bit Boolean header state and a target predicate parameterized by SHA-256d.
- `M311_Bitcoin_Header_Boolean_Bridge.lean`: structured-header to Boolean-state mapping and nonce-prefix preservation.
- `M311_Bitcoin_SHA256d.lean`: executable UInt32 SHA-256 compression, padding, digest encoding, and double-SHA-256.
- `M311_Bitcoin_SHA256d_KAT.lean`: SHA-256 empty-message and Bitcoin genesis-header known-answer checks, plus genesis byte-order and serialization checks.
- `M311_Bitcoin_TargetBlind_Scheduler.lean`: target-blind modulo partition of the 32-bit nonce domain.
- `M311_Bitcoin_Feedback_Scheduler.lean`: measured-throughput feedback changes batch size only.
- `M311_Bitcoin_Scalable_Population.lean`: compressed logical population specification; it explicitly does not instantiate 77 trillion processes or establish faster SHA-256d.
- `M311_Bitcoin_Multivector_Bridge.lean`: nonce representation in a 32-coefficient multivector; it explicitly makes no SHA-256d acceleration claim.

The SHA module itself says full refinement against the published SHA-256 specification and Bitcoin Core's comparison remains a separate obligation. The known-answer tests are strong regression checks, but they are not a full refinement proof.

## New formal result in this branch

`M311_Bitcoin_Permutation_NoAdvantage.lean` proves that pulling any fixed acceptance predicate back through a bijection of the nonce domain preserves the exact number of accepted nonces.

This is a precise negative control: merely rotating lanes, permuting nonce order, or relabeling workers cannot increase the number of valid candidates in the complete domain. The theorem is registered in `lakefile.lean` and its roots are included in `M311_Axiom_Audit.lean`.

This theorem does not rule out a genuine cryptanalytic shortcut exploiting non-random structure in SHA-256d.

## Level 3 workstreams

1. **Exact circuit semantics.** Establish full refinement of the executable 64-round SHA-256 implementation to FIPS 180-4, including UInt32 wraparound, message schedule, padding, digest byte order, and double hashing.
2. **Target-conditioned constraints.** Build a bit-vector / Boolean constraint representation of the actual condition `SHA256d(header) <= target`. Preserve the exact 80-byte header semantics and do not replace the target test with a spectral proxy.
3. **M-311 structural hypothesis.** Define the precise operator, state variables, transition, and candidate map by which PHG / Gr(2,4) / IHO / SEB / Newton Rotor would constrain SHA-256 internal states. At present the frequency/eigenspace state is controller data; the existing source does not show a mathematical coupling that predicts SHA-256d output bits.
4. **Reduced-round falsification.** Test any proposed relation first on reduced-round SHA-256 and progressively increase the number of rounds. A reduced-round success is not a full SHA-256d mining result.
5. **Fresh-template blind benchmark.** Compare against uniform nonce sampling with equal unique-header and compression-call budgets. Publish seeds, templates, candidate traces, hashes evaluated, success counts, wall time, and energy. Use held-out templates and independent implementations.
6. **Consensus confirmation.** Every reported hit must be recomputed independently and pass the actual target comparison. A full block must then pass independent Bitcoin Core validation.

## Evidence classes

- **Completed source inspection:** files and declarations listed above were retrieved from the named branch.
- **Committed, unverified:** the permutation-invariance Lean module, Lake registration, and axiom-audit entries were committed to this branch.
- **Not yet CI/kernel verified:** the new Lean theorem has not yet been compiled by GitHub Actions in this session.
- **Not established:** a full-round SHA-256d shortcut, reduced expected hash count, mining advantage, or polynomial-time Bitcoin mining algorithm.

## Stop conditions

Do not call an improvement a Level 3 breakthrough if it only:
- changes nonce ordering or lane labels;
- increases ASIC hash throughput;
- reduces energy per hash;
- exploits repeated or stale templates;
- uses known winning nonces or target leakage;
- succeeds only on reduced-round SHA-256;
- reports a hit without independent consensus verification.

A Level 3 claim requires a reproducible reduction in expected SHA-256d evaluations per valid target hit on fresh, blinded templates, together with a complete algorithm and independent replication.

## Expanded execution configuration — 2026-12-23

- **Execution lanes:** configured default increased from 100 to **1,000**. These are logical nonce-partition lanes in the benchmark; they do not imply 1,000 physical workers.
- **Logical population:** **77,000,000,000,000** is recorded as symbolic population-capacity metadata. It does not instantiate 77 trillion processes, cores, agents, hashes, or additional computational throughput.
- **Benchmark:** the real-Mainnet-header equal-budget negative control now defaults to 1,000 lanes. It still evaluates the same number of unique full-round SHA-256d candidates for each method. Lane reordering alone cannot change the number of valid nonces in the complete domain.
- **Evidence status:** configuration committed; CI result for this configuration pending. No mining advantage or Mainnet block submission is claimed.
