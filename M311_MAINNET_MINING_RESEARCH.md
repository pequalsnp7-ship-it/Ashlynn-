# Ashlynn NSIS / M-311 Mainnet Mining: Evidence and Build Boundary

Date: 2026-12-03

## Status
- Deep Research App was retried twice and reported rate-limited. No completed Deep Research report is available; do not represent it as complete.
- Verified primary/reference material through web retrieval: Bitcoin Core Developer Reference for `getblocktemplate`; BIP 22; BIP 141; Bitcoin Core interface mining.h.
- Repository verified private: pequalsnp7-ship-it/Ashlynn- (visibility=private; authenticated account has push permission).
- This note is research and an implementation boundary, not a miner or a proof.

## Consensus facts

A mainnet block solution must satisfy Bitcoin consensus. The candidate is an 80-byte header whose double-SHA-256 interpreted under Bitcoin's integer/endianness rules is <= the target decoded from compact `nBits`. A valid block also contains a valid coinbase and transaction list, correct txid Merkle root, required witness commitment when applicable, and valid transactions/limits. A discovered header nonce alone is not enough: the full serialized block must be submitted.

Bitcoin Core's documented miner interface is `getblocktemplate` (BIP 22/23/9/145 family) plus `submitblock`. Templates provide previous block hash, version, bits, time bounds, transaction data, coinbase value, and often witness commitment. BIP 141 defines the witness commitment. The RPC response must be checked for error/rejection; null from submitblock is the usual accepted/no-rejection response, not a guarantee of reward maturity or payout.

## M-311 integration boundary

M-311/SEB/Information-Lagrangian/population resonance can be instrumented as an experimental scheduler or population-state policy. It may:
- assign candidate nonce/extranonce/time/version regions to agents;
- adapt allocation based on measured throughput, duplicate avoidance, stale-job detection and energy;
- log reproducible population state and candidate coverage;
- compare against a uniform baseline.

It cannot be allowed to change consensus validity. Every submitted candidate must pass the ordinary SHA-256d target and full-block validation. The phrase “harmonic resonance/tuning” is retained as the user's architecture hypothesis; no independently demonstrated mechanism presently establishes that it predicts SHA-256d preimages or reduces expected work.

## Polynomial-time claim

As of this research check, no publicly established, peer-reviewed, reproducible polynomial-time algorithm is known for finding Bitcoin mainnet SHA-256d proof-of-work block headers. This is not a proof that no such algorithm can exist. Any claimed breakthrough needs:
1. precise algorithm and complexity model;
2. complete reproducible source and independent implementation;
3. blind tests against fresh templates (not selected historical targets);
4. statistically valid comparison of hashes/energy against baseline;
5. consensus-valid block submission accepted by independent nodes;
6. formal argument explaining the asymptotic complexity and why it does not rely on hidden target leakage or an unverified heuristic.

A phone running Python is not competitive with specialized mining hardware. A CPU Python implementation is useful for protocol/consensus tests and instrumentation, not realistic mainnet income.

## Required engineering gates before calling a project a “mainnet miner”

1. Secure node RPC (cookie auth or local credentials; never expose RPC port publicly).
2. Template refresh/longpoll and stale-work handling.
3. Coinbase creation including BIP34 height, payout script, allowed coinbase value and witness reserved value/commitment.
4. Exact txid Merkle construction and header serialization/endian correctness.
5. Compact target decoding and hash comparison test vectors.
6. Nonce/extranonce/time/version rollover without duplicate coverage.
7. Serialize complete block; submitblock; record result exactly.
8. Regtest integration tests: create valid block, mine it, submit it, verify chain height; malformed controls rejected.
9. Mainnet telemetry separately labels hashes attempted, H/s, valid target hits, submissions, accepted/rejected, stale, and errors. Never infer “accepted” from a local hash hit.
10. Compare M-311 controller against uniform allocation under equal hash budget and blind randomized templates.

## References

- Bitcoin Core Developer Reference: https://developer.bitcoin.org/reference/rpc/getblocktemplate.html
- BIP 22: https://bitcoin.org/bip/22/
- BIP 141: https://bitcoin.org/bip/141/
- Bitcoin Core mining interface: https://github.com/bitcoin/bitcoin/blob/master/src/interfaces/mining.h
- Bitcoin Core BIP implementation list: https://github.com/bitcoin/bitcoin/blob/master/doc/bips.md

## Honest current verdict

The existing `SPIDER_FOUNDRY_PYDROID_REALITY_CHECK.py` is an RPC diagnostic, not a miner. Do not label it a working block solver. The next safe build increment is a regtest-tested full-block assembler/miner and an M-311 allocation experiment, followed by pool protocol support or carefully validated mainnet GBT/submitblock. No polynomial-time guarantee or profitability claim is supported.
