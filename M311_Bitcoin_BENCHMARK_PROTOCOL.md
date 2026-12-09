# M-311 Bitcoin Benchmark Protocol

## Purpose

Determine experimentally whether the executable Ashlynn NSIS / M-311 candidate scheduler improves *useful mining work per unit time or energy* over a conventional Bitcoin nonce scheduler. This protocol does not assume an advantage.

## Consensus invariants (must remain identical)

1. Every candidate is serialized as the standard 80-byte Bitcoin block header.
2. Every candidate is checked with SHA-256d.
3. The acceptance predicate is exactly the Bitcoin target comparison:
   `int.from_bytes(sha256d(header), "little") <= target`.
4. The target, header template, transaction set, Merkle root, version, time, nBits, and nonce range are identical between compared methods.
5. No scheduler may modify the target, hash function, header serialization, or independent verifier.

## Required comparison arms

- **Conventional baseline:** sequential nonce scan and conventional parallel strided nonce partition (worker j evaluates j, j+W, j+2W, ...).
- **M-311 arm:** the actual deterministic M-311 policy, including its population selection and target-blind scheduling, not merely a renamed copy of modulo/strided partitioning.
- **Control:** same SHA-256d implementation, same physical worker count, same candidate set, same process affinity where possible, same runtime limits.

The current Lean scheduler proves unique modulo ownership. The current population transition still accepts externally supplied masks/frequency/IHO values; it is not yet a fully specified executable deterministic M-311 policy. Therefore a fair M-311-versus-baseline advantage claim is blocked until that policy is made executable and its target-blindness is tested.

## Experimental design

1. Pin source commit, compiler/toolchain, OS, CPU model, worker count, and all run parameters.
2. Use fixed block-header templates and deterministic nonce intervals. For statistical hit-rate tests, use a documented easier target on regtest or a test harness; never alter mainnet consensus.
3. Run at least 30 paired repetitions per worker count (1, 2, 4, 8, ... up to available cores). Alternate run order to reduce thermal/order bias.
4. Ensure both arms evaluate exactly the same number of unique nonce values. Record all nonce ownership; require zero duplicates and zero omissions.
5. Measure separately: end-to-end candidates/second, SHA-256d hashes/second, scheduler overhead, CPU time, wall time, energy if a reliable meter is available, and valid-target hits.
6. Publish raw per-run CSV, source commit, exact commands, environment, and analysis script.
7. Report median paired speedup and a 95% confidence interval. A speedup claim requires the lower confidence bound to exceed 1.0 and independent reproduction on a second machine.
8. For equal numbers of distinct SHA-256d inputs, the expected hit probability is the same regardless of their order. Any claimed increase in hit rate must be tested against this null expectation and checked for leakage, duplicate work, and unequal hash counts.

## Pass/fail criteria

- **Correctness pass:** known-answer vectors and Bitcoin header serialization tests pass.
- **Coverage pass:** candidate sets are identical, complete for the declared interval, and disjoint across workers.
- **Efficiency pass:** statistically significant improvement in useful candidates per second or per joule, under equal work and identical consensus verification, reproduced independently.
- **No advantage:** if the efficiency interval includes 1.0 or favors the baseline, report that result without rebranding it as a win.

## Current status

- Lean 4.19 and Lean 4.7.0 checks passed for the SHA-256d implementation before known-answer proofs were added.
- FIPS SHA-256 empty-message and Bitcoin genesis-header SHA-256d known-answer theorems have now been added; their CI build is pending.
- Full SHA-256 refinement proof and the actual deterministic M-311 execution policy remain open.
- No controlled performance advantage has yet been demonstrated.
